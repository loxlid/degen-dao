/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_WALLETCONNECT_PROJECT_ID: string;
  readonly VITE_CHAIN_ID: string;
  readonly VITE_RPC_URL: string;
  readonly VITE_SAFE_ADDRESS: `0x${string}`;
  readonly VITE_TREASURY_MODULE: `0x${string}`;
  readonly VITE_VOTING_MODULE: `0x${string}`;
  readonly VITE_TX_SERVICE_URL: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}
