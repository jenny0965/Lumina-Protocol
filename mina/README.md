# Lumina Protocol

**Decentralized Lending with Dynamic Collateralization**

## Overview

Lumina Protocol is an innovative over-collateralized lending platform built on the Stacks blockchain, enabling users to borrow assets against their cryptocurrency holdings while maintaining protocol solvency through automated liquidation mechanics and incentive-aligned tokenomics.

## Key Features

###  Over-Collateralized Lending
- **150% Minimum Pledge Ratio**: Borrowers must maintain collateral worth 1.5x their loan value
- **Dynamic Debt Calculation**: Automatic interest accrual computed per block
- **Flexible Collateral Management**: Deposit and withdraw collateral while maintaining health ratios

###  Automated Liquidation Engine
- **130% Liquidation Trigger**: Positions are liquidated when pledge ratio falls below threshold
- **Liquidator Incentives**: 10% bounty paid in Lumina Rewards tokens
- **Instant Settlement**: On-chain liquidation execution without delays

###  Lumina Rewards Token
- **Native Protocol Token**: Earned by liquidators for maintaining system health
- **Fungible Token Standard**: Full SIP-010 compatibility
- **Incentive Alignment**: Rewards active participation in protocol security

## Protocol Mechanics

### Interest Calculation
- **Annual Yield Rate**: 5% (50 basis points)
- **Block-Based Accrual**: Interest compounds every block (~10 minutes)
- **Transparent Computation**: All calculations performed on-chain

### Collateralization Ratios
| Parameter | Value | Purpose |
|-----------|-------|---------|
| Minimum Pledge Ratio | 150% | Safe borrowing threshold |
| Liquidation Trigger | 130% | Automatic position closure |
| Liquidator Bounty | 10% | Incentive for liquidators |

## Core Functions

### For Borrowers

#### `pledge-collateral`
Deposit STX tokens as collateral to enable borrowing.
```clarity
(contract-call? .lumina-protocol pledge-collateral u1000000)
```

#### `initiate-loan`
Borrow against pledged collateral (up to 66.67% of collateral value).
```clarity
(contract-call? .lumina-protocol initiate-loan u500000)
```

#### `settle-obligation`
Repay borrowed amount plus accrued interest.
```clarity
(contract-call? .lumina-protocol settle-obligation u550000)
```

#### `reclaim-collateral`
Withdraw excess collateral while maintaining safe pledge ratios.
```clarity
(contract-call? .lumina-protocol reclaim-collateral u200000)
```

### For Liquidators

#### `execute-liquidation`
Liquidate undercollateralized positions and earn bounties.
```clarity
(contract-call? .lumina-protocol execute-liquidation 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Read-Only Functions

- `fetch-total-obligation`: Calculate current debt including interest
- `fetch-pledge-ratio`: Check collateralization health
- `verify-liquidation-eligibility`: Determine if position can be liquidated
- `fetch-rewards-balance`: View Lumina Rewards token balance
- `fetch-treasury-reserves`: Check protocol liquidity

## Security Features

- **Overflow Protection**: All arithmetic operations include overflow checks
- **Pledge Ratio Enforcement**: Positions cannot exceed borrowing capacity
- **Automated Risk Management**: Liquidations trigger automatically at threshold
- **Time-Based Interest**: Accurate yield calculation based on block timestamps

## Use Cases

1. **Liquidity Without Selling**: Access capital while maintaining long-term holdings
2. **Leveraged Exposure**: Increase cryptocurrency position size
3. **Arbitrage Opportunities**: Quick capital deployment for market inefficiencies
4. **Liquidation Services**: Earn rewards by maintaining protocol health

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 (Fungible Token)
- **Block Time**: ~10 minutes (52,560 blocks/year)

## Risk Considerations

 **Important Disclaimers**
- Cryptocurrency markets are volatile; maintain healthy collateral ratios
- Liquidation can occur rapidly during market downturns
- Interest accrues continuously; monitor debt levels regularly
- Smart contract risks inherent to blockchain technology

## Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for collateral and gas fees
- Understanding of over-collateralized lending mechanics

### Deployment
```bash
# Deploy contract to Stacks blockchain
clarinet contract deploy lumina-protocol
```

## Roadmap

- [ ] Multi-collateral support (sBTC, other SIP-010 tokens)
- [ ] Governance module for parameter adjustment
- [ ] Flash loan functionality
- [ ] Cross-chain bridge integration
- [ ] Advanced risk assessment algorithms