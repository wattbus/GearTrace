# GearTrace

A Stacks blockchain smart contract system that assigns NFTs to auto parts for on-chain tracking, enabling instant authentication and rapid recall management.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

GearTrace provides a decentralized solution for automotive supply chain management by tokenizing auto parts as NFTs on the Stacks blockchain. Each part receives a unique non-fungible token that stores its complete history, from manufacture through all ownership transfers. The system enables instant verification of part authenticity and streamlines recall management processes.

## Features

### NFT-Based Part Tracking
- Each auto part is represented as a unique NFT on the Stacks blockchain
- Parts are linked to detailed metadata including serial number, manufacturer, part type, and manufacture date
- Immutable record of part registration on-chain

### Authentication System
- Instant verification of part authenticity through blockchain queries
- Complete part information retrieval via serial number or part ID
- Current ownership verification for any registered part

### Ownership History
- Full provenance tracking with indexed ownership history
- Automatic recording of all transfers with block height timestamps
- Ability to query any historical ownership entry

### Recall Management
- Authorized recall managers can issue and resolve recalls
- Recall reasons stored on-chain for transparency
- Automatic prevention of recalled part transfers
- Real-time recall status checking

### Role-Based Access Control
- Contract owner with administrative privileges
- Authorized manufacturers for minting new parts
- Authorized recall managers for recall operations
- Granular permission management

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | Non-Fungible Token (NFT) |
| Contract Version | 1.0.0 |

### Data Structures

**Part Details**
- `serial-number`: ASCII string (max 64 characters)
- `manufacturer`: ASCII string (max 64 characters)
- `part-type`: ASCII string (max 32 characters)
- `manufacture-date`: Unsigned integer (block height or timestamp)
- `registered-at`: Block height at registration
- `is-recalled`: Boolean recall status
- `recall-reason`: Optional ASCII string (max 256 characters)

**Ownership History Entry**
- `owner`: Principal address
- `transferred-at`: Block height of transfer

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PART-NOT-FOUND | Part ID does not exist |
| u102 | ERR-PART-ALREADY-EXISTS | Serial number already registered |
| u103 | ERR-INVALID-PART-ID | Invalid part identifier |
| u104 | ERR-PART-RECALLED | Part is under recall |
| u105 | ERR-NOT-PART-OWNER | Caller is not the part owner |
| u106 | ERR-TRANSFER-FAILED | NFT transfer operation failed |
| u107 | ERR-ALREADY-RECALLED | Part is already recalled |
| u108 | ERR-NOT-RECALLED | Part is not under recall |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/GearTrace.git
cd GearTrace
```

2. Install dependencies:
```bash
cd GearTrace_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

### Running Tests

Execute the test suite using Vitest:
```bash
npm test
```

Or run tests with Clarinet:
```bash
clarinet test
```

## Usage

### Minting a New Part

Authorized manufacturers can mint new parts by providing the required details:

```clarity
(contract-call? .GearTrace mint-part
    "SN-12345-ABC"           ;; serial-number
    "AutoCorp Inc"           ;; manufacturer
    "Brake Pad"              ;; part-type
    u1704067200              ;; manufacture-date
    'SP2J6ZY48GV1EZ5V2V5RB... ;; initial-owner
)
```

### Transferring Part Ownership

Current owners can transfer parts to new owners:

```clarity
(contract-call? .GearTrace transfer-part
    u1                       ;; part-id
    'SP3FGQ8Z7JY9BWYZ5WM5... ;; new-owner
)
```

### Authenticating a Part

Query complete authentication information for any part:

```clarity
(contract-call? .GearTrace authenticate-part u1)
```

Returns:
```clarity
(ok {
    exists: true,
    serial-number: "SN-12345-ABC",
    manufacturer: "AutoCorp Inc",
    part-type: "Brake Pad",
    manufacture-date: u1704067200,
    registered-at: u150000,
    is-recalled: false,
    recall-reason: none,
    current-owner: (some 'SP2J6ZY48GV1EZ5V2V5RB...)
})
```

### Looking Up Part by Serial Number

```clarity
(contract-call? .GearTrace get-part-by-serial "SN-12345-ABC")
```

### Issuing a Recall

Authorized recall managers can issue recalls:

```clarity
(contract-call? .GearTrace recall-part
    u1                                    ;; part-id
    "Defective component identified"      ;; reason
)
```

### Resolving a Recall

After repairs or replacements, recalls can be resolved:

```clarity
(contract-call? .GearTrace resolve-recall u1)
```

## Contract Functions

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `initialize` | Owner | Initialize contract owner as authorized manufacturer and recall manager |
| `add-manufacturer` | Owner | Authorize a principal to mint new parts |
| `remove-manufacturer` | Owner | Revoke manufacturer authorization |
| `add-recall-manager` | Owner | Authorize a principal to manage recalls |
| `remove-recall-manager` | Owner | Revoke recall manager authorization |

### Public Functions

| Function | Access | Description |
|----------|--------|-------------|
| `mint-part` | Authorized Manufacturer | Create a new auto part NFT with metadata |
| `transfer-part` | Part Owner | Transfer ownership to a new principal |
| `recall-part` | Authorized Recall Manager | Issue a recall for a specific part |
| `resolve-recall` | Authorized Recall Manager | Remove recall status from a part |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-part-details` | Retrieve complete metadata for a part by ID |
| `get-part-by-serial` | Look up part ID using serial number |
| `get-part-owner` | Get current owner of a part |
| `authenticate-part` | Full authentication with all part data |
| `is-part-recalled` | Check if a part is under recall |
| `get-ownership-history-entry` | Get specific ownership history entry |
| `get-ownership-history-length` | Get number of ownership transfers |
| `is-authorized-manufacturer` | Check if address can mint parts |
| `is-authorized-recall-manager` | Check if address can manage recalls |
| `get-contract-stats` | Get minting and recall statistics |
| `get-contract-owner` | Get contract owner address |

## Deployment

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd GearTrace_contract
clarinet console
```

2. Initialize the contract:
```clarity
(contract-call? .GearTrace initialize)
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

3. After deployment, call initialize from the contract owner address

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure `settings/Mainnet.toml` with production settings
3. Deploy using:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. Call `initialize` to set up the contract owner as manufacturer and recall manager
2. Add authorized manufacturers using `add-manufacturer`
3. Add authorized recall managers using `add-recall-manager`

## Security Notes

### Access Control
- Only the contract owner can add or remove authorized manufacturers and recall managers
- Manufacturer authorization is required to mint new parts
- Recall manager authorization is required to issue or resolve recalls
- Part transfers can only be initiated by the current owner

### Transfer Restrictions
- Recalled parts cannot be transferred until the recall is resolved
- This prevents circulation of potentially defective components

### Data Integrity
- Serial numbers must be unique across all parts
- Part details are immutable after minting (except recall status)
- Ownership history is append-only and cannot be modified

### Recommended Practices
- Regularly audit the list of authorized manufacturers and recall managers
- Implement off-chain monitoring for recall events
- Use multi-signature wallets for administrative accounts
- Test all contract interactions on testnet before mainnet operations
- Keep the contract owner private key secure and consider using a hardware wallet

### Limitations
- Ownership history is stored on-chain, which may increase storage costs for frequently transferred parts
- String lengths are limited (serial: 64, manufacturer: 64, part-type: 32, recall-reason: 256)
- The contract does not implement batch operations for minting or recalls

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions or support, please open an issue on the project repository.
