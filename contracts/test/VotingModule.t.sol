// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { Test } from "forge-std/Test.sol";
import { MockSafe } from "./MockSafe.sol";
import { VotingModule } from "../src/VotingModule.sol";
import { Operation } from "../src/interfaces/ISafe.sol";

/// @dev Simple target the Safe will call when a proposal executes.
contract Counter {
    uint256 public count;

    function increment() external {
        count++;
    }
}

contract VotingModuleTest is Test {
    MockSafe internal safe;
    VotingModule internal voting;
    Counter internal counter;

    address internal alice = address(0xA11CE);
    address internal bob = address(0xB0B);
    address internal carol = address(0xCABA1);

    uint64 internal constant PERIOD = 3 days;
    uint16 internal constant QUORUM = 5_000; // 50%

    function setUp() public {
        address[] memory owners = new address[](3);
        owners[0] = alice;
        owners[1] = bob;
        owners[2] = carol;
        safe = new MockSafe(owners, 2);
        voting = new VotingModule(address(safe), PERIOD, QUORUM);
        safe.enableModule(address(voting));
        counter = new Counter();
    }

    function _propose() internal returns (uint256 id) {
        bytes memory data = abi.encodeCall(Counter.increment, ());
        vm.prank(alice);
        id = voting.propose(address(counter), 0, data, Operation.Call, "bump the counter");
    }

    function test_FullLifecycle_Succeeds() public {
        uint256 id = _propose();

        vm.prank(alice);
        voting.castVote(id, VotingModule.VoteType.For);
        vm.prank(bob);
        voting.castVote(id, VotingModule.VoteType.For);

        // still open
        assertEq(uint256(voting.state(id)), uint256(VotingModule.ProposalState.Pending));

        vm.warp(block.timestamp + PERIOD + 1);
        assertEq(uint256(voting.state(id)), uint256(VotingModule.ProposalState.Succeeded));

        voting.execute(id);
        assertEq(counter.count(), 1);
        assertEq(uint256(voting.state(id)), uint256(VotingModule.ProposalState.Executed));
    }

    function test_Defeated_NoQuorum() public {
        uint256 id = _propose();
        vm.prank(alice);
        voting.castVote(id, VotingModule.VoteType.For); // 1 of 3, quorum needs 2

        vm.warp(block.timestamp + PERIOD + 1);
        assertEq(uint256(voting.state(id)), uint256(VotingModule.ProposalState.Defeated));
    }

    function test_Defeated_MajorityAgainst() public {
        uint256 id = _propose();
        vm.prank(alice);
        voting.castVote(id, VotingModule.VoteType.For);
        vm.prank(bob);
        voting.castVote(id, VotingModule.VoteType.Against);
        vm.prank(carol);
        voting.castVote(id, VotingModule.VoteType.Against);

        vm.warp(block.timestamp + PERIOD + 1);
        assertEq(uint256(voting.state(id)), uint256(VotingModule.ProposalState.Defeated));
    }

    function test_RevertWhen_DoubleVote() public {
        uint256 id = _propose();
        vm.startPrank(alice);
        voting.castVote(id, VotingModule.VoteType.For);
        vm.expectRevert();
        voting.castVote(id, VotingModule.VoteType.For);
        vm.stopPrank();
    }

    function test_RevertWhen_NonOwnerVotes() public {
        uint256 id = _propose();
        vm.prank(address(0xDEAD));
        vm.expectRevert();
        voting.castVote(id, VotingModule.VoteType.For);
    }

    function test_Cancel() public {
        uint256 id = _propose();
        vm.prank(alice);
        voting.cancel(id);
        assertEq(uint256(voting.state(id)), uint256(VotingModule.ProposalState.Canceled));
    }
}
