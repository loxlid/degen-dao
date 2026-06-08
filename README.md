# ◆ DEGEN-DAO

> Lightweight multisig wallet with a comic-style UI for small DAOs. Built on **Safe**, with custom modules for **treasury** and **voting**.

A pragmatic alternative to heavyweight governance stacks. DEGEN-DAO keeps the battle-tested Safe smart account as the source of truth and layers two small, auditable **Safe Modules** on top:

- **TreasuryModule** — per-epoch spend allowances + recipient allowlist. Owners can move funds within guardrails without a full multisig ceremony every time.
- **VotingModule** — on-chain proposals, For / Against / Abstain voting, quorum, and execution via `execTransactionFromModule`.

## Architecture

```
        ┌─────────────────────┐
        │     Safe (n/m)      │   ← holds the funds, owns everything
        └──────────┬──────────┘
                   │ enableModule()
        ┌──────────┴───────────┐
        ▼                      ▼
┌────────────────┐    ┌────────────────┐
│ TreasuryModule │    │  VotingModule  │
│ caps + allow-  │    │ propose / vote │
│ list spending  │    │ / execute      │
└────────────────┘    └────────────────┘
        │                      │
        └──── execTransactionFromModule ────► Safe executes
```

Both modules call back into the Safe through the standard module interface (`execTransactionFromModule`), so the Safe never gives up custody — it just delegates *constrained* execution rights.

## Tech stack

- **Contracts:** Solidity ^0.8.20, Foundry, Safe module interface, OpenZeppelin
- **Frontend:** React 18 + Vite + TypeScript, wagmi + viem, `@safe-global/protocol-kit` & `api-kit`

## Repo layout

```
contracts/        Foundry project
  src/
    ModuleBase.sol        shared base (safe binding, enable guard)
    TreasuryModule.sol    epoch allowances + allowlist
    VotingModule.sol      proposals + voting + execution
    interfaces/           ISafe, IDegenModule
  test/                   Foundry tests + MockSafe
  script/Deploy.s.sol     deployment script
frontend/         Vite + React dashboard
  src/
    App.tsx, main.tsx
    components/  ConnectBar, Treasury, Voting
    abis/        hand-written module ABIs
    wagmi.ts, config.ts
```

## Quick start

### Contracts

```bash
cd contracts
forge install
forge build
forge test -vvv
# deploy (set keys in contracts/.env first)
forge script script/Deploy.s.sol --rpc-url $RPC_URL --broadcast
```

After deploy, enable each module on your Safe (`enableModule(moduleAddress)`).

### Frontend

```bash
cd frontend
cp .env.example .env   # fill in Safe + module addresses, RPC, WalletConnect id
npm install
npm run dev
```

## Environment

| Var | Where | Purpose |
|-----|-------|---------|
| `VITE_CHAIN_ID` | frontend | target chain (default Sepolia) |
| `VITE_RPC_URL` | frontend | RPC endpoint |
| `VITE_SAFE_ADDRESS` | frontend | the Safe address |
| `VITE_TREASURY_MODULE` | frontend | deployed TreasuryModule |
| `VITE_VOTING_MODULE` | frontend | deployed VotingModule |
| `VITE_WALLETCONNECT_PROJECT_ID` | frontend | WalletConnect (optional) |

## Security notes

These modules grant the Safe's execution rights under constraints. **Audit before mainnet use.** The allowlist + epoch caps limit blast radius, but a module is still privileged code. Test thoroughly on a testnet Safe first.

## License

MIT © Loxee
