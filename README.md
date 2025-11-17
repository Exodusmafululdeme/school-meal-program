
A decentralized smart contract system enabling transparent donations for school meal programs with verifiable proof-of-delivery tracking.

## Overview

This platform connects generous donors with schools needing meal support, providing complete transparency through blockchain verification. Every donation directly funds student meals, and donors receive cryptographic proof showing exactly how many children received meals from their contribution.

## Core Features

### Donation Management
- Direct STX contributions to fund school meals
- Real-time tracking of donation amounts and remaining balances
- Transparent allocation of funds to specific schools
- Permanent record of all contributions

### School Registration
- Schools register with verification requirements
- Administrators authorized to manage meal delivery records
- Capacity limits and active status tracking
- Geographic location and contact information storage

### Meal Delivery Verification
- Daily meal count recording by school administrators
- Cryptographic proof generation for each delivery batch
- Immutable delivery history with timestamps
- Automatic calculation of meals funded per donor

### Transparency Dashboard
- Donors view exact meal counts their contributions funded
- Schools track total meals delivered and funding received
- Public verification of all delivery records
- Cost-per-meal tracking and reporting

## Technical Architecture

### Data Structures

**Schools**: Registered institutions with admin addresses, capacity limits, delivery status, and geographic data

**Donations**: Individual contributions with donor address, school allocation, amounts, and funding status

**Deliveries**: Verified meal distribution records with batch counts, timestamps, and cryptographic proofs

**Meal Allocations**: Mapping connecting donations to actual meals delivered with proof references

### Security Model

- Multi-signature school registration requiring contract owner approval
- Role-based access control for delivery reporting
- Reentrancy protection on all financial transactions
- Validation checks preventing duplicate or fraudulent records

### Cost Structure

Configurable per-meal costs in microSTX, automatically calculated for transparent budget tracking.

## Usage Workflow

1. **School Onboarding**: Schools apply with verification details and admin wallet address
2. **Donation Phase**: Donors contribute STX specifying target school or general fund
3. **Meal Preparation**: Schools use funds to purchase and prepare daily meals
4. **Delivery Recording**: Authorized admins log meal counts with delivery proof
5. **Donor Notification**: System generates allocation records showing meals funded
6. **Ongoing Verification**: Public blockchain records enable independent audit

## Smart Contract Functions

### Administrative
- `register-school`: Add new schools to the program
- `update-school-status`: Activate/deactivate school participation
- `set-meal-cost`: Adjust per-meal pricing

### Donation Operations
- `donate-to-school`: Contribute funds to specific school
- `donate-general`: Contribute to shared fund pool
- `get-donor-impact`: View total meals funded by donor

### Delivery Management
- `record-delivery`: Log verified meal distribution batch
- `get-school-deliveries`: Query delivery history for school
- `verify-delivery-proof`: Validate delivery record authenticity

### Reporting
- `get-school-stats`: Comprehensive school metrics
- `get-donation-details`: Individual donation information
- `calculate-meals-from-amount`: Project meal count from donation value

## Benefits

**For Donors**: Complete transparency, verifiable impact, permanent contribution records

**For Schools**: Reduced administrative overhead, predictable funding, enhanced credibility

**For Communities**: Public accountability, fraud prevention, efficient resource allocation

## Development

Built with Clarinet and Clarity smart contract language for Stacks blockchain deployment.

### Requirements
- Clarinet CLI
- Stacks wallet for transactions
- Node.js for testing framework

### Testing
```bash
clarinet check
clarinet test
```

## License

Open source - community contributions welcome
