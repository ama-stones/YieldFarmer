# YieldFarmer

YieldFarmer is an address reputation system smart contract for yield farming strategy performance and sustainability scoring on the Stacks blockchain. This protocol enables users to register yield farming strategies, track their performance, and build reputation scores based on actual results and sustainability metrics.

## Features

- **Strategy Registration**: Create and register yield farming strategies with target APY and sustainability metrics
- **Performance Tracking**: Monitor actual vs. target APY performance with historical snapshots
- **Reputation System**: Build user reputation scores based on strategy performance and sustainability
- **Sustainability Scoring**: Track and weight environmental/economic sustainability of farming strategies
- **User Participation**: Allow users to join strategies and contribute to reputation building
- **Transparent Scoring**: Weighted scoring system (60% performance, 40% sustainability)

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Key Components

- **User Reputation**: Tracks total score, strategy count, and performance metrics
- **Farming Strategies**: Complete strategy lifecycle management
- **Performance History**: Time-series performance tracking
- **Participation Tracking**: User engagement and contribution metrics

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js (v16 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd YieldFarmer
```

2. Navigate to the contract directory:
```bash
cd YieldFarmer_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Register a Yield Farming Strategy

```clarity
(contract-call? .YieldFarmer register-strategy
  "DeFi Liquidity Pool"
  "High-yield liquidity farming with sustainable tokenomics"
  u1500  ;; 15% target APY (in basis points)
  u144000  ;; Duration in blocks (~1 year)
  u85  ;; 85% sustainability rating
  u1000000000000  ;; 1M STX TVL in microSTX
)
```

### Update Strategy Performance

```clarity
(contract-call? .YieldFarmer update-strategy-performance
  u1  ;; strategy-id
  u1200  ;; 12% actual APY achieved
  u1500000000000  ;; Current TVL
  u80  ;; Updated sustainability score
)
```

### Join a Strategy

```clarity
(contract-call? .YieldFarmer join-strategy
  u1  ;; strategy-id
  u100000000000  ;; Participation amount in microSTX
)
```

### Query User Reputation

```clarity
(contract-call? .YieldFarmer get-user-reputation 'SP1ABC...)
```

## Contract Functions Documentation

### Public Functions

#### `register-strategy`
Register a new yield farming strategy.

**Parameters:**
- `name` (string-ascii 64): Strategy name
- `description` (string-ascii 256): Strategy description
- `apy-target` (uint): Target APY in basis points
- `duration` (uint): Strategy duration in blocks
- `sustainability-rating` (uint): Sustainability score (0-100)
- `total-value-locked` (uint): Initial TVL in microSTX

**Returns:** Strategy ID on success

#### `update-strategy-performance`
Update the performance metrics of an active strategy.

**Parameters:**
- `strategy-id` (uint): ID of the strategy to update
- `actual-apy` (uint): Current APY in basis points
- `current-tvl` (uint): Current TVL in microSTX
- `sustainability-score` (uint): Updated sustainability score

#### `join-strategy`
Allow users to participate in a strategy.

**Parameters:**
- `strategy-id` (uint): Strategy to join
- `participation-amount` (uint): Amount in microSTX

#### `end-strategy`
Finalize a strategy and calculate final reputation scores.

**Parameters:**
- `strategy-id` (uint): Strategy to end

### Read-Only Functions

#### `get-user-reputation`
Retrieve complete reputation data for a user.

#### `get-strategy`
Get detailed information about a specific strategy.

#### `get-strategy-performance`
Retrieve performance history snapshots.

#### `calculate-user-reputation-score`
Calculate the weighted reputation score for a user.

#### `get-total-strategies`
Get the total number of registered strategies.

### Scoring Algorithm

The reputation system uses a weighted scoring approach:

- **Performance Weight**: 60%
- **Sustainability Weight**: 40%
- **Score Range**: 0-1000 points
- **Performance Calculation**: Based on actual vs. target APY achievement
- **Sustainability Integration**: Direct incorporation of sustainability ratings

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Test contract functions in the REPL

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Notes

### Access Controls
- Contract owner restrictions on administrative functions
- Strategy creators can only end their own strategies
- Participation limits prevent duplicate entries

### Data Validation
- APY and sustainability scores are bounded (0-100 for sustainability)
- Duration validation prevents invalid strategy periods
- Principal validation for user operations

### Best Practices
- Always test on devnet/testnet before mainnet deployment
- Monitor strategy performance regularly
- Validate input parameters before contract calls
- Implement proper error handling in client applications

### Known Limitations
- Performance tracking requires manual updates
- Sustainability scoring relies on honest reporting
- No built-in oracle integration for price feeds

## Development

### Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

### Contract Analysis

Check contract compliance:
```bash
clarinet check
```

Analyze contract costs:
```bash
clarinet test --costs
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or contact the development team.