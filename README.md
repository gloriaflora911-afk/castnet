
## Overview

CastNet is a blockchain-based casting registry system that maintains verified audition records for the entertainment industry. This decentralized platform ensures transparency, immutability, and trust in the casting process by recording auditions, talent profiles, production details, and casting decisions permanently on-chain.

## Core Functionality

### Talent Management
- Register performers with comprehensive profile information
- Track experience levels, specializations, and availability
- Maintain verifiable history of all auditions and bookings
- Support reputation scoring based on confirmed castings

### Production Registry
- Register film, television, and theater productions
- Define role requirements and casting specifications
- Track production status and timelines
- Maintain casting director credentials

### Audition System
- Record audition submissions with timestamps
- Track audition status (scheduled, completed, callbacks, rejected, accepted)
- Link auditions to specific roles and productions
- Create permanent, tamper-proof audition history

### Casting Records
- Document final casting decisions
- Record contract terms and booking dates
- Maintain verified employment history
- Generate portable casting portfolios

## Technical Architecture

Built entirely in Clarity smart contract language with:
- Structured data maps for efficient storage
- Principal-based authentication
- Event logging for activity tracking
- Read-only functions for data queries
- Administrative controls for system management

## Use Cases

1. **Talent Agencies**: Maintain verified portfolios for represented talent
2. **Casting Directors**: Track auditions and manage casting workflows
3. **Production Companies**: Document hiring decisions with proof of process
4. **Performers**: Build verifiable career history and reputation
5. **Industry Verification**: Third-party validation of experience claims

## Smart Contract Features

- Immutable audition records
- Decentralized talent database
- Production and role tracking
- Status management workflows
- Query functions for talent discovery
- Administrative oversight capabilities

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks blockchain wallet for deployment

### Installation

```bash
# Navigate to project directory
cd castnet

# Verify contract syntax
clarinet check

# Run tests
npm test
```

## Contract Structure

The system uses a single comprehensive contract (`casting-registry.clar`) that handles:
- Talent registration and profiles
- Production and role definitions
- Audition submission and tracking
- Casting decisions and confirmations
- Query interfaces for all entities

## Data Privacy

While blockchain data is public, CastNet stores only essential professional information. Sensitive personal details should be maintained off-chain with references stored in the contract.

## Future Enhancements

- Integration with digital portfolio systems
- Multi-signature approvals for high-value castings
- Reputation token rewards for completed projects
- Industry association verification badges
- Dispute resolution mechanisms

## License

This project is provided as-is for educational and commercial use.

## Contact

For questions about implementation or deployment, refer to Clarity documentation at docs.stacks.co.
