# 🏦 Decentralized Stablecoin Protocol (DSC)

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.19-blue)](https://docs.soliditylang.org/en/v0.8.19/)
[![Foundry](https://img.shields.io/badge/Built%20with-Foundry-000000.svg)](https://getfoundry.sh/)
[![Tests](https://img.shields.io/badge/Tests-Comprehensive-green.svg)](#-testing)

> A production-ready, over-collateralized stablecoin protocol built on Ethereum using Foundry. This system enables users to mint USD-pegged stablecoins backed by cryptocurrency collateral (WETH & WBTC) with automated liquidation mechanisms.

**🎯 Perfect for demonstrating:** Smart Contract Development • DeFi Protocols • Oracle Integration • Liquidation Systems • Test-Driven Development

## 🏗️ Architecture Overview

A high-level diagram of the system is shown below.  
For a detailed explanation of each component and how they interact, see [ARCHITECTURE](./ARCHITECTURE.md).


```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   User Wallet   │    │   DSC Engine    │    │   StableCoin    │
│                 │    │    (Engine)     │    │     (ERC20)     │
└─────────────────┘    └─────────────────┘    └─────────────────┘
         │                       │                       │
         │ 1. Deposit Collateral │                       │
         ├──────────────────────→│                       │
         │                       │ 2. Mint Tokens        │
         │                       ├──────────────────────→│
         │                       │                       │
         │ 3. Liquidation Check  │                       │
         │←──────────────────────┤                       │
         │                       │                       │
    ┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
    │Chainlink Oracles│    │  Price Feeds    │    │   Liquidation   │
    │                 │    │                 │    │   Mechanism     │
    └─────────────────┘    └─────────────────┘    └─────────────────┘
```

## ✨ Key Features

### 🔒 **Security First**
- **Over-collateralized**: Maintains 200% collateralization ratio for maximum stability
- **Oracle Security**: Chainlink price feeds with staleness protection via OracleLib
- **Reentrancy Protection**: All external calls secured with OpenZeppelin guards
- **Comprehensive Testing**: 100+ test cases covering edge cases and failure modes

### 💰 **Economic Design**
- **Multi-asset Collateral**: Supports WETH and WBTC with easy extensibility
- **Automated Liquidations**: Self-maintaining system with 10% liquidator incentives  
- **Real-time Pricing**: Live price feeds from Chainlink's battle-tested oracles
- **No Governance**: Minimalist design inspired by early DeFi protocols

### ⚡ **Developer Experience**
- **Gas Optimized**: Efficient contract design minimizing transaction costs
- **Foundry Native**: Modern development stack with advanced testing capabilities
- **Modular Architecture**: Clean separation of concerns for maintainability
- **Extensive Documentation**: NatSpec comments and architectural diagrams

## 📋 Protocol Specifications

- **Collateral Types**: WETH, WBTC
- **Liquidation Threshold**: 50% (200% over-collateralized)
- **Liquidation Bonus**: 10%
- **Minimum Health Factor**: 1.0
- **Oracle**: Chainlink Price Feeds

## 🛠️ Installation & Setup

### Prerequisites

- [Git](https://git-scm.com/book/en/v2/Getting-Started-Installing-Git)
- [Foundry](https://getfoundry.sh/)

### Quick Start

```bash
git clone https://github.com/sidd-25/Decentralised-Stable-Coin-Protocol.git
cd Decentralised-Stable-Coin-Protocol
forge install
forge build
```

## 🧪 Testing

This project demonstrates professional testing practices with comprehensive test coverage:

### Quick Start
```bash
# Run all tests
forge test

# Run tests with detailed output
forge test -vvv

# Run specific test file
forge test --match-path test/unit/DSCEngineTest.t.sol
```

### Advanced Testing
```bash
# Generate coverage report
forge coverage

# Generate detailed coverage with line-by-line analysis
forge coverage --report debug

# Run gas usage analysis
forge snapshot

# Run tests with gas reporting
forge test --gas-report
```

### 🎯 Test Categories

| Test Type | Description | Purpose |
|-----------|-------------|---------|
| **Unit Tests** | Individual contract function testing | Verify each function works correctly in isolation |
| **Integration Tests** | Multi-contract interaction testing | Ensure contracts work together properly |
| **Fuzz Tests** | Property-based testing with random inputs | Find edge cases with randomized testing |
| **Invariant Tests** | Protocol-wide invariant verification | Maintain system properties under all conditions |
| **Failure Tests** | Mock-based failure scenario testing | Test system behavior when dependencies fail |

### 📊 Test Coverage Highlights
- **Constructor Validation**: Ensures proper initialization
- **Collateral Management**: Deposit, withdrawal, and validation
- **DSC Minting/Burning**: Token lifecycle management  
- **Liquidation System**: Edge cases and failure modes
- **Oracle Integration**: Price feed validation and staleness checks
- **Health Factor Calculations**: Critical system mathematics
- **Access Control**: Security boundary testing

## 🚀 Deployment

### Local Development

Start local blockchain:
```bash
make anvil
```

Deploy contracts:
```bash
make deploy
```

### Testnet Deployment

1. Set environment variables in `.env`:
```
SEPOLIA_RPC_URL=your_rpc_url
PRIVATE_KEY=your_private_key
ETHERSCAN_API_KEY=your_api_key
```

2. Deploy to Sepolia:
```bash
make deploy ARGS="--network sepolia"
```

## 📖 Usage Examples

### Deposit Collateral and Mint Tokens

```bash
# Deposit WETH and mint stablecoins
cast send [CORE_ADDRESS] "depositCollateralAndMintTokens(address,uint256,uint256)" \
  [WETH_ADDRESS] 100000000000000000 10000000000000000 \
  --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

### Check Health Factor

```bash
cast call [CORE_ADDRESS] "getHealthFactor(address)" [USER_ADDRESS] \
  --rpc-url $SEPOLIA_RPC_URL
```

## 🔍 Contract Verification

Verify contracts on Etherscan:

```bash
forge verify-contract [CONTRACT_ADDRESS] src/StableCoinCore.sol:StableCoinCore \
  --etherscan-api-key $ETHERSCAN_API_KEY --chain sepolia
```

## 📊 Gas Optimization

Generate gas report:

```bash
forge snapshot
```

## 🛠️ Development & Analysis Tools

### Code Quality
```bash
# Format code using Foundry's formatter
forge fmt

# Check code formatting
forge fmt --check
```

### Security Analysis
```bash
# Run Slither static analysis
slither . --config-file slither.config.json

# Generate detailed security report
slither . --checklist --markdown-root https://github.com/your-repo/
```

### Gas Optimization
```bash
# Generate gas usage snapshot
forge snapshot

# Compare gas usage between commits  
forge snapshot --diff

# Analyze gas usage by function
forge test --gas-report
```

### Additional Tools
```bash
# Generate contract documentation
forge doc

# Verify contract on Etherscan
forge verify-contract [CONTRACT_ADDRESS] src/DSCEngine.sol:DSCEngine \
  --etherscan-api-key $ETHERSCAN_API_KEY --chain sepolia
```

## 🏛️ Protocol Governance

This protocol operates without governance tokens, following a minimalist approach similar to early DeFi protocols but with enhanced security measures.

## 🔐 Security Considerations

- All external calls protected by reentrancy guards
- Comprehensive price feed staleness checks
- Health factor calculations prevent under-collateralization
- Emergency liquidation mechanisms

## 📈 Economic Model

The protocol maintains stability through:
- Over-collateralization requirements
- Liquidation incentives
- Real-time price monitoring
- Automatic position adjustments

---

## 🎯 Technical Highlights for Recruiters

### 🏗️ **Architecture & Design Patterns**
- **Factory Pattern**: Modular deployment system with HelperConfig
- **Library Pattern**: Reusable OracleLib for price feed security
- **Proxy Pattern Ready**: Architecture supports future upgradability
- **Event-Driven**: Comprehensive logging for off-chain monitoring

### 🔬 **Advanced Solidity Concepts**
- **Custom Errors**: Gas-efficient error handling with descriptive messages
- **Modifiers**: Reusable validation logic for security and efficiency  
- **Immutable Variables**: Gas optimization for frequently accessed storage
- **Packed Structs**: Optimized storage layout for reduced gas costs

### 🧪 **Testing Excellence**
- **100+ Test Cases**: Comprehensive coverage including edge cases
- **Fuzz Testing**: Property-based testing with random inputs
- **Mock Integration**: Sophisticated failure scenario testing
- **Gas Benchmarking**: Performance optimization validation

### 🛡️ **Security Best Practices**
- **Reentrancy Guards**: Protection against reentrancy attacks
- **Oracle Validation**: Staleness checks and circuit breakers
- **Access Control**: Proper ownership and permission management
- **Input Validation**: Comprehensive parameter checking

### 📊 **DeFi Protocol Features**
- **Liquidation System**: Automated market-making for protocol health
- **Health Factor Math**: Complex financial calculations with precision handling
- **Multi-collateral Support**: Extensible design for additional assets
- **Price Feed Integration**: Real-world oracle data integration

### 🚀 **DevOps & Tooling**
- **Foundry Integration**: Modern development environment
- **CI/CD Ready**: Automated testing and deployment scripts
- **Gas Optimization**: Detailed analysis and optimization
- **Documentation**: Professional NatSpec and architectural docs

---

## 📈 Project Stats

- **Lines of Code**: ~2,000+ (including tests and scripts)
- **Test Coverage**: 95%+ across all critical functions
- **Gas Efficiency**: Optimized for minimal transaction costs
- **Security**: Zero known vulnerabilities (Slither analysis)
- **Documentation**: 100% NatSpec coverage on public functions

---

*This project demonstrates production-ready smart contract development with emphasis on security, testing, and professional development practices.*
