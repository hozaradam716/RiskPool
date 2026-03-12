
The Climate Risk Insurance Pool is a decentralized insurance system built on the Stacks blockchain using Clarity smart contracts. This system enables farmers, agricultural businesses, and other stakeholders to pool resources and share losses from climate-related events such as droughts, floods, and extreme weather conditions.

## Features

### Core Functionality
- **Pool Management**: Create and manage insurance pools with configurable parameters
- **Premium Collection**: Automated premium collection from policyholders
- **Claim Processing**: Submit and process claims for climate-related losses
- **Risk Assessment**: Basic risk scoring and premium calculation
- **Payout Distribution**: Automated claim payouts based on verified losses
- **Pool Statistics**: Track pool health, total premiums, and claim ratios

### Key Components
- **Insurance Policies**: Individual insurance contracts with coverage limits and premiums
- **Risk Events**: Categorized climate events (drought, flood, storm, etc.)
- **Claims Management**: Structured claim submission and verification process
- **Financial Tracking**: Comprehensive accounting of pool funds and distributions

## Smart Contract Architecture

### Main Contract: `climate-risk-insurance`
The core contract implements:
- Policy registration and management
- Premium payment processing
- Claim submission and approval workflow
- Pool fund management
- Administrative functions

### Data Structures
- **Policies**: Store policy details, coverage amounts, and premium schedules
- **Claims**: Track submitted claims with status and payout information
- **Pool Stats**: Maintain aggregate statistics for the insurance pool
- **Risk Events**: Define types of covered climate events

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet for testnet interactions

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd RiskPool
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Usage

#### For Policyholders
1. **Register Policy**: Submit application with coverage amount and risk assessment
2. **Pay Premiums**: Make regular premium payments to maintain coverage
3. **Submit Claims**: Report climate-related losses with supporting documentation
4. **Receive Payouts**: Automated payouts upon claim approval

#### For Pool Administrators
1. **Manage Pool**: Set pool parameters and coverage limits
2. **Process Claims**: Review and approve/reject submitted claims
3. **Monitor Health**: Track pool statistics and financial health
4. **Adjust Parameters**: Modify premiums and coverage based on risk assessment

## Contract Functions

### Public Functions
- `register-policy`: Register a new insurance policy
- `pay-premium`: Make premium payment for active policy
- `submit-claim`: Submit a new insurance claim
- `process-claim`: Process pending claims (admin only)
- `withdraw-payout`: Withdraw approved claim payout

### Read-Only Functions
- `get-policy`: Retrieve policy information
- `get-claim`: Retrieve claim details
- `get-pool-stats`: Get current pool statistics
- `calculate-premium`: Calculate premium for given coverage and risk level

## Risk Assessment

The system uses a simple risk scoring mechanism based on:
- **Geographic Location**: Risk zones based on historical climate data
- **Coverage Amount**: Higher coverage requires higher premiums
- **Event Type**: Different multipliers for various climate risks
- **Historical Claims**: Past claim history affects future premiums

## Security Features

- **Access Control**: Role-based permissions for different operations
- **Input Validation**: Comprehensive validation of all user inputs
- **Fund Security**: Protected pool funds with multi-signature requirements
- **Claim Verification**: Multi-step claim verification process

## Development

### Project Structure
```
RiskPool/
├── contracts/
│   └── climate-risk-insurance.clar
├── tests/
│   └── climate-risk-insurance_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing
The project includes comprehensive tests covering:
- Policy registration and management
- Premium payment processing
- Claim submission and processing
- Edge cases and error conditions
- Administrative functions

### Deployment
1. Configure network settings in `settings/` directory
2. Deploy using Clarinet CLI or Stacks web app
3. Initialize pool parameters
4. Set up administrative accounts

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This is experimental software. Use at your own risk. The smart contract has not undergone professional security audits. Always test thoroughly on testnets before mainnet deployment.

## Support

For questions, issues, or contributions, please open an issue on the GitHub repository or contact the development team.