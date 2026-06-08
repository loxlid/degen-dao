import { ConnectBar } from "./components/ConnectBar";
import { Treasury } from "./components/Treasury";
import { Voting } from "./components/Voting";

export default function App() {
  return (
    <div className="wrap">
      <header className="brutal" style={{ background: "var(--mint)" }}>
        <h1>DEGEN-DAO</h1>
        <p className="muted">Lightweight multisig for small DAOs — Safe modules with a comic UI.</p>
      </header>
      <ConnectBar />
      <div className="grid">
        <Treasury />
        <Voting />
      </div>
      <footer className="muted" style={{ textAlign: "center", padding: 20 }}>
        Built on Safe · TreasuryModule + VotingModule · © Loxee
      </footer>
    </div>
  );
}
