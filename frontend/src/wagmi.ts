import { http, createConfig } from "wagmi";
import { mainnet, sepolia } from "wagmi/chains";
import { injected, walletConnect } from "wagmi/connectors";
import { config as appConfig } from "./config";

/// wagmi configuration. We support injected wallets (MetaMask, Rabby) plus WalletConnect.
/// Sepolia is the default working chain for the DEGEN-DAO demo Safe.
export const wagmiConfig = createConfig({
  chains: [sepolia, mainnet],
  connectors: [
    injected(),
    ...(appConfig.walletConnectProjectId
      ? [walletConnect({ projectId: appConfig.walletConnectProjectId })]
      : []),
  ],
  transports: {
    [sepolia.id]: http(appConfig.rpcUrl),
    [mainnet.id]: http(),
  },
});

declare module "wagmi" {
  interface Register {
    config: typeof wagmiConfig;
  }
}
