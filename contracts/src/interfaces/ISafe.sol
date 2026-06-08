// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Operation type for Safe transactions.
enum Operation {
    Call,
    DelegateCall
}

/// @title ISafe
/// @notice Minimal interface to the Safe (Gnosis Safe) singleton needed by DEGEN-DAO modules.
/// @dev We only declare the methods our modules rely on. The real Safe implements many more.
interface ISafe {
    /// @notice Executes a transaction from an enabled module, bypassing owner signature checks.
    /// @dev This is the core primitive that powers Safe Modules. A module that has been enabled
    ///      on a Safe can move funds or call contracts on the Safe's behalf.
    /// @param to Destination address of the transaction.
    /// @param value Native token (ether) value to send.
    /// @param data Calldata payload.
    /// @param operation Operation type: Call or DelegateCall.
    /// @return success Whether the underlying call succeeded.
    function execTransactionFromModule(
        address to,
        uint256 value,
        bytes calldata data,
        Operation operation
    ) external returns (bool success);

    /// @notice Same as {execTransactionFromModule} but also returns the raw return data.
    function execTransactionFromModuleReturnData(
        address to,
        uint256 value,
        bytes calldata data,
        Operation operation
    ) external returns (bool success, bytes memory returnData);

    /// @notice Returns true if `module` is enabled on this Safe.
    function isModuleEnabled(address module) external view returns (bool);

    /// @notice Returns true if `owner` is an owner of this Safe.
    function isOwner(address owner) external view returns (bool);

    /// @notice Returns the list of Safe owners.
    function getOwners() external view returns (address[] memory);

    /// @notice Returns the current signature threshold of the Safe.
    function getThreshold() external view returns (uint256);
}
