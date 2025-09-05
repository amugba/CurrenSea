# CurrenSea - Ocean-Themed Decentralized Exchange

A marine-inspired decentralized exchange (DEX) built on Stacks blockchain, designed for deep liquidity trading with an immersive ocean metaphor.

## 🌊 Overview

CurrenSea transforms traditional DEX concepts into an engaging ocean ecosystem where:
- **Liquidity Pools** become **Coral Reefs**
- **Liquidity Providers** become **Divers**
- **Tokens** become **Currents**
- **Trading** becomes **Riding Waves**
- **Fees** become **Treasures**

## 🏗️ Architecture

### Core Components

#### Coral Reefs (Liquidity Pools)
Each reef represents a trading pair with two currents (tokens):
- **Depth A/B**: Liquidity amounts for each current
- **Coral Growth**: LP token supply
- **Treasure A/B**: Accumulated fees
- **Spawned At**: Creation block height

#### Diver Stakes (LP Positions)
Track each diver's (liquidity provider's) coral pieces (LP tokens) in specific reefs.

#### Ocean Management
- **Ocean Keeper**: Contract administrator
- **Ocean Frozen**: Emergency pause mechanism
- **Tide Fee**: Trading fee (default 0.25%)
- **Blessed Currents**: Whitelisted tokens

## 🚀 Getting Started

### Prerequisites
- Stacks blockchain access
- Clarity smart contract deployment environment
- Understanding of automated market maker (AMM) principles

### Deployment
1. Deploy the contract to Stacks blockchain
2. The deployer becomes the "Ocean Keeper" with administrative privileges
3. Configure initial parameters (tide fees, blessed currents)

## 🔧 Core Functions

### Ocean Management (Admin Only)

#### `freeze-ocean`
```clarity
(freeze-ocean (frozen bool))
```
Emergency pause/unpause mechanism for all trading activities.

#### `adjust-tide-fee`
```clarity
(adjust-tide-fee (new-tide-fee uint))
```
Modify trading fees (maximum 8%, input in basis points).

#### `bless-current` / `curse-current`
```clarity
(bless-current (current principal))
(curse-current (current principal))
```
Whitelist/blacklist token contracts.

### Reef Management

#### `spawn-reef`
```clarity
(spawn-reef (current-a principal) (current-b principal) (depth-a uint) (depth-b uint))
```
Create a new liquidity pool with initial liquidity. Returns initial coral pieces (LP tokens).

**Parameters:**
- `current-a/b`: Token contract addresses
- `depth-a/b`: Initial liquidity amounts

#### `dive-deeper`
```clarity
(dive-deeper (current-a principal) (current-b principal) (depth-a uint) (depth-b uint) (min-coral uint))
```
Add liquidity to existing reef. Calculates LP tokens based on current pool ratios.

#### `surface-from-depths`
```clarity
(surface-from-depths (current-a principal) (current-b principal) (coral-to-break uint) (min-depth-a uint) (min-depth-b uint))
```
Remove liquidity from reef. Burns LP tokens and returns underlying assets.

### Wave Trading (Swapping)

#### `ride-wave-exact`
```clarity
(ride-wave-exact (current-in principal) (current-out principal) (tide-in uint) (min-tide-out uint))
```
Execute swap with exact input amount. Includes slippage protection via `min-tide-out`.

#### `create-wave-exact`
```clarity
(create-wave-exact (current-in principal) (current-out principal) (tide-out uint) (max-tide-in uint))
```
Execute swap with exact output amount. Includes slippage protection via `max-tide-in`.

### Read-Only Functions

#### `explore-reef`
```clarity
(explore-reef (current-a principal) (current-b principal))
```
Get detailed reef information including depths, coral growth, and treasures.

#### `check-diver-coral`
```clarity
(check-diver-coral (diver principal) (current-a principal) (current-b principal))
```
Check a diver's LP token balance for a specific reef.

#### `forecast-wave`
```clarity
(forecast-wave (current-in principal) (current-out principal) (tide-in uint))
```
Calculate expected output for a given input amount (price quote).

#### `ocean-status`
```clarity
(ocean-status)
```
Get global protocol status including keeper, freeze status, fees, and active reef count.

## 💡 Key Features

### Automated Market Maker (AMM)
Uses constant product formula for price discovery:
```
x * y = k (where k remains constant)
```

### Fee Structure
- Default: 0.25% trading fee
- Fees accumulated as "treasures" in respective reefs
- Adjustable by Ocean Keeper (max 8%)

### Slippage Protection
All trading functions include slippage protection parameters to prevent front-running and sandwich attacks.

### Emergency Controls
- Ocean Keeper can freeze all trading activities
- Individual currents can be blessed/cursed for access control

### Symmetric Pool Ordering
Token pairs are automatically ordered lexicographically to ensure consistent reef addressing regardless of input order.

## 🔒 Security Features

### Access Control
- Ocean Keeper privileges for administrative functions
- Emergency freeze mechanism
- Current blessing/cursing system

### Validation Checks
- Prevents zero-amount operations
- Validates sufficient liquidity for trades
- Protects against pool drainage
- Slippage protection on all swaps

### Error Handling
Comprehensive error system with ocean-themed error messages:
- `err-keeper-only`: Unauthorized admin access
- `err-reef-not-found`: Non-existent pool
- `err-dried-lagoon`: Insufficient liquidity
- `err-tsunami-protection`: Slippage exceeded

## 📊 Mathematics

### Swap Calculation
For exact input swaps:
```
fee_adjusted_input = input * (1 - fee_rate)
output = (fee_adjusted_input * reserve_out) / (reserve_in + fee_adjusted_input)
```

### LP Token Calculation
For adding liquidity:
```
lp_tokens = min(
  (amount_a * total_supply) / reserve_a,
  (amount_b * total_supply) / reserve_b
)
```

## 🌟 Example Usage

### Creating a New Reef
```clarity
;; Create STX/USDC reef with 1000 STX and 30000 USDC
(spawn-reef 'STX-token 'USDC-token u1000000000 u30000000000)
```

### Adding Liquidity
```clarity
;; Add 500 STX and 15000 USDC to existing reef
(dive-deeper 'STX-token 'USDC-token u500000000 u15000000000 u1)
```

### Trading
```clarity
;; Swap 100 STX for USDC with 1% max slippage
(ride-wave-exact 'STX-token 'USDC-token u100000000 u2970000000)
```

## 🎯 Use Cases

- **Decentralized Trading**: Peer-to-pool token swaps
- **Liquidity Provision**: Earn fees by providing liquidity
- **Price Discovery**: Market-driven token pricing
- **Arbitrage**: Cross-pool arbitrage opportunities

## 🔮 Future Enhancements

- Multi-hop routing for indirect token pairs
- Concentrated liquidity ranges
- Governance token integration
- Advanced fee structures
- Flash loan capabilities