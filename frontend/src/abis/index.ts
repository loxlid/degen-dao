// Minimal ABIs for the DEGEN-DAO Safe modules. Hand-written to match
// TreasuryModule.sol and VotingModule.sol exactly.
export const treasuryAbi = [
  { type: "function", name: "setAllowance", stateMutability: "nonpayable",
    inputs: [{ name: "token", type: "address" }, { name: "cap", type: "uint128" }], outputs: [] },
  { type: "function", name: "setAllowlisted", stateMutability: "nonpayable",
    inputs: [{ name: "recipient", type: "address" }, { name: "allowed", type: "bool" }], outputs: [] },
  { type: "function", name: "spendETH", stateMutability: "nonpayable",
    inputs: [{ name: "to", type: "address" }, { name: "amount", type: "uint256" }], outputs: [] },
  { type: "function", name: "spendERC20", stateMutability: "nonpayable",
    inputs: [{ name: "token", type: "address" }, { name: "to", type: "address" }, { name: "amount", type: "uint256" }], outputs: [] },
  { type: "function", name: "remaining", stateMutability: "view",
    inputs: [{ name: "token", type: "address" }], outputs: [{ type: "uint256" }] },
  { type: "function", name: "safe", stateMutability: "view", inputs: [], outputs: [{ type: "address" }] },
  { type: "event", name: "TreasurySpend", inputs: [
    { name: "token", type: "address", indexed: true },
    { name: "to", type: "address", indexed: true },
    { name: "amount", type: "uint256", indexed: false } ] },
] as const;

export const votingAbi = [
  { type: "function", name: "propose", stateMutability: "nonpayable",
    inputs: [
      { name: "target", type: "address" }, { name: "value", type: "uint256" },
      { name: "data", type: "bytes" }, { name: "operation", type: "uint8" },
      { name: "description", type: "string" } ],
    outputs: [{ name: "id", type: "uint256" }] },
  { type: "function", name: "castVote", stateMutability: "nonpayable",
    inputs: [{ name: "id", type: "uint256" }, { name: "support", type: "uint8" }], outputs: [] },
  { type: "function", name: "execute", stateMutability: "nonpayable",
    inputs: [{ name: "id", type: "uint256" }], outputs: [] },
  { type: "function", name: "cancel", stateMutability: "nonpayable",
    inputs: [{ name: "id", type: "uint256" }], outputs: [] },
  { type: "function", name: "state", stateMutability: "view",
    inputs: [{ name: "id", type: "uint256" }], outputs: [{ type: "uint8" }] },
  { type: "function", name: "quorum", stateMutability: "view", inputs: [], outputs: [{ type: "uint256" }] },
  { type: "function", name: "getProposal", stateMutability: "view",
    inputs: [{ name: "id", type: "uint256" }],
    outputs: [{ type: "tuple", components: [
      { name: "proposer", type: "address" }, { name: "target", type: "address" },
      { name: "value", type: "uint256" }, { name: "data", type: "bytes" },
      { name: "operation", type: "uint8" }, { name: "startTime", type: "uint64" },
      { name: "endTime", type: "uint64" }, { name: "forVotes", type: "uint256" },
      { name: "againstVotes", type: "uint256" }, { name: "abstainVotes", type: "uint256" },
      { name: "executed", type: "bool" }, { name: "canceled", type: "bool" },
      { name: "description", type: "string" } ] }] },
  { type: "event", name: "ProposalCreated", inputs: [
    { name: "id", type: "uint256", indexed: true },
    { name: "proposer", type: "address", indexed: true } ] },
] as const;

export const PROPOSAL_STATE = ["Pending", "Active", "Defeated", "Succeeded", "Executed", "Canceled"] as const;
export const VOTE_LABELS = ["Against", "For", "Abstain"] as const;
