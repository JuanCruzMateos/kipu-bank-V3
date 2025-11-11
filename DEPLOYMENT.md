# KipuBankV3 Deployment Guide - Sepolia Testnet

This guide will walk you through deploying the KipuBankV3 contract to Sepolia testnet.

## Prerequisites

1. **Foundry installed** - You already have this ✅
2. **Sepolia ETH** - Get test ETH from faucets:
   - [Alchemy Sepolia Faucet](https://sepoliafaucet.com/)
   - [Infura Sepolia Faucet](https://www.infura.io/faucet/sepolia)
   - [Chainlink Sepolia Faucet](https://faucets.chain.link/sepolia)
3. **RPC URL** - Get a free one from:
   - [Alchemy](https://www.alchemy.com/) (recommended)
   - [Infura](https://www.infura.io/)
   - [QuickNode](https://www.quicknode.com/)
4. **Etherscan API Key** (optional, for verification) - Get from [Etherscan](https://etherscan.io/myapikey)

## Step 1: Set Up Environment Variables

Create a `.env` file in the project root:

```bash
# Copy the example file
cp .env.example .env
```

Edit `.env` with your actual values:

```bash
# Your private key (without 0x prefix)
PRIVATE_KEY=your_private_key_here

# Your Sepolia RPC URL
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY

# Your Etherscan API key (for verification)
ETHERSCAN_API_KEY=your_etherscan_api_key_here
```

⚠️ **IMPORTANT**: Never commit your `.env` file. It's already in `.gitignore`.

## Step 2: Load Environment Variables

```bash
source .env
```

## Step 3: Verify You Have Test ETH

Check your balance:

```bash
cast balance <YOUR_ADDRESS> --rpc-url $SEPOLIA_RPC_URL
```

You need at least 0.05 ETH for deployment.

## Step 4: Dry Run (Simulation)

Test the deployment without actually deploying:

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    -vvvv
```

## Step 5: Deploy to Sepolia

Deploy the contract:

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    -vvvv
```

**Flags explained:**
- `--broadcast` - Actually send the transaction
- `--verify` - Automatically verify on Etherscan
- `--etherscan-api-key` - Your Etherscan API key
- `-vvvv` - Very verbose output (helpful for debugging)

## Step 6: Verify Contract (if auto-verification failed)

If automatic verification fails, verify manually:

```bash
forge verify-contract \
    <DEPLOYED_CONTRACT_ADDRESS> \
    src/KipuBankV3.sol:KipuBankV3 \
    --chain sepolia \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    --constructor-args $(cast abi-encode "constructor(address,address,address,uint256,uint256,address)" \
        0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238 \
        0x694AA1769357215DE4FAC081bf1f309aDC325306 \
        0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008 \
        1000000000000 \
        10000000000 \
        <YOUR_ADDRESS>)
```

## Deployed Contract Addresses on Sepolia

The deployment script uses these addresses:

| Contract | Address |
|----------|---------|
| USDC (Mock) | `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238` |
| Chainlink ETH/USD Price Feed | `0x694AA1769357215DE4FAC081bf1f309aDC325306` |
| Uniswap V2 Router | `0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008` |

## Bank Parameters

- **Bank Cap**: 1,000,000 USDC (1M USDC)
- **Max Withdrawal Per Transaction**: 10,000 USDC (10k USDC)
- **Admin**: Your deployer address

## After Deployment

1. **Save the contract address** - You'll see it in the output
2. **View on Etherscan**: `https://sepolia.etherscan.io/address/<CONTRACT_ADDRESS>`
3. **Interact with the contract**:
   ```bash
   # Check bank state
   cast call <CONTRACT_ADDRESS> "getBankState()" --rpc-url $SEPOLIA_RPC_URL
   
   # Deposit ETH
   cast send <CONTRACT_ADDRESS> "depositEth()" \
       --value 0.01ether \
       --rpc-url $SEPOLIA_RPC_URL \
       --private-key $PRIVATE_KEY
   
   # Check your balance
   cast call <CONTRACT_ADDRESS> "getBalance(address)" <YOUR_ADDRESS> --rpc-url $SEPOLIA_RPC_URL
   ```

## Troubleshooting

### Error: "insufficient funds"
- Make sure you have enough Sepolia ETH. Get more from faucets.

### Error: "nonce too low"
- Clear your transaction cache: `rm -rf ~/.foundry/cache`

### Verification fails
- Wait a few minutes and try manual verification
- Make sure constructor arguments match exactly

### RPC rate limiting
- Use a paid RPC provider plan or wait and retry

## Alternative: Deploy with Create2 (Deterministic Address)

If you want the same address across networks:

```bash
forge create src/KipuBankV3.sol:KipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --constructor-args \
        0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238 \
        0x694AA1769357215DE4FAC081bf1f309aDC325306 \
        0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008 \
        1000000000000 \
        10000000000 \
        <YOUR_ADDRESS> \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY
```

## Security Notes

⚠️ **NEVER** share or commit your:
- Private key
- Seed phrase
- `.env` file

✅ **ALWAYS**:
- Use a test wallet for testnet deployments
- Keep mainnet and testnet wallets separate
- Double-check addresses before deployment

## Next Steps

After successful deployment:
1. Add more supported tokens via `addSupportedToken()`
2. Grant operator roles if needed via `grantRole()`
3. Test all functions thoroughly before using with real value
4. Consider deploying to other testnets (Goerli, Arbitrum Sepolia, etc.)

## Useful Commands

```bash
# Get contract ABI
forge inspect KipuBankV3 abi

# Get contract bytecode
forge inspect KipuBankV3 bytecode

# Estimate deployment gas
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY --estimate-gas

# Check deployment status
cast tx <TX_HASH> --rpc-url $SEPOLIA_RPC_URL
```

---

**Good luck with your deployment! 🚀**

