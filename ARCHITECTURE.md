# 🏗️ Decentralized Stablecoin Protocol - Architecture

## 📋 System Overview

The **Decentralized Stablecoin Protocol (DSC)** is a robust, over-collateralized stablecoin system that maintains a USD peg through cryptocurrency collateral (WETH and WBTC). Inspired by MakerDAO but simplified for transparency and security.

### 🎯 Core Objectives
- **Stability**: Maintain 1 DSC = $1 USD through over-collateralization
- **Security**: Battle-tested patterns with comprehensive safety mechanisms  
- **Decentralization**: No governance tokens or centralized control
- **Transparency**: Open-source with extensive documentation and testing

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        USER INTERFACE                           │
│                      ┌─────────────┐                            │
│                      │ User Wallet │                            │
│                      └─────────────┘                            │
└─────────────────────────┬───────────────────────────────────────┘
                          │
┌─────────────────────────▼───────────────────────────────────────┐
│                     CORE PROTOCOL                               │
│  ┌─────────────────┐              ┌─────────────────┐           │
│  │ StableCoinCore  │◄────────────►│   DSC Engine    │           │
│  │    Contract     │              │   Contract      │           │
│  └─────────────────┘              └─────────────────┘           │
└─────────────────────────┬───────────────────────────────────────┘
                          │
┌─────────────────────────▼───────────────────────────────────────┐
│                 EXTERNAL DEPENDENCIES                           │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐              │
│  │    WETH     │  │    WBTC     │  │ OracleLib   │              │
│  │   Token     │  │   Token     │  │  Library    │              │
│  └─────────────┘  └─────────────┘  └─────────────┘              │
│                                                                 │
│  ┌─────────────┐              ┌─────────────┐                   │
│  │ Chainlink   │              │ Chainlink   │                   │
│  │  ETH/USD    │              │  BTC/USD    │                   │
│  │ Price Feed  │              │ Price Feed  │                   │
│  └─────────────┘              └─────────────┘                   │
└─────────────────────────────────────────────────────────────────┘

PROTOCOL FUNCTIONS:
├── Deposit Collateral
├── Mint StableTokens  
├── Redeem Collateral
├── Burn StableTokens
└── Liquidation System
```

## Component Breakdown

### StableCoinCore Contract
**Primary Engine of the Protocol**

- **Collateral Management**: Handles WETH and WBTC deposits/withdrawals
- **Token Minting**: Controls StableToken creation based on collateral ratios
- **Health Factor Monitoring**: Ensures users maintain 200% over-collateralization
- **Liquidation Engine**: Automatically liquidates under-collateralized positions
- **Price Feed Integration**: Fetches real-time prices from Chainlink oracles

### StableToken Contract
**ERC20 Stablecoin Implementation**

- **USD Pegged Value**: Maintains 1:1 parity with USD
- **Controlled Supply**: Only StableCoinCore can mint/burn tokens
- **Standard ERC20**: Full compatibility with DeFi ecosystem
- **Burnable**: Supports token burning for collateral redemption

### OracleLib Library
**Price Feed Security Layer**

- **Stale Price Protection**: Validates price feed freshness
- **Circuit Breaker**: Prevents operations with outdated prices
- **Chainlink Integration**: Standardized oracle interface

## Data Flow Diagrams

### Deposit & Mint Flow
```
User Wallet
    ↓ (1) Approve WETH/WBTC
StableCoinCore
    ↓ (2) Transfer Collateral
    ↓ (3) Update Collateral Balance
    ↓ (4) Check Health Factor
    ↓ (5) Mint Request
StableToken
    ↓ (6) Mint Tokens to User
User Wallet
```

### Liquidation Flow
```
Liquidator
    ↓ (1) Identify Under-collateralized User
StableCoinCore
    ↓ (2) Verify Health Factor < 1.0
    ↓ (3) Calculate Liquidation Amount
    ↓ (4) Transfer Bonus Collateral to Liquidator
    ↓ (5) Burn Liquidator's StableTokens
StableToken
    ↓ (6) Reduce Total Supply
Protocol
```

## Security Model

### Over-collateralization
- **Minimum Ratio**: 200% (50% liquidation threshold)
- **Buffer Zone**: Prevents immediate liquidation on price volatility
- **Health Factor**: Continuous monitoring of position safety

### Oracle Security
- **Chainlink Integration**: Battle-tested price feeds
- **Staleness Checks**: Prevents outdated price usage
- **Multiple Assets**: Diversified collateral reduces single-point failures

### Access Control
- **Ownership Model**: StableToken owned by StableCoinCore
- **Reentrancy Protection**: All external calls protected
- **Input Validation**: Comprehensive parameter checking

## Economic Incentives

### Liquidation Mechanism
- **10% Bonus**: Incentivizes liquidators to maintain system health
- **Partial Liquidation**: Allows gradual position adjustment
- **Automatic Execution**: No governance delays

### Stability Maintenance
- **Arbitrage Opportunities**: Price deviations create profit incentives
- **Collateral Diversity**: Multiple asset types reduce correlation risk
- **Market-driven**: No algorithmic intervention required

## Gas Optimization

### Efficient Storage
- **Packed Structs**: Minimizes storage slots
- **Batch Operations**: Combines related actions
- **Event Logging**: Off-chain indexing support

### Function Design
- **Single Transaction**: Deposit + mint in one call
- **View Functions**: Gas-free balance checking
- **Minimal External Calls**: Reduces transaction costs

## Upgrade Path

### Current Implementation
- **Immutable Contracts**: No upgrade mechanisms
- **Parameter Flexibility**: Adjustable liquidation thresholds
- **Extensible Design**: New collateral types possible

### Future Considerations
- **Governance Integration**: Community-driven parameter updates
- **Additional Collateral**: Support for more crypto assets
- **Yield Generation**: Productive use of idle collateral
