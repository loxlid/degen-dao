import { useState } from "react";
import { useReadContract, useWriteContract, useAccount } from "wagmi";
import { isAddress, parseEther, stringToHex } from "viem";
import { votingAbi, PROPOSAL_STATE, VOTE_LABELS } from "../abis";
import { config } from "../config";

export function Voting() {
  const { isConnected } = useAccount();
  const [pid, setPid] = useState("0");
  const [desc, setDesc] = useState("");
  const [target, setTarget] = useState("");
  const [value, setValue] = useState("0");
  const { writeContract, isPending } = useWriteContract();

  const id = BigInt(pid || "0");

  const { data: proposal } = useReadContract({
    abi: votingAbi, address: config.votingModule, functionName: "getProposal", args: [id],
    query: { enabled: Boolean(config.votingModule) },
  });
  const { data: stateNum } = useReadContract({
    abi: votingAbi, address: config.votingModule, functionName: "state", args: [id],
    query: { enabled: Boolean(config.votingModule) },
  });

  function propose() {
    if (!isAddress(target)) return;
    writeContract({
      abi: votingAbi, address: config.votingModule, functionName: "propose",
      args: [target as `0x${string}`, parseEther(value || "0"), stringToHex(""), 0, desc],
    });
  }
  function vote(support: number) {
    writeContract({ abi: votingAbi, address: config.votingModule, functionName: "castVote", args: [id, support] });
  }
  function execute() {
    writeContract({ abi: votingAbi, address: config.votingModule, functionName: "execute", args: [id] });
  }

  const p = proposal as any;
  const total = p ? Number(p.forVotes) + Number(p.againstVotes) + Number(p.abstainVotes) : 0;
  const pct = (n: number) => (total ? `${Math.round((n / total) * 100)}%` : "0%");

  return (
    <div className="brutal">
      <h2>◆ Voting</h2>

      <h3 style={{ fontSize: 14, marginBottom: 4 }}>New proposal</h3>
      <input placeholder="target 0x…" value={target} onChange={(e) => setTarget(e.target.value)} />
      <input placeholder="value (ETH)" value={value} onChange={(e) => setValue(e.target.value)} />
      <textarea placeholder="description" value={desc} onChange={(e) => setDesc(e.target.value)} />
      <button className="btn" disabled={!isConnected || isPending} onClick={propose}>Propose</button>

      <hr style={{ margin: "16px 0", border: "1px solid #0002" }} />

      <div className="row">
        <span className="muted">Proposal id</span>
        <input style={{ width: 90 }} value={pid} onChange={(e) => setPid(e.target.value)} />
        {stateNum !== undefined && (
          <span className="tag">{PROPOSAL_STATE[Number(stateNum)] ?? "?"}</span>
        )}
      </div>

      {p && (
        <div style={{ marginTop: 12 }}>
          <p className="muted">{p.description || "(no description)"}</p>
          {(["againstVotes", "forVotes", "abstainVotes"] as const).map((k, i) => (
            <div key={k}>
              <span className="muted">{VOTE_LABELS[i]} — {pct(Number(p[k]))}</span>
              <div className="bar"><span style={{ width: pct(Number(p[k])) }} /></div>
            </div>
          ))}
        </div>
      )}

      <div className="row" style={{ marginTop: 12 }}>
        <button className="btn" disabled={!isConnected || isPending} onClick={() => vote(1)}>Vote For</button>
        <button className="btn pink" disabled={!isConnected || isPending} onClick={() => vote(0)}>Against</button>
        <button className="btn alt" disabled={!isConnected || isPending} onClick={() => vote(2)}>Abstain</button>
        <button className="btn" disabled={!isConnected || isPending} onClick={execute}>Execute</button>
      </div>
    </div>
  );
}
