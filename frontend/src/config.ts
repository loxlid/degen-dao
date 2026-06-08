import type { Address } from "viem";

/// Centralized, typed access to environment configuration.
const chainId = Number(import.meta.env.VITE_CHAIN_ID ?? "11155111");

export const config = {
  chainId,
  rpcUrl: import.meta.env.VITE_RPC_URL,
  walletConnectProjectId: import.meta.env.VITE_WALLETCONNECT_PROJECT_ID,
  safeAddress: import.meta.env.VITE_SAFE_ADDRESS as Address,
  treasuryModule: import.meta.env.VITE_TREASURY_MODULE as Address,
  votingModule: import.meta.env.VITE_VOTING_MODULE as Address,
  txServiceUrl: import.meta.env.VITE_TX_SERVICE_URL,
} as const;

/// Palette — comic / neo-brutalist.
export const palette = {
  mint: "#7fdfc4",
  yellow: "#ffd93d",
  pink: "#ff6ec7",
  cream: "#f5f1e8",
  ink: "#000000",
} as const;
