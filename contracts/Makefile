-include .env

.PHONY: install build test fmt clean deploy-sepolia

install:
	forge install foundry-rs/forge-std \
		OpenZeppelin/openzeppelin-contracts \
		safe-global/safe-contracts --no-commit

build:
	forge build

test:
	forge test -vvv

fmt:
	forge fmt

clean:
	forge clean

deploy-sepolia:
	forge script script/Deploy.s.sol:DeployModules \
		--rpc-url $(SEPOLIA_RPC_URL) --broadcast --verify -vvvv
