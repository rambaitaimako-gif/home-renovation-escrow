
A blockchain-based escrow system designed to secure payments between homeowners and contractors during renovation projects. Funds are held in smart contracts and released incrementally as project milestones are verified and approved.

## Overview

This system enables homeowners to create renovation projects with defined milestones, deposit funds into escrow, and release payments to contractors only when specific work stages are completed and verified. The platform protects both parties by ensuring contractors get paid for verified work while homeowners maintain control over fund releases.

## Core Features

### Project Management
- Homeowners create renovation projects with detailed specifications
- Define multiple milestones with individual payment amounts
- Set project timelines and total budgets
- Assign contractors to specific projects

### Milestone Tracking
- Break down renovations into verifiable stages
- Attach funding amounts to each milestone
- Track completion status for all project phases
- Maintain chronological milestone progression

### Escrow Operations
- Secure fund deposits from homeowners
- Automated milestone-based payment releases
- Dispute resolution mechanisms
- Refund processing for cancelled or incomplete projects

### Verification System
- Milestone completion verification by homeowners
- Multi-party approval workflows
- Time-locked release mechanisms
- Immutable completion records

## Contract Functions

### For Homeowners
- `create-project`: Initialize new renovation project
- `add-milestone`: Define project phases with payment amounts
- `deposit-funds`: Transfer funds to escrow
- `verify-milestone`: Approve completed work
- `initiate-dispute`: Flag issues with contractor work
- `cancel-project`: Terminate project and process refunds

### For Contractors
- `accept-project`: Agree to project terms
- `mark-milestone-complete`: Submit work for verification
- `withdraw-payment`: Claim funds for verified milestones
- `respond-to-dispute`: Address homeowner concerns

### Administrative
- `get-project-details`: Retrieve complete project information
- `get-milestone-status`: Check specific milestone state
- `get-escrow-balance`: View held funds
- `get-payment-history`: Audit all transactions

## Project States

1. **Created**: Project initialized, awaiting contractor acceptance
2. **Active**: Contractor assigned, work in progress
3. **Disputed**: Issue flagged, requires resolution
4. **Completed**: All milestones verified, final payment released
5. **Cancelled**: Project terminated, refunds processed

## Milestone States

1. **Pending**: Defined but work not started
2. **In Progress**: Contractor actively working
3. **Submitted**: Contractor claims completion
4. **Verified**: Homeowner approves work
5. **Paid**: Funds released to contractor
6. **Disputed**: Work quality or completion contested

## Security Features

- Principal-based access control for all operations
- Escrow balance validation before payment releases
- Sequential milestone completion enforcement
- Immutable audit trail for all transactions
- Protection against unauthorized fund withdrawals

## Usage Example

1. Homeowner creates project for kitchen renovation
2. Defines milestones: demolition, plumbing, electrical, flooring, finishing
3. Deposits total project cost into escrow
4. Contractor accepts project terms
5. Contractor completes demolition, marks milestone done
6. Homeowner verifies work and approves
7. Funds for demolition milestone automatically released
8. Process repeats for each subsequent milestone

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- No external dependencies or trait requirements
- Uses native STX token for payments
- All data stored on-chain for transparency

## Testing

Run contract validation:
```bash
clarinet check
```

Execute test suite:
```bash
npm test
```

## Development

This project uses Clarinet CLI for development and testing. All contract logic is contained in a single `.clar` file for simplicity and maintainability.

## License

MIT License - See LICENSE file for details
