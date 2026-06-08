import { useAccount, useConnect, useDisconnect } from "wagmi";

function short(a?: string) { return a ? `${a.slice(0, 6)}…${a.slice(-4)}` : ""; }

export function ConnectBar() {
  const { address, isConnected, chain } = useAccount();
  const { connectors, connect, isPending } = useConnect();
  const { disconnect } = useDisconnect();

  return (
    <div className="brutal row" style={{ justifyContent: "space-between" }}>
      <div className="row">
        <span className="tag">DEGEN-DAO</span>
        <span className="muted">{chain?.name ?? "no network"}</span>
      </div>
      {isConnected ? (
        <div className="row">
          <span className="tag" style={{ background: "var(--yellow)" }}>{short(address)}</span>
          <button className="btn pink" onClick={() => disconnect()}>Disconnect</button>
        </div>
      ) : (
        <div className="row">
          {connectors.map((c) => (
            <button key={c.uid} className="btn" disabled={isPending} onClick={() => connect({ connector: c })}>
              {c.name}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
