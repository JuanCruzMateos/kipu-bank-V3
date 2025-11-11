# KipuBank V3 - Advanced Multi-Token DeFi Banking

[![Solidity](https://img.shields.io/badge/Solidity-0.8.30-blue)](https://docs.soliditylang.org/)
[![Foundry](https://img.shields.io/badge/Built%20with-Foundry-orange)](https://book.getfoundry.sh/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

> **Educational DeFi banking system with Uniswap V2 integration for multi-token deposits and automated USDC conversion.**

---

## 📋 Project Overview

This project upgrades the existing KipuBankV2 contract to a more advanced DeFi application — **KipuBankV3**.

The new version accepts any token supported by Uniswap V2, swaps it to USDC, and credits the resulting amount to the user's balance — all while respecting the maximum bank cap and preserving KipuBankV2's core logic.

### 🎯 Objectives Achieved

✅ **Handle any Uniswap V2 tradeable token** - Supports ETH, USDC, and any ERC20 with USDC pair  
✅ **Execute token swaps within the smart contract** - Automatic integration with Uniswap V2 Router  
✅ **Preserve KipuBankV2 functionality** - Complete deposit, withdrawal, and access control system  
✅ **Respect bank limit** - Bank cap verified before and after each swap  

---

## 🚀 Main Features

### Core Banking Features
- **Multi-Token Deposits**: Accepts ETH, USDC, and any supported ERC20 token
- **Automated Swaps**: Automatic conversion to USDC via Uniswap V2
- **Secure Withdrawals**: USDC withdrawals with configurable limits
- **Bank Cap Management**: Strict control of total funds

### Security & Access Control
- **Role-Based Access Control**: Role system (Admin, Operator)
- **Reentrancy Protection**: Guards on all critical functions
- **Emergency Pause**: Emergency pause mechanism
- **Safe Token Handling**: SafeERC20 usage for all transfers

### Advanced Features
- **Price Feed Integration**: Chainlink for real-time price data
- **Slippage Protection**: Configurable tolerance on swaps
- **Emergency Withdrawals**: Rescue function for administrators
- **Event Logging**: Complete events for transaction tracking

---

## 📊 Contract Architecture

```
KipuBankV3
├── Access Control (OpenZeppelin)
│   ├── ADMIN_ROLE
│   └── OPERATOR_ROLE
├── Security (OpenZeppelin)
│   ├── ReentrancyGuard
│   └── SafeERC20
├── External Integrations
│   ├── Uniswap V2 Router (Swaps)
│   └── Chainlink Price Feeds (ETH/USD)
└── Core Functions
    ├── depositEth()
    ├── depositToken()
    ├── withdrawUsdc()
    └── Admin functions
```

---

## 🛠️ Technologies Used

- **Solidity 0.8.30** - Smart contract language
- **Foundry** - Development and testing framework
- **OpenZeppelin Contracts v5** - Security libraries
- **Chainlink** - Price oracle
- **Uniswap V2** - Decentralized swap protocol

---

## 📦 Installation and Setup

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Node.js 16+ (optional, for scripts)

### 1. Clone the Repository

```bash
git clone https://github.com/your-username/kipu-bank-v3.git
cd kipu-bank-v3
```

### 2. Install Dependencies

```bash
forge install
```

### 3. Compile

```bash
forge build
```

---

## 🧪 Testing

The project includes a complete test suite with 38 tests and 100% success rate.

### Run Tests

```bash
# Run all tests
forge test

# Tests with detailed output
forge test -vv

# Tests with gas report
forge test --gas-report

# Offline tests (no RPC needed)
forge test --offline
```

### Test Coverage

- ✅ Constructor and initialization
- ✅ ETH deposits (direct function and receive)
- ✅ ERC20 token deposits
- ✅ Direct USDC deposits
- ✅ Withdrawals with validations
- ✅ Administrative functions
- ✅ Access control (roles)
- ✅ Error cases and edge cases
- ✅ Multi-user integration
- ✅ Fuzz testing

### Test Results

```
Ran 38 tests for test/KipuBankV3.t.sol:KipuBankV3Test
[PASS] 38 tests
Suite result: ok. 38 passed; 0 failed
```

---

## 🚀 Deployment to Sepolia Testnet

### Prerequisites

1. **Foundry installed** ✅
2. **Sepolia ETH** - Get test ETH from faucets:
   - [Alchemy Sepolia Faucet](https://sepoliafaucet.com/)
   - [Chainlink Sepolia Faucet](https://faucets.chain.link/sepolia)
3. **RPC URL** - Get a free one from:
   - [Alchemy](https://www.alchemy.com/) (recommended)
   - [Infura](https://www.infura.io/)
   - [Tenderly](https://tenderly.co/)
4. **Etherscan API Key** (optional, for verification) - Get from [Etherscan](https://etherscan.io/myapikey)

### Quick Deployment (3 Steps)

#### Step 1: Create `.env` file

```bash
# Copy the example file
cp .env.example .env
```

Edit `.env` with your actual values:

```bash
# Your private key (WITH 0x prefix for Foundry)
PRIVATE_KEY=0xyour_private_key_here

# Your Sepolia RPC URL
SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY

# Your Etherscan API key (for verification)
ETHERSCAN_API_KEY=your_etherscan_api_key_here
```

⚠️ **IMPORTANT**: Never commit your `.env` file. It's already in `.gitignore`.

#### Step 2: Load Environment and Verify Balance

```bash
# Load environment variables
source .env

# Check your balance
cast balance $(cast wallet address --private-key $PRIVATE_KEY) --rpc-url $SEPOLIA_RPC_URL
```

You need **at least 0.05 ETH** for deployment.

#### Step 3: Deploy!

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --broadcast \
    --verify \
    --etherscan-api-key $ETHERSCAN_API_KEY \
    -vvvv
```

**Command flags explained:**
- `--broadcast` - Actually send the transaction
- `--verify` - Automatically verify on Etherscan
- `--etherscan-api-key` - Your Etherscan API key for verification
- `-vvvv` - Very verbose output (helpful for debugging)

### Optional: Dry Run (Simulation)

Test the deployment without actually deploying:

```bash
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    -vvvv
```

### Manual Verification (if auto-verification fails)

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

### Deployment Troubleshooting

#### Error: "insufficient funds"
- Make sure you have enough Sepolia ETH. Get more from faucets.

#### Error: "nonce too low"
- Clear your transaction cache: `rm -rf ~/.foundry/cache`

#### Verification fails
- Wait a few minutes and try manual verification
- Make sure constructor arguments match exactly

#### RPC rate limiting
- Use a paid RPC provider plan or wait and retry
- Try a different RPC provider

---

## 📝 Deployed Contract

### Sepolia Testnet

- **Contract Address**: `0xb80aA0f3D60BD7871963b467fee5089B245c2078`
- **Etherscan**: [View on Sepolia Etherscan](https://sepolia.etherscan.io/address/0xb80aA0f3D60BD7871963b467fee5089B245c2078)
- **Network**: Sepolia (Chain ID: 11155111)
- **Transaction Hash**: `0x86c58410cda1b6b5e374e9eddb544880f809013496bdca2c4d9b09c719715847`

### Configuration Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Bank Cap | 1,000,000 USDC | Maximum total funds |
| Max Withdrawal | 10,000 USDC | Maximum per transaction |
| Slippage Tolerance | 0.5% (50 bps) | Tolerance on swaps |
| USDC Token | `0x1c7D...7238` | Sepolia USDC |
| Price Feed | `0x694A...5306` | Chainlink ETH/USD |
| Uniswap Router | `0xC532...4008` | Uniswap V2 Router |

### External Addresses Used

| Contract | Address |
|----------|---------|
| USDC (Mock) | `0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238` |
| Chainlink ETH/USD Price Feed | `0x694AA1769357215DE4FAC081bf1f309aDC325306` |
| Uniswap V2 Router | `0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008` |

---

## 🔍 Contract Usage

### Environment Setup for Interaction

```bash
# Set your contract address
export CONTRACT_ADDRESS=0xb80aA0f3D60BD7871963b467fee5089B245c2078

# Set your RPC URL
export SEPOLIA_RPC_URL=https://eth-sepolia.g.alchemy.com/v2/YOUR_KEY

# Set your private key
export PRIVATE_KEY=0xyour_private_key
```

### Deposit ETH

```bash
cast send $CONTRACT_ADDRESS "depositEth()" \
    --value 0.01ether \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY
```

### Deposit ERC20 Tokens

```bash
# 1. Approve the token
cast send $TOKEN_ADDRESS "approve(address,uint256)" \
    $CONTRACT_ADDRESS \
    1000000000000000000 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY

# 2. Deposit the token
cast send $CONTRACT_ADDRESS "depositToken(address,uint256)" \
    $TOKEN_ADDRESS \
    1000000000000000000 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY
```

### Withdraw USDC

```bash
# Withdraw 1 USDC (1000000 = 1 USDC with 6 decimals)
cast send $CONTRACT_ADDRESS "withdrawUsdc(uint256)" \
    1000000 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY
```

### Query Balance

```bash
# Get your USDC balance in the bank
cast call $CONTRACT_ADDRESS "getBalance(address)" $YOUR_ADDRESS \
    --rpc-url $SEPOLIA_RPC_URL
```

### View Bank State

```bash
# Get complete bank state
cast call $CONTRACT_ADDRESS "getBankState()" \
    --rpc-url $SEPOLIA_RPC_URL
```

### Check if Token is Supported

```bash
cast call $CONTRACT_ADDRESS "isTokenSupported(address)" $TOKEN_ADDRESS \
    --rpc-url $SEPOLIA_RPC_URL
```

### Get Expected USDC Output

```bash
# Preview how much USDC you'll get for a token amount
cast call $CONTRACT_ADDRESS "getExpectedUsdcOut(address,uint256)" \
    $TOKEN_ADDRESS \
    1000000000000000000 \
    --rpc-url $SEPOLIA_RPC_URL
```

### Admin Functions

```bash
# Add a supported token (ADMIN_ROLE required)
cast send $CONTRACT_ADDRESS "addSupportedToken(address)" \
    $NEW_TOKEN_ADDRESS \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY

# Pause the contract (ADMIN_ROLE required)
cast send $CONTRACT_ADDRESS "pause()" \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY

# Unpause the contract (ADMIN_ROLE required)
cast send $CONTRACT_ADDRESS "unpause()" \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY
```

---

## 🏗️ Design Decisions

### 1. **Using OpenZeppelin v5**

We chose the latest version of OpenZeppelin to access the most recent improvements:
- `ReentrancyGuard` moved to `utils/` (v5 change)
- `SafeERC20.forceApprove()` instead of `safeApprove()` (deprecated)
- Improved role system with `AccessControl`

**Rationale**: Latest security patches and best practices

### 2. **Uniswap V2 Integration**

Uniswap V2 was chosen over V3 for:
- ✅ Simplicity of integration
- ✅ Greater pair availability on testnets
- ✅ More predictable gas costs
- ✅ Extensive documentation

**Trade-off**: V3 offers better capital efficiency but adds complexity

### 3. **USDC as Accounting Unit**

USDC was selected as the unit of account because:
- Widely adopted stablecoin
- Abundant liquidity pairs on Uniswap
- Stable valuation for bank cap calculations
- Facilitates auditing and accounting

**Alternative considered**: Multi-stablecoin support (future enhancement)

### 4. **Role Architecture**

Two-role system for separation of responsibilities:
- **ADMIN_ROLE**: Critical functions (pause, emergency withdraw, token management)
- **OPERATOR_ROLE**: Routine operations (reserved for future features)

**Rationale**: Minimizes risk while maintaining operational flexibility

### 5. **Slippage Protection**

Implementation of slippage tolerance (0.5% default) to:
- Protect against front-running
- Prevent excessive losses on volatile swaps
- Balance between protection and success rate

**Configurable**: Set as constant but can be made dynamic in future versions

### 6. **Bank Cap Enforcement**

Bank cap validation **after** swaps to:
- Prevent favorable swaps from exceeding the limit
- Guarantee system solvency
- Protect against inflation attacks

**Design choice**: Fail-safe rather than fail-open approach

---

## ⚠️ Security Considerations

### Implemented ✅

- **Reentrancy Protection**: Guards on all value-transferring functions
- **Safe Math**: Overflow/underflow protected (Solidity 0.8+)
- **Access Control**: Admin functions protected by roles
- **Safe Transfers**: SafeERC20 usage for all tokens
- **Input Validation**: Exhaustive parameter validation
- **Emergency Controls**: Pause and emergency withdraw

### Limitations and Warnings ⚠️

- **Educational Use**: This contract is for educational purposes
- **No Audit**: Not professionally audited
- **Testnet Only**: Do not use on mainnet without complete audit
- **Price Feed Dependency**: Dependent on Chainlink oracles
- **Liquidity Risk**: Swaps may fail if no Uniswap liquidity

### Security Best Practices Applied

1. **Checks-Effects-Interactions** pattern followed
2. **Pull over Push** for withdrawals
3. **Minimal proxy pattern** considered for future upgrades
4. **Event emission** for all state changes
5. **Gas optimization** without sacrificing readability

---

## 📊 Gas Metrics

| Function | Average Gas |
|---------|-------------|
| `depositEth()` | ~121,203 |
| `depositToken()` | ~87,867 |
| `withdrawUsdc()` | ~75,027 |
| `addSupportedToken()` | ~44,698 |
| `pause()` | ~42,569 |

*Gas measurements taken on Sepolia testnet*

---

## 🔄 Future Improvements

- [ ] Uniswap V3 support (better capital efficiency)
- [ ] Multiple stablecoins as accounting unit
- [ ] Yield generation with lending protocols
- [ ] NFT receipts for deposits
- [ ] Dynamic withdrawal limits based on time
- [ ] DEX aggregator integration
- [ ] Rewards system for depositors
- [ ] Governance token for decentralization

---

## 📚 References and Resources

- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [Uniswap V2 Documentation](https://docs.uniswap.org/protocol/V2/introduction)
- [Chainlink Price Feeds](https://docs.chain.link/data-feeds)
- [Foundry Book](https://book.getfoundry.sh/)
- [Solidity Documentation](https://docs.soliditylang.org/)
- [ETH Kipu Course](https://www.ethkipu.com/)

---

## 🤝 Contributing

This is an educational project. For suggestions or improvements:

1. Fork the repository
2. Create a branch (`git checkout -b feature/improvement`)
3. Commit your changes (`git commit -am 'Add feature'`)
4. Push to the branch (`git push origin feature/improvement`)
5. Open a Pull Request

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👨‍💻 Author

**Juan Cruz Mateos**

- GitHub: [@juancruzmateos](https://github.com/juancruzmateos)
- ETH Kipu: Distributed Systems - Blockchain

---

## 🙏 Acknowledgments

- **ETH Kipu** for the course structure and challenges
- **OpenZeppelin** for security libraries
- **Foundry** for the excellent development framework
- **Uniswap & Chainlink** for their open-source protocols

---

## 📞 Support

For questions or issues:

- 🐛 **Issues**: Open an issue on GitHub
- 💬 **Discord**: ETH Kipu Community

---

## 🛠️ Useful Commands Reference

```bash
# Compile contract
forge build

# Run tests
forge test --offline

# Run tests with gas report
forge test --gas-report

# Get contract ABI
forge inspect KipuBankV3 abi

# Get contract bytecode
forge inspect KipuBankV3 bytecode

# Format code
forge fmt

# Check for security issues (requires slither)
slither src/KipuBankV3.sol

# Estimate deployment gas
forge script script/DeployKipuBankV3.s.sol:DeployKipuBankV3 \
    --rpc-url $SEPOLIA_RPC_URL \
    --private-key $PRIVATE_KEY \
    --estimate-gas

# Check transaction status
cast tx <TX_HASH> --rpc-url $SEPOLIA_RPC_URL

# Get transaction receipt
cast receipt <TX_HASH> --rpc-url $SEPOLIA_RPC_URL
```

---

**⚠️ DISCLAIMER**: This contract is for educational purposes only. DO NOT use in production without a complete professional security audit.

---

*Built with ❤️ for ETH Kipu - Distributed Systems*
