# MicroShift

A decentralized micromobility protocol built on the Stacks blockchain for tokenizing last-mile transportation trends, e-scooter adoption, and shared mobility infrastructure growth.

## Overview

MicroShift enables the creation and management of a decentralized shared mobility network. The protocol allows operators to register vehicles (e-scooters, e-bikes, e-skates), define mobility zones, and facilitate peer-to-peer vehicle rentals with automatic payments and rewards through the SHIFT token.

## Features

### Core Functionality

- **SHIFT Token**: Native fungible token for all protocol transactions (6 decimals)
- **Vehicle Registry**: Register and manage e-scooters, e-bikes, and e-skateboards
- **Mobility Zones**: Geographic operational areas with customizable rate multipliers
- **Ride Management**: Start and end rides with automatic cost calculation and payments
- **Reward System**: Earn SHIFT tokens for completing rides and infrastructure contributions
- **User Profiles**: Track ride history, spending, rewards, and reputation scores
- **Operator Management**: Whitelist operators for vehicle and zone management

### Vehicle Types Supported

| Type | ID | Description |
|------|-----|-------------|
| Scooter | 1 | Electric scooters |
| E-Bike | 2 | Electric bicycles |
| E-Skate | 3 | Electric skateboards |

### Pricing Structure

- **Unlock Fee**: 50 SHIFT tokens
- **Base Rate**: 10 SHIFT tokens per minute
- **Zone Multiplier**: Variable rate based on zone configuration
- **Ride Rewards**: 5 SHIFT tokens per completed ride
- **Infrastructure Reward**: 100 SHIFT tokens for vehicle recharging

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity (Version 3) |
| Token Standard | SIP-010 Fungible Token |
| Token Name | MicroShift Token |
| Token Symbol | SHIFT |
| Token Decimals | 6 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-OWNER-ONLY | Action restricted to contract owner |
| u101 | ERR-NOT-AUTHORIZED | Caller not authorized for this action |
| u102 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u103 | ERR-VEHICLE-NOT-FOUND | Vehicle ID does not exist |
| u104 | ERR-VEHICLE-IN-USE | Vehicle is currently in use |
| u105 | ERR-VEHICLE-NOT-IN-USE | Vehicle is not in active ride |
| u106 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u107 | ERR-ZONE-NOT-FOUND | Zone ID does not exist |
| u108 | ERR-VEHICLE-EXISTS | Vehicle already registered |
| u109 | ERR-INVALID-VEHICLE-TYPE | Invalid vehicle type specified |
| u110 | ERR-INVALID-ZONE | Invalid zone configuration |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Stacks CLI](https://docs.stacks.co/stacks-101/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/MicroShift.git
cd MicroShift
```

2. Navigate to the contract directory:
```bash
cd MicroShift_contract
```

3. Install dependencies and verify setup:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the Protocol

```clarity
;; Contract owner initializes with 1,000,000 SHIFT tokens
(contract-call? .MicroShift initialize u1000000000000)
```

### Create a Mobility Zone

```clarity
;; Create a downtown zone with 150% rate multiplier
(contract-call? .MicroShift create-zone "Downtown" u150)
```

### Register a Vehicle

```clarity
;; Register an e-scooter (type 1) in zone 1
(contract-call? .MicroShift register-vehicle u1 u1)
```

### Start a Ride

```clarity
;; Start a ride on vehicle ID 1
(contract-call? .MicroShift start-ride u1)
```

### End a Ride

```clarity
;; End the current ride and receive rewards
(contract-call? .MicroShift end-ride)
```

### Check Estimated Cost

```clarity
;; Estimate cost for 10-minute ride in zone 1
(contract-call? .MicroShift estimate-ride-cost u10 u1)
```

### Transfer Tokens

```clarity
;; Transfer 1000 SHIFT tokens to another user
(contract-call? .MicroShift transfer u1000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### Protocol Management

| Function | Parameters | Description | Access |
|----------|------------|-------------|--------|
| `initialize` | `initial-supply: uint` | Initialize protocol with token supply | Owner |
| `set-protocol-paused` | `paused: bool` | Pause or unpause the protocol | Owner |
| `add-operator` | `operator: principal` | Add address to operator whitelist | Owner |
| `remove-operator` | `operator: principal` | Remove address from operator whitelist | Owner |

#### Zone Management

| Function | Parameters | Description | Access |
|----------|------------|-------------|--------|
| `create-zone` | `name: string-ascii, rate-multiplier: uint` | Create new mobility zone | Owner/Operator |
| `deactivate-zone` | `zone-id: uint` | Deactivate a mobility zone | Owner |

#### Vehicle Management

| Function | Parameters | Description | Access |
|----------|------------|-------------|--------|
| `register-vehicle` | `vehicle-type: uint, zone-id: uint` | Register new vehicle in a zone | Owner/Operator |
| `recharge-vehicle` | `vehicle-id: uint` | Recharge vehicle battery (earns rewards) | Owner/Operator/Vehicle Owner |

#### Ride Operations

| Function | Parameters | Description | Access |
|----------|------------|-------------|--------|
| `start-ride` | `vehicle-id: uint` | Start a ride on specified vehicle | Any User |
| `end-ride` | None | End current active ride | Rider |

#### Token Operations

| Function | Parameters | Description | Access |
|----------|------------|-------------|--------|
| `transfer` | `amount: uint, recipient: principal` | Transfer SHIFT tokens | Any User |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-balance` | `account: principal` | Token balance |
| `get-name` | None | "MicroShift Token" |
| `get-symbol` | None | "SHIFT" |
| `get-decimals` | None | u6 |
| `get-total-supply` | None | Total token supply |
| `get-vehicle` | `vehicle-id: uint` | Vehicle details |
| `get-zone` | `zone-id: uint` | Zone details |
| `get-user-profile` | `user: principal` | User profile data |
| `get-active-ride` | `rider: principal` | Active ride details |
| `get-protocol-stats` | None | Protocol statistics |
| `is-operator` | `address: principal` | Operator status |
| `get-contributions` | `contributor: principal` | Infrastructure contributions |
| `estimate-ride-cost` | `duration: uint, zone-id: uint` | Estimated ride cost |

## Data Structures

### Vehicle

```clarity
{
  vehicle-type: uint,
  owner: principal,
  is-available: bool,
  current-rider: (optional principal),
  ride-start-block: uint,
  total-rides: uint,
  total-earnings: uint,
  zone-id: uint,
  battery-level: uint
}
```

### Mobility Zone

```clarity
{
  name: (string-ascii 50),
  is-active: bool,
  vehicle-count: uint,
  total-rides: uint,
  rate-multiplier: uint
}
```

### User Profile

```clarity
{
  total-rides: uint,
  total-spent: uint,
  rewards-earned: uint,
  is-operator: bool,
  reputation-score: uint
}
```

## Deployment Guide

### Local Development

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy and test contracts interactively.

### Testnet Deployment

1. Configure your Stacks testnet wallet in Clarinet.toml

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet deployment settings

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Security Notes

### Access Control

- Contract owner has exclusive rights to initialize, pause protocol, and manage operators
- Operators can create zones and register vehicles but cannot access owner-only functions
- Vehicle owners can recharge their own vehicles
- Users must have sufficient SHIFT balance to start rides

### Important Considerations

1. **Protocol Pause**: The contract owner can pause the protocol in emergencies, preventing new rides from starting

2. **Battery Requirements**: Vehicles require more than 10% battery to be rentable

3. **Active Ride Limits**: Users can only have one active ride at a time

4. **Token Transfers**: Ride costs are transferred directly to vehicle owners; unlock fees go to the contract owner

5. **Rate Multipliers**: Zone rate multipliers affect ride costs (100 = 1x, 150 = 1.5x)

### Audit Recommendations

- Conduct a professional security audit before mainnet deployment
- Test all edge cases for ride cost calculations
- Verify token minting and transfer logic
- Review operator permission boundaries
- Test protocol behavior under paused state

## Project Structure

```
MicroShift/
├── README.md
└── MicroShift_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── MicroShift.clar
    └── tests/
```

## License

This project is provided as-is. Please review the license terms before use.

## Contributing

Contributions are welcome. Please ensure all changes pass existing tests and include new tests for added functionality.

## Support

For questions or issues, please open an issue in the repository.
