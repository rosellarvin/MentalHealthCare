# Mental Health Care Token (MHC) Smart Contract

A Clarity smart contract for synthetic assets representing the mental health and wellness industry, deployed on the Stacks blockchain.

## Overview

The MentalHealthCare contract manages synthetic tokens that track the performance of the mental health industry. It provides functionality for token management, price feeds, performance metrics tracking, and staking rewards for participants.

## Features

### 🪙 Token Management
- **Fungible Token**: SIP-010 compliant Mental Health Care Token (MHC)
- **Supply Control**: Maximum supply of 1,000,000 tokens (with 6 decimal places)
- **Transfer**: Standard token transfer functionality with memo support
- **Balance Tracking**: Real-time balance queries

### 📊 Performance Tracking
- **Price Feeds**: Real-time price updates from authorized oracles
- **Performance Index**: Tracks industry performance metrics
- **Historical Data**: Stores price and volume history
- **Industry Metrics**: Wellness index, therapy adoption rates, market cap, and volume

### 🎯 Staking System
- **Token Staking**: Users can stake MHC tokens to earn rewards
- **Dynamic Rewards**: Rewards calculated based on performance index and staking duration
- **Flexible Unstaking**: Users can unstake tokens and claim rewards anytime
- **Rewards Pool**: Admin-managed pool for distributing staking rewards

### 🔐 Security & Access Control
- **Owner Controls**: Contract initialization, minting, oracle management
- **Oracle System**: Authorized oracles for price and performance data updates
- **Pause Mechanism**: Emergency contract pause functionality
- **Data Validation**: Input validation and error handling

## Contract Constants

