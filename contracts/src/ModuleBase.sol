// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { ISafe } from "./interfaces/ISafe.sol";
import { IDegenModule } from "./interfaces/IDegenModule.sol";

/// @title ModuleBase
/// @notice Shared plumbing for DEGEN-DAO Safe modules: Safe binding + owner-gated access.
/// @dev A Safe Module is a contract that, once enabled via `enableModule(address)` on a Safe,
///      can call {ISafe-execTransactionFromModule} to act on the Safe's behalf without
///      collecting the usual owner signatures. This base ties a module to exactly one Safe and
///      restricts privileged module entrypoints to that Safe's owners.
abstract contract ModuleBase is IDegenModule {
    /// @notice The Safe (Gnosis Safe) this module is bound to.
    ISafe public immutable SAFE;

    error NotSafeOwner(address caller);
    error ModuleNotEnabled(address module);
    error ZeroAddress();

    /// @param _safe Address of the Safe that will enable this module.
    constructor(address _safe) {
        if (_safe == address(0)) revert ZeroAddress();
        SAFE = ISafe(_safe);
    }

    /// @dev Restricts a call to owners of the bound Safe.
    modifier onlySafeOwner() {
        if (!SAFE.isOwner(msg.sender)) revert NotSafeOwner(msg.sender);
        _;
    }

    /// @dev Reverts unless this module is currently enabled on the bound Safe. Prevents calling
    ///      module logic that would later fail inside the Safe with an opaque error.
    modifier whenEnabled() {
        if (!SAFE.isModuleEnabled(address(this))) revert ModuleNotEnabled(address(this));
        _;
    }

    /// @inheritdoc IDegenModule
    function safe() external view returns (address) {
        return address(SAFE);
    }
}
