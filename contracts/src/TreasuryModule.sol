// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { ISafe, Operation } from "./interfaces/ISafe.sol";
import { ModuleBase } from "./ModuleBase.sol";
import { IDegenModule } from "./interfaces/IDegenModule.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/// @title TreasuryModule
/// @notice A Safe Module that lets a small DAO run a streamlined treasury on top of its Safe.
/// @dev The module is enabled on a Safe and thereafter can move ETH/ERC20 out of the Safe via
///      {ISafe-execTransactionFromModule}. To keep multisig safety while reducing signing
///      friction, spending is gated by:
///        1. A per-token spending cap that refills on a fixed epoch (a "drip" allowance).
///        2. An allowlist of recipients (e.g. contributors, grantees).
///        3. Owner-only configuration of caps and allowlist.
///      Larger / non-allowlisted spends still go through the normal Safe owner-signature flow.
contract TreasuryModule is ModuleBase {
    /// @inheritdoc IDegenModule
    string public constant NAME = "DEGEN-DAO Treasury Module";
    /// @inheritdoc IDegenModule
    string public constant VERSION = "1.0.0";

    /// @notice Sentinel used to represent native ETH in token-keyed mappings.
    address public constant ETH = address(0);

    /// @notice Spending policy for a single token.
    /// @param cap Maximum spendable amount per epoch.
    /// @param spent Amount already spent in the current epoch.
    /// @param epochStart Timestamp at which the current epoch began.
    struct Allowance {
        uint128 cap;
        uint128 spent;
        uint64 epochStart;
    }

    /// @notice Length of a spending epoch in seconds (allowances refill each epoch).
    uint64 public immutable EPOCH_LENGTH;

    /// @notice token => spending allowance policy.
    mapping(address token => Allowance allowance) public allowances;

    /// @notice recipient => whether they may receive treasury drips.
    mapping(address recipient => bool allowed) public allowlisted;

    event AllowanceSet(address indexed token, uint128 cap);
    event RecipientAllowlisted(address indexed recipient, bool allowed);
    event TreasurySpend(address indexed token, address indexed to, uint256 amount);
    event EpochRolled(address indexed token, uint64 newEpochStart);

    error NotAllowlisted(address recipient);
    error CapExceeded(address token, uint256 requested, uint256 remaining);
    error ZeroAmount();
    error TransferFailed();

    /// @param _safe Safe to bind to.
    /// @param _epochLength Seconds per spending epoch (e.g. 1 weeks).
    constructor(address _safe, uint64 _epochLength) ModuleBase(_safe) {
        require(_epochLength > 0, "epoch=0");
        EPOCH_LENGTH = _epochLength;
    }

    // ---------------------------------------------------------------------
    // Configuration (Safe owners only)
    // ---------------------------------------------------------------------

    /// @notice Set the per-epoch spending cap for a token (use {ETH} for native).
    function setAllowance(address token, uint128 cap) external onlySafeOwner {
        Allowance storage a = allowances[token];
        a.cap = cap;
        if (a.epochStart == 0) a.epochStart = uint64(block.timestamp);
        emit AllowanceSet(token, cap);
    }

    /// @notice Add or remove a recipient from the drip allowlist.
    function setAllowlisted(address recipient, bool allowed) external onlySafeOwner {
        if (recipient == address(0)) revert ZeroAddress();
        allowlisted[recipient] = allowed;
        emit RecipientAllowlisted(recipient, allowed);
    }

    // ---------------------------------------------------------------------
    // Spending
    // ---------------------------------------------------------------------

    /// @notice Spend ETH from the Safe to an allowlisted recipient, within the epoch cap.
    /// @dev Any Safe owner can trigger a drip; the cap + allowlist are the real guardrails.
    function spendETH(address to, uint256 amount)
        external
        onlySafeOwner
        whenEnabled
    {
        _consume(ETH, to, amount);
        bool ok = SAFE.execTransactionFromModule(to, amount, "", Operation.Call);
        if (!ok) revert TransferFailed();
        emit TreasurySpend(ETH, to, amount);
    }

    /// @notice Spend an ERC20 token from the Safe to an allowlisted recipient, within the cap.
    function spendERC20(address token, address to, uint256 amount)
        external
        onlySafeOwner
        whenEnabled
    {
        _consume(token, to, amount);
        bytes memory data = abi.encodeCall(IERC20.transfer, (to, amount));
        (bool ok, bytes memory ret) =
            SAFE.execTransactionFromModuleReturnData(token, 0, data, Operation.Call);
        // Handle both reverting and bool-returning ERC20 implementations.
        if (!ok || (ret.length != 0 && !abi.decode(ret, (bool)))) revert TransferFailed();
        emit TreasurySpend(token, to, amount);
    }

    // ---------------------------------------------------------------------
    // Views
    // ---------------------------------------------------------------------

    /// @notice Remaining spendable amount for `token` in the current epoch.
    function remaining(address token) public view returns (uint256) {
        Allowance memory a = allowances[token];
        if (_epochElapsed(a.epochStart)) return a.cap; // fresh epoch fully refilled
        return a.cap > a.spent ? a.cap - a.spent : 0;
    }

    // ---------------------------------------------------------------------
    // Internal
    // ---------------------------------------------------------------------

    /// @dev Validates recipient + cap, rolling the epoch if needed, then books the spend.
    function _consume(address token, address to, uint256 amount) internal {
        if (amount == 0) revert ZeroAmount();
        if (!allowlisted[to]) revert NotAllowlisted(to);

        Allowance storage a = allowances[token];
        if (_epochElapsed(a.epochStart)) {
            a.spent = 0;
            a.epochStart = uint64(block.timestamp);
            emit EpochRolled(token, a.epochStart);
        }

        uint256 left = a.cap > a.spent ? a.cap - a.spent : 0;
        if (amount > left) revert CapExceeded(token, amount, left);
        a.spent += uint128(amount);
    }

    /// @dev Whether a full epoch has elapsed since `epochStart` (or it was never started).
    function _epochElapsed(uint64 epochStart) internal view returns (bool) {
        return epochStart == 0 || block.timestamp >= epochStart + EPOCH_LENGTH;
    }
}