```clarity
PRECISION: 1,000,000 (6 decimal places)
MAX_SUPPLY: 1,000,000,000,000 (1M tokens with 6 decimals)
PRICE_STALENESS_THRESHOLD: 144 blocks (~24 hours)
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR-OWNER-ONLY | Only contract owner can perform this action |
| 101 | ERR-NOT-AUTHORIZED | User not authorized for this action |
| 102 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| 103 | ERR-INVALID-AMOUNT | Invalid amount specified |
| 104 | ERR-ALREADY-EXISTS | Resource already exists |
| 105 | ERR-NOT-FOUND | Resource not found |
| 106 | ERR-STALE-PRICE | Price data is stale |
| 107 | ERR-INVALID-PRICE | Invalid price value |

## Public Functions

### Administrative Functions

#### `initialize()`
Initializes the contract with initial token supply (Owner only).
- Mints 100,000 initial tokens to contract owner
- Sets up initial contract state
- Can only be called once

#### `mint(amount, recipient)`
Mints new tokens to specified recipient (Owner only).
- **Parameters**: 
  - `amount`: Number of tokens to mint
  - `recipient`: Principal to receive tokens
- **Restrictions**: Cannot exceed max supply

#### `add-oracle(oracle)`
Adds an authorized oracle (Owner only).
- **Parameters**: `oracle` - Principal to authorize as oracle

#### `remove-oracle(oracle)`
Removes an authorized oracle (Owner only).
- **Parameters**: `oracle` - Principal to remove from oracles

#### `set-contract-paused(paused)`
Pauses or unpauses the contract (Owner only).
- **Parameters**: `paused` - Boolean pause state

#### `add-rewards(amount)`
Adds tokens to the rewards pool (Owner only).
- **Parameters**: `amount` - Amount to add to rewards pool

### User Functions

#### `transfer(amount, sender, recipient, memo)`
Transfers tokens between users.
- **Parameters**: 
  - `amount`: Amount to transfer
  - `sender`: Source principal
  - `recipient`: Destination principal
  - `memo`: Optional memo (max 34 bytes)

#### `stake-tokens(amount)`
Stakes tokens for rewards.
- **Parameters**: `amount` - Number of tokens to stake
- **Returns**: Success confirmation
- **Note**: Tokens are transferred to contract for staking

#### `unstake-tokens(amount)`
Unstakes tokens and claims pending rewards.
- **Parameters**: `amount` - Number of tokens to unstake
- **Returns**: Success confirmation

#### `claim-staking-rewards()`
Claims accumulated staking rewards.
- **Returns**: Amount of rewards claimed
- **Note**: Rewards are minted as new tokens

### Oracle Functions

#### `update-price-data(new-price, volume, performance-change)`
Updates price and performance data (Oracle only).
- **Parameters**: 
  - `new-price`: New token price
  - `volume`: Trading volume
  - `performance-change`: Change in performance index

#### `update-performance-metrics(date, wellness-index, therapy-adoption, market-cap, volume)`
Updates industry performance metrics (Oracle only).
- **Parameters**: 
  - `date`: Date for metrics
  - `wellness-index`: Industry wellness index
  - `therapy-adoption`: Therapy adoption rate
  - `market-cap`: Market capitalization
  - `volume`: Trading volume

## Read-Only Functions

### Token Information
- `get-balance(user)`: Get token balance for user
- `get-total-supply()`: Get total token supply
- `get-name()`: Get token name
- `get-symbol()`: Get token symbol
- `get-decimals()`: Get token decimals
- `get-token-uri()`: Get token metadata URI

### Price & Performance
- `get-current-price()`: Get current token price (validates freshness)
- `get-performance-index()`: Get current performance index
- `get-performance-metrics(date)`: Get performance metrics for date
- `get-price-history(timestamp)`: Get historical price data

### Staking Information
- `get-staking-position(user)`: Get user's staking position
- `calculate-rewards(user)`: Calculate pending rewards for user

### Contract State
- `get-contract-stats()`: Get comprehensive contract statistics
- `is-authorized-oracle(oracle)`: Check if principal is authorized oracle

## Deployment Instructions

1. **Prerequisites**
   ```bash
   # Install Clarinet
   npm install -g @hirosystems/clarinet-cli
   
   # Verify installation
   clarinet --version
   ```

2. **Setup Project**
   ```bash
   # Create new Clarinet project
   clarinet new mental-health-care
   cd mental-health-care
   
   # Copy contract to contracts/ directory
   cp MentalHealthCare.clar contracts/
   ```

3. **Configuration**
   Update `Clarinet.toml`:
   ```toml
   [contracts.mental-health-care]
   path = "contracts/MentalHealthCare.clar"
   ```

4. **Testing**
   ```bash
   # Check contract syntax
   clarinet check
   
   # Run tests
   clarinet test
   ```

5. **Deployment**
   ```bash
   # Deploy to testnet
   clarinet deploy --testnet
   
   # Deploy to mainnet
   clarinet deploy --mainnet
   ```

## Usage Examples

### Initialize Contract
```clarity
;; Initialize contract (owner only)
(contract-call? .mental-health-care initialize)
```

### Stake Tokens
```clarity
;; Stake 1000 tokens
(contract-call? .mental-health-care stake-tokens u1000000000)
```

### Update Price (Oracle)
```clarity
;; Update price to $1.50 with volume and 5% performance increase
(contract-call? .mental-health-care update-price-data u1500000 u10000000 500)
```

### Check Rewards
```clarity
;; Check pending rewards
(contract-call? .mental-health-care calculate-rewards tx-sender)

;; Claim rewards
(contract-call? .mental-health-care claim-staking-rewards)
```

## Security Considerations

### Access Control
- Contract owner has administrative privileges
- Oracle authorization required for data updates
- Pause mechanism for emergency situations

### Data Validation
- Price staleness checks (24-hour threshold)
- Input validation on all parameters
- Balance checks before transfers

### Economic Security
- Maximum supply cap prevents inflation
- Staking rewards tied to performance metrics
- Rewards pool management by admin

## Testing

The contract includes comprehensive error handling and should be thoroughly tested:

1. **Unit Tests**: Test individual functions
2. **Integration Tests**: Test function interactions
3. **Edge Cases**: Test boundary conditions
4. **Security Tests**: Test access controls

## Contributing

When contributing to this contract:

1. Follow Clarity best practices
2. Add comprehensive tests
3. Update documentation
4. Consider security implications
5. Test on testnet before mainnet deployment

## License

This smart contract is provided as-is. Ensure thorough testing and security review before production use.

## Support

For questions or issues:
- Review the contract code and comments
- Check Clarity documentation
- Test thoroughly on testnet
- Consider professional audit for production use