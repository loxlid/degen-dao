import { useState } from "react";
import { useReadContract, useWriteContract, useAccount } from "wagmi";
import { parseEther, isAddress, formatEther, zeroAddress } from "viem";
import { treasuryAbi } from "../abis";
import { config } from "../config";

const ETH = zeroAddress; // module uses address(0) to denote native ETH

export function Treasury() {
  const { isConnected } = useAccount();
  const [to, setTo] = useState("");
  const [amount, setAmount] = useState("");
  const { writeContract, isPending, data: txHash, error } = useWriteContract();

  const { data: remainingEth } = useReadContract({
    abi: treasuryAbi,
    address: config.treasuryModule,
    functionName: "remaining",
    args: [ETH],
    query: { enabled: Boolean(config.treasuryModule) },
  });

  const valid = isAddress(to) && Number(amount) > 0;

  function spend() {
    writeContract({
      abi: treasuryAbi,
      address: config.treasuryModule,
      functionName: "spendETH",
      args: [to as `0x${string}`, parseEther(amount || "0")],
    });
  }

  return (
    <div className="brutal">
      <h2>★ Treasury</h2>
      <p className="muted">
        Epoch allowance remaining:{" "}
        <b>{remainingEth !== undefined ? `${formatEther(remainingEth as bigint)} ETH` : "—"}</b>
      </p>
      <input placeholder="recipient 0x…" value={to} onChange={(e) => setTo(e.target.value)} />
      <input placeholder="amount (ETH)" value={amount} onChange={(e) => setAmount(e.target.value)} />
      <button className="btn alt" disabled={!isConnected || !valid || isPending} onClick={spend}>
        {isPending ? "Spending…" : "Spend ETH"}
      </button>
      {txHash && <p className="muted">tx: {txHash}</p>}
      {error && <p className="muted" style={{ color: "#c00" }}>{error.message.split("\n")[0]}</p>}
      <p className="muted" style={{ marginTop: 8 }}>
        Recipient must be allowlisted and within the per-epoch cap, enforced on-chain by TreasuryModule.
      </p>
    </div>
  );
}
