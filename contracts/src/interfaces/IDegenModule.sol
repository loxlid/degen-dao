// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title IDegenModule
/// @notice Common surface shared by DEGEN-DAO Safe modules.
interface IDegenModule {
    /// @notice The Safe this module is bound to.
    function safe() external view returns (address);

    /// @notice Human-readable identifier for the module.
    function NAME() external view returns (string memory);

    /// @notice Semantic version string for the module.
    function VERSION() external view returns (string memory);
}
