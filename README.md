
## Overview

The Employment Contract Ledger provides a transparent, tamper-proof system for recording employment relationships on-chain. All contract terms, amendments, and status changes are permanently recorded, creating an auditable history of employment agreements.

## Core Features

### Contract Creation
- Employers can draft employment contracts with detailed terms
- Define position, compensation, start date, and duration
- Set probation periods and notice requirements
- Specify bonus structures and benefits

### Worker Signatures
- Workers review and digitally sign contracts
- Signature timestamp recorded on-chain
- Contract becomes active upon mutual agreement
- Immutable record of acceptance

### Contract Management
- View active and historical contracts
- Track contract status (draft, active, completed, terminated)
- Amendment proposals with dual-party approval
- Termination handling with reason codes

### Verification System
- Any party can verify contract authenticity
- Check employment history for specific workers
- Validate current employment status
- Access complete contract lifecycle data

## Technical Architecture

The system uses a single smart contract that manages:
- Contract storage with unique identifiers
- Employer and worker principal mappings
- Status tracking and state transitions
- Signature verification mechanisms
- Historical record preservation

## Security Features

- Only authorized parties can modify contracts
- Cryptographic signature validation
- Immutable historical records
- Access control for sensitive operations
- Prevention of unauthorized amendments

## Use Cases

1. **Standard Employment**: Full-time positions with defined terms
2. **Contract Work**: Fixed-duration engagements with clear deliverables
3. **Probationary Periods**: Trial employment with conversion clauses
4. **Part-Time Arrangements**: Flexible schedules with hour tracking
5. **Executive Contracts**: Complex compensation with performance metrics

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the project
git clone <repository-url>
cd employment-contract-ledger

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet deploy
```

## Contract Functions

### Public Functions
- `create-contract`: Draft new employment agreement
- `sign-contract`: Worker accepts contract terms
- `amend-contract`: Propose changes to existing contract
- `approve-amendment`: Accept proposed amendments
- `terminate-contract`: End employment relationship
- `complete-contract`: Mark contract as fulfilled

### Read-Only Functions
- `get-contract`: Retrieve contract details
- `verify-employment`: Check current employment status
- `get-worker-contracts`: List all contracts for worker
- `get-employer-contracts`: List all contracts for employer
- `check-signature-status`: Verify signature validity

## Data Structure

Contracts store:
- Unique contract ID
- Employer and worker principals
- Position title and description
- Compensation details (amount, frequency)
- Start and end dates
- Contract status
- Signature timestamps
- Amendment history
- Termination details (if applicable)

## Testing

Run the test suite:

```bash
npm test
```

Tests cover:
- Contract creation flows
- Signature validation
- Amendment processes
- Termination scenarios
- Access control enforcement
- Error handling

## Future Enhancements

- Multi-party contracts (contractors with multiple employers)
- Escrow integration for payment automation
- Dispute resolution mechanisms
- Performance milestone tracking
- NFT certificates for completed contracts
- Integration with payroll systems

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on the repository.
