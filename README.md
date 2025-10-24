# SmartInsurance: Smart Contract Insurance Platform

A blockchain-based insurance platform with automated claims processing, insurance pools, policy management, and transparent claim adjudication.

## Features

- **Insurance Pools**: Create and manage insurance pools by type
- **Policy Management**: Purchase and renew insurance policies
- **Claims Processing**: Submit and process claims
- **Adjuster System**: Authorized adjusters for claim verification
- **Automated Payouts**: Instant claim payments upon approval
- **Pool Management**: Track pool funds and utilization

## Smart Contract Functions

### Pool Management
- `createInsurancePool()` - Create new insurance pool (owner only)
- `addToPool()` - Add funds to pool (owner only)
- `getInsurancePool()` - Get pool details
- `updatePoolFee()` - Update pool fee

### Policy Operations
- `purchasePolicy()` - Buy insurance policy
- `renewPolicy()` - Renew existing policy
- `cancelPolicy()` - Cancel policy
- `getUserPolicies()` - Get user's policies
- `getPolicy()` - Get policy details

### Claims Management
- `submitClaim()` - Submit insurance claim
- `processClaim()` - Process claim (adjuster only)
- `getUserClaims()` - Get user's claims
- `getClaim()` - Get claim details

### Adjuster Functions
- `addAdjuster()` - Add claim adjuster (owner only)
- `isAdjuster()` - Check if address is adjuster

### Admin Functions
- `withdrawPoolFunds()` - Withdraw pool funds (owner only)

## Installation

```bash
npm install
```

## Usage

### Compile Contracts
```bash
npm run compile
```

### Run Tests
```bash
npm run test
```

### Deploy to Core Testnet
```bash
npm run deploy
```

## Network
- **Network**: Core Testnet
- **RPC URL**: https://rpc.test2.btcs.network
- **Chain ID**: 1114

## Use Cases

- **Auto Insurance**: Vehicle insurance coverage
- **Health Insurance**: Medical expense coverage
- **Property Insurance**: Home and property protection
- **Parametric Insurance**: Automated trigger-based payouts
- **Peer-to-Peer Insurance**: Community-based risk sharing

## Security Features

- **Adjuster Authorization**: Only authorized adjusters can process claims
- **Pool Validation**: Ensure sufficient funds before payouts
- **Reentrancy Protection**: Protected against reentrancy attacks
- **Policy Verification**: Validate policy status and coverage

## License

MIT License
