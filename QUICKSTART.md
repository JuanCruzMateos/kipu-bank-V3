# Quick Start - Deploy to Sepolia

## TL;DR - Deploy in 3 Steps

### 1. Create `.env` file

```bash
cat > .env << EOF
PRIVATE_KEY=your_private_key_without_0x_prefix
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY
ETHERSCAN_API_KEY=your_etherscan_api_key
EOF
```

### 2. Load environment and verify balance

```bash
source .env
cast balance $(cast wallet address --private-key $PRIVATE_KEY) --rpc-url $SEPOLIA_RPC_URL
```

You need **at least 0.05 ETH**. Get free Sepolia ETH:
- https://sepoliafaucet.com/
- https://faucets.chain.link/sepolia

### 3. Deploy!

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    -vvvv
```

## After Deployment

Your contract address will be shown in the output. Save it!

### Interact with your contract

```bash
# Set your contract address
CONTRACT_ADDRESS=0x... # Use the address from deployment output

# Check bank state
cast call $CONTRACT_ADDRESS "getBankState()" --rpc-url $SEPOLIA_RPC_URL

# Deposit 0.01 ETH
cast send $CONTRACT_ADDRESS "depositEth()" \
    --value 0.01ether \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY

# Check your balance (returns USDC balance in 6 decimals)
YOUR_ADDRESS=$(cast wallet address --private-key $PRIVATE_KEY)
cast call $CONTRACT_ADDRESS "getBalance(address)" $YOUR_ADDRESS --rpc-url $SEPOLIA_RPC_URL
```

## View on Etherscan

```
https://sepolia.etherscan.io/address/<YOUR_CONTRACT_ADDRESS>
```

---

For detailed instructions, see [DEPLOYMENT.md](./DEPLOYMENT.md)

