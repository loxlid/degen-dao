// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import { Script, console2 } from "forge-std/Script.sol";
import { TreasuryModule } from "../src/TreasuryModule.sol";
import { VotingModule } from "../src/VotingModule.sol";

/// @title DeployModules
/// @notice Deploys the DEGEN-DAO Safe modules and prints the follow-up enablement steps.
/// @dev After deployment, each module must be enabled on the target Safe via a normal
///      multisig transaction calling `enableModule(address)` on the Safe. This script only
///      deploys the module contracts; it does not (and cannot) enable them unilaterally.
///
/// Usage:
///   SAFE_ADDRESS=0x... forge script script/Deploy.s.sol:DeployModules \
///     --rpc-url $SEPOLIA_RPC_URL --broadcast --verify
contract DeployModules is Script {
    function run() external returns (TreasuryModule treasury, VotingModule voting) {
        address safe = vm.envAddress("SAFE_ADDRESS");

        // Tunables (override via env if desired).
        uint64 epochLength = uint64(vm.envOr("TREASURY_EPOCH", uint256(7 days)));
        uint64 votingPeriod = uint64(vm.envOr("VOTING_PERIOD", uint256(3 days)));
        uint16 quorumBps = uint16(vm.envOr("QUORUM_BPS", uint256(5_000))); // 50%

        uint256 pk = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(pk);

        treasury = new TreasuryModule(safe, epochLength);
        voting = new VotingModule(safe, votingPeriod, quorumBps);

        vm.stopBroadcast();

        console2.log("Safe:           ", safe);
        console2.log("TreasuryModule: ", address(treasury));
        console2.log("VotingModule:   ", address(voting));
        console2.log("");
        console2.log("Next: enable each module on the Safe with enableModule(address):");
        console2.log("  enableModule(", address(treasury), ")");
        console2.log("  enableModule(", address(voting), ")");
    }
}
