// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { ISafe, Operation } from "./interfaces/ISafe.sol";
import { ModuleBase } from "./ModuleBase.sol";
import { IDegenModule } from "./interfaces/IDegenModule.sol";

/// @title VotingModule
/// @notice On-chain proposal + voting layer that executes through the Safe as a module.
/// @dev Each Safe owner is a voter with equal weight (1 owner = 1 vote). Owners create
///      proposals describing a single Safe transaction. After the voting window, if quorum is
///      met and YES > NO, anyone can execute the proposal, which calls
///      {ISafe-execTransactionFromModule} to perform the encoded action. This gives small DAOs
///      a lightweight governance flow without redeploying the Safe or changing its threshold.
contract VotingModule is ModuleBase {
    /// @inheritdoc IDegenModule
    string public constant NAME = "DEGEN-DAO Voting Module";
    /// @inheritdoc IDegenModule
    string public constant VERSION = "1.0.0";

    enum ProposalState {
        Pending, // voting open
        Defeated, // failed quorum or majority
        Succeeded, // passed, awaiting execution
        Executed, // action performed
        Canceled // canceled by proposer
    }

    enum VoteType {
        Against,
        For,
        Abstain
    }

    /// @notice A single governance proposal targeting one Safe transaction.
    struct Proposal {
        address proposer;
        address target;
        uint256 value;
        Operation operation;
        uint64 start;
        uint64 end;
        uint32 forVotes;
        uint32 againstVotes;
        uint32 abstainVotes;
        bool executed;
        bool canceled;
        bytes data;
    }

    /// @notice Duration of the voting window in seconds.
    uint64 public immutable VOTING_PERIOD;

    /// @notice Minimum fraction of owners (in basis points, 1e4 = 100%) that must cast a vote
    ///         (For/Against/Abstain) for a proposal to be eligible to pass.
    uint16 public immutable QUORUM_BPS;

    uint256 public proposalCount;

    /// @notice id => proposal.
    mapping(uint256 id => Proposal proposal) private _proposals;
    /// @notice id => voter => whether they have voted.
    mapping(uint256 id => mapping(address voter => bool voted)) public hasVoted;

    event ProposalCreated(
        uint256 indexed id,
        address indexed proposer,
        address target,
        uint256 value,
        bytes data,
        uint64 start,
        uint64 end,
        string description
    );
    event VoteCast(uint256 indexed id, address indexed voter, VoteType support);
    event ProposalExecuted(uint256 indexed id);
    event ProposalCanceled(uint256 indexed id);

    error VotingClosed(uint256 id);
    error VotingOpen(uint256 id);
    error AlreadyVoted(uint256 id, address voter);
    error NotProposer(uint256 id);
    error ProposalNotSucceeded(uint256 id);
    error AlreadyFinalized(uint256 id);
    error ExecutionFailed(uint256 id);
    error UnknownProposal(uint256 id);

    /// @param _safe Safe to bind to.
    /// @param _votingPeriod Seconds the vote stays open (e.g. 3 days).
    /// @param _quorumBps Quorum as basis points of total owners (e.g. 5000 = 50%).
    constructor(address _safe, uint64 _votingPeriod, uint16 _quorumBps) ModuleBase(_safe) {
        require(_votingPeriod > 0, "period=0");
        require(_quorumBps > 0 && _quorumBps <= 10_000, "bad quorum");
        VOTING_PERIOD = _votingPeriod;
        QUORUM_BPS = _quorumBps;
    }

    // ---------------------------------------------------------------------
    // Proposal lifecycle
    // ---------------------------------------------------------------------

    /// @notice Create a proposal to execute a single Safe transaction.
    /// @param target Destination of the call the Safe will make if the proposal passes.
    /// @param value ETH value to forward.
    /// @param data Calldata for the call.
    /// @param operation Call or DelegateCall.
    /// @param description Human-readable summary (emitted, not stored).
    /// @return id The new proposal id.
    function propose(
        address target,
        uint256 value,
        bytes calldata data,
        Operation operation,
        string calldata description
    ) external onlySafeOwner returns (uint256 id) {
        if (target == address(0)) revert ZeroAddress();

        id = ++proposalCount;
        uint64 start = uint64(block.timestamp);
        uint64 end = start + VOTING_PERIOD;

        Proposal storage p = _proposals[id];
        p.proposer = msg.sender;
        p.target = target;
        p.value = value;
        p.data = data;
        p.operation = operation;
        p.start = start;
        p.end = end;

        emit ProposalCreated(id, msg.sender, target, value, data, start, end, description);
    }

    /// @notice Cast a vote on an open proposal. One vote per owner.
    function castVote(uint256 id, VoteType support) external onlySafeOwner {
        Proposal storage p = _proposals[id];
        if (p.proposer == address(0)) revert UnknownProposal(id);
        if (block.timestamp >= p.end) revert VotingClosed(id);
        if (hasVoted[id][msg.sender]) revert AlreadyVoted(id, msg.sender);

        hasVoted[id][msg.sender] = true;
        if (support == VoteType.For) p.forVotes++;
        else if (support == VoteType.Against) p.againstVotes++;
        else p.abstainVotes++;

        emit VoteCast(id, msg.sender, support);
    }

    /// @notice Execute a proposal that has closed and succeeded.
    /// @dev Permissionless: anyone may push a succeeded proposal through the Safe.
    function execute(uint256 id) external whenEnabled {
        Proposal storage p = _proposals[id];
        if (p.proposer == address(0)) revert UnknownProposal(id);
        if (p.executed || p.canceled) revert AlreadyFinalized(id);
        if (state(id) != ProposalState.Succeeded) revert ProposalNotSucceeded(id);

        p.executed = true;
        bool ok = SAFE.execTransactionFromModule(p.target, p.value, p.data, p.operation);
        if (!ok) revert ExecutionFailed(id);

        emit ProposalExecuted(id);
    }

    /// @notice Cancel a proposal before it is executed. Proposer only.
    function cancel(uint256 id) external {
        Proposal storage p = _proposals[id];
        if (p.proposer == address(0)) revert UnknownProposal(id);
        if (msg.sender != p.proposer) revert NotProposer(id);
        if (p.executed || p.canceled) revert AlreadyFinalized(id);

        p.canceled = true;
        emit ProposalCanceled(id);
    }

    // ---------------------------------------------------------------------
    // Views
    // ---------------------------------------------------------------------

    /// @notice Compute the current lifecycle state of a proposal.
    function state(uint256 id) public view returns (ProposalState) {
        Proposal storage p = _proposals[id];
        if (p.proposer == address(0)) revert UnknownProposal(id);
        if (p.canceled) return ProposalState.Canceled;
        if (p.executed) return ProposalState.Executed;
        if (block.timestamp < p.end) return ProposalState.Pending;

        uint256 totalVotes = uint256(p.forVotes) + p.againstVotes + p.abstainVotes;
        if (totalVotes < quorum() || p.forVotes <= p.againstVotes) {
            return ProposalState.Defeated;
        }
        return ProposalState.Succeeded;
    }

    /// @notice Minimum number of owner votes required for quorum, based on current owner count.
    function quorum() public view returns (uint256) {
        uint256 owners = SAFE.getOwners().length;
        return (owners * QUORUM_BPS + 9_999) / 10_000; // ceil
    }

    /// @notice Read a proposal's stored fields.
    function getProposal(uint256 id) external view returns (Proposal memory) {
        Proposal storage p = _proposals[id];
        if (p.proposer == address(0)) revert UnknownProposal(id);
        return p;
    }
}
