// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { Test } from "forge-std/Test.sol";
import { MockSafe } from "./MockSafe.sol";
import { TreasuryModule } from "../src/TreasuryModule.sol";
import { ERC20Mock } from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";

contract TreasuryModuleTest is Test {
    MockSafe internal safe;
    TreasuryModule internal treasury;
    ERC20Mock internal token;

    address internal alice = address(0xA11CE); // owner
    address internal grantee = address(0xBEEF); // allowlisted recipient
    uint64 internal constant EPOCH = 7 days;

    function setUp() public {
        address[] memory owners = new address[](1);
        owners[0] = alice;
        safe = new MockSafe(owners, 1);
        treasury = new TreasuryModule(address(safe), EPOCH);
        safe.enableModule(address(treasury));

        token = new ERC20Mock();
        token.mint(address(safe), 1_000 ether);
        vm.deal(address(safe), 100 ether);

        vm.startPrank(alice);
        treasury.setAllowance(treasury.ETH(), 10 ether);
        treasury.setAllowance(address(token), 500 ether);
        treasury.setAllowlisted(grantee, true);
        vm.stopPrank();
    }

    function test_SpendETHWithinCap() public {
        vm.prank(alice);
        treasury.spendETH(grantee, 4 ether);
        assertEq(grantee.balance, 4 ether);
        assertEq(treasury.remaining(treasury.ETH()), 6 ether);
    }

    function test_SpendERC20WithinCap() public {
        vm.prank(alice);
        treasury.spendERC20(address(token), grantee, 200 ether);
        assertEq(token.balanceOf(grantee), 200 ether);
        assertEq(treasury.remaining(address(token)), 300 ether);
    }

    function test_RevertWhen_CapExceeded() public {
        vm.prank(alice);
        vm.expectRevert();
        treasury.spendETH(grantee, 11 ether);
    }

    function test_RevertWhen_NotAllowlisted() public {
        vm.prank(alice);
        vm.expectRevert();
        treasury.spendETH(address(0xDEAD), 1 ether);
    }

    function test_RevertWhen_NotOwner() public {
        vm.prank(grantee);
        vm.expectRevert();
        treasury.spendETH(grantee, 1 ether);
    }

    function test_EpochRefill() public {
        vm.prank(alice);
        treasury.spendETH(grantee, 10 ether);
        assertEq(treasury.remaining(treasury.ETH()), 0);

        vm.warp(block.timestamp + EPOCH + 1);
        assertEq(treasury.remaining(treasury.ETH()), 10 ether);

        vm.prank(alice);
        treasury.spendETH(grantee, 5 ether);
        assertEq(treasury.remaining(treasury.ETH()), 5 ether);
    }
}
