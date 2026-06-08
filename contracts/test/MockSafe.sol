// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { ISafe, Operation } from "../src/interfaces/ISafe.sol";

/// @title MockSafe
/// @notice Minimal Safe stand-in for unit testing DEGEN-DAO modules.
/// @dev Implements just enough of {ISafe} to exercise module logic: owner checks, module
///      enablement, and execution of calls. It executes module-requested transactions exactly
///      as a real Safe would (low-level call/delegatecall from the Safe's context).
contract MockSafe is ISafe {
    mapping(address => bool) public owners;
    mapping(address => bool) public modules;
    address[] internal _ownerList;
    uint256 public threshold;

    constructor(address[] memory initialOwners, uint256 _threshold) {
        for (uint256 i; i < initialOwners.length; i++) {
            owners[initialOwners[i]] = true;
            _ownerList.push(initialOwners[i]);
        }
        threshold = _threshold;
    }

    receive() external payable {}

    function enableModule(address module) external {
        modules[module] = true;
    }

    function execTransactionFromModule(
        address to,
        uint256 value,
        bytes calldata data,
        Operation operation
    ) public returns (bool success) {
        require(modules[msg.sender], "not a module");
        if (operation == Operation.DelegateCall) {
            (success,) = to.delegatecall(data);
        } else {
            (success,) = to.call{ value: value }(data);
        }
    }

    function execTransactionFromModuleReturnData(
        address to,
        uint256 value,
        bytes calldata data,
        Operation operation
    ) external returns (bool success, bytes memory returnData) {
        require(modules[msg.sender], "not a module");
        if (operation == Operation.DelegateCall) {
            (success, returnData) = to.delegatecall(data);
        } else {
            (success, returnData) = to.call{ value: value }(data);
        }
    }

    function isModuleEnabled(address module) external view returns (bool) {
        return modules[module];
    }

    function isOwner(address owner) external view returns (bool) {
        return owners[owner];
    }

    function getOwners() external view returns (address[] memory) {
        return _ownerList;
    }

    function getThreshold() external view returns (uint256) {
        return threshold;
    }
}
