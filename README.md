# GrapeLock

A Clarity smart contract for issuing collectible NFTs representing fine wine vintages, securing authentication and immutable provenance data on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

GrapeLock addresses the critical need for authentication and provenance tracking in the fine wine industry. By leveraging the Stacks blockchain and Clarity smart contracts, GrapeLock provides:

- Immutable records of wine vintage authenticity
- Complete chain of custody tracking
- Tamper-proof authentication through cryptographic hashes
- Decentralized ownership verification

Each wine vintage is represented as a unique NFT containing comprehensive metadata including winery, vintage year, grape variety, region, bottle count, and an authentication hash for verification.

## Features

### NFT-Based Wine Certificates
- Each wine vintage is minted as a unique non-fungible token
- Comprehensive metadata stored on-chain including winery, vintage year, grape variety, and region
- Cryptographic authentication hash for verifying physical bottle authenticity

### Provenance Tracking
- Complete ownership history recorded with timestamps
- Support for custom custody events (storage changes, inspections, etc.)
- Indexed provenance records for efficient retrieval

### Access Control
- Contract owner administration
- Authorized certifier system for wine authentication
- Only verified certifiers can mint new wine NFTs

### Emergency Controls
- Contract pause functionality for emergency situations
- Owner-only access to critical administrative functions

## Technical Specifications

| Specification | Details |
|--------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | Non-Fungible Token (SIP-009 compatible) |
| Contract Version | 1.0.0 |
| Valid Vintage Range | 1800 - 2100 |

### Data Structures

**Wine Metadata**
- `winery`: String (max 100 characters)
- `vintage-year`: Unsigned integer
- `grape-variety`: String (max 50 characters)
- `region`: String (max 100 characters)
- `bottle-count`: Unsigned integer
- `authentication-hash`: 32-byte buffer
- `minted-at`: Block height
- `certified-by`: Principal address

**Provenance Records**
- `timestamp`: Block height
- `from-principal`: Optional principal
- `to-principal`: Principal
- `event-type`: String (max 20 characters)
- `notes`: String (max 200 characters)

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-NOT-FOUND | Token or record does not exist |
| u102 | ERR-ALREADY-EXISTS | Duplicate entry attempted |
| u103 | ERR-NOT-OWNER | Caller is not the token owner |
| u104 | ERR-INVALID-VINTAGE | Vintage year outside valid range |
| u105 | ERR-TRANSFER-FAILED | NFT transfer operation failed |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/GrapeLock.git
cd GrapeLock
```

2. Install dependencies:
```bash
cd GrapeLock_contract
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

## Usage Examples

### Minting a Wine Vintage NFT

Only authorized certifiers or the contract owner can mint new wine NFTs:

```clarity
(contract-call? .GrapeLock mint-wine-vintage
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
    "Chateau Margaux"                              ;; winery
    u2018                                          ;; vintage year
    "Cabernet Sauvignon"                           ;; grape variety
    "Bordeaux, France"                             ;; region
    u6                                             ;; bottle count
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; auth hash
)
```

### Transferring Wine Ownership

Transfer a wine NFT with provenance notes:

```clarity
(contract-call? .GrapeLock transfer-wine
    u1                                             ;; token ID
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7   ;; sender (current owner)
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE   ;; recipient
    "Private sale - authenticated by certified sommelier"  ;; notes
)
```

### Adding Provenance Events

Record custody events like storage changes or inspections:

```clarity
(contract-call? .GrapeLock add-provenance-event
    u1                                             ;; token ID
    "storage-change"                               ;; event type
    "Moved to climate-controlled cellar at 55F, 70% humidity"
)
```

### Verifying Wine Authenticity

Verify a wine's authenticity by comparing the authentication hash:

```clarity
(contract-call? .GrapeLock verify-wine-authenticity
    u1                                             ;; token ID
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; hash to verify
)
```

### Retrieving Wine Certificate

Get complete wine certificate information:

```clarity
(contract-call? .GrapeLock get-wine-certificate u1)
```

## Contract Functions

### Public Functions

#### add-certifier
```clarity
(define-public (add-certifier (certifier principal)) (response bool uint))
```
Adds an authorized certifier who can mint wine NFTs. Owner only.

#### remove-certifier
```clarity
(define-public (remove-certifier (certifier principal)) (response bool uint))
```
Removes an authorized certifier. Owner only.

#### mint-wine-vintage
```clarity
(define-public (mint-wine-vintage
    (recipient principal)
    (winery (string-ascii 100))
    (vintage-year uint)
    (grape-variety (string-ascii 50))
    (region (string-ascii 100))
    (bottle-count uint)
    (authentication-hash (buff 32)))
    (response uint uint))
```
Mints a new wine vintage NFT with full metadata. Authorized certifiers only.

#### transfer-wine
```clarity
(define-public (transfer-wine
    (token-id uint)
    (sender principal)
    (recipient principal)
    (notes (string-ascii 200)))
    (response bool uint))
```
Transfers wine NFT ownership with automatic provenance recording.

#### add-provenance-event
```clarity
(define-public (add-provenance-event
    (token-id uint)
    (event-type (string-ascii 20))
    (notes (string-ascii 200)))
    (response uint uint))
```
Adds a custody event to the provenance chain. Token owner only.

#### set-contract-paused
```clarity
(define-public (set-contract-paused (paused bool)) (response bool uint))
```
Pauses or unpauses the contract. Owner only, for emergency use.

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-wine-metadata` | `token-id: uint` | `optional tuple` | Returns wine metadata for a token |
| `get-wine-owner` | `token-id: uint` | `optional principal` | Returns the current owner of a wine NFT |
| `get-provenance-count` | `token-id: uint` | `uint` | Returns the number of provenance records |
| `get-provenance-record` | `token-id: uint, record-index: uint` | `optional tuple` | Returns a specific provenance record |
| `get-last-token-id` | none | `uint` | Returns the most recently minted token ID |
| `is-certifier` | `principal-to-check: principal` | `bool` | Checks if an address is an authorized certifier |
| `is-contract-paused` | none | `bool` | Returns the contract pause status |
| `verify-wine-authenticity` | `token-id: uint, provided-hash: buff` | `bool` | Verifies wine authenticity against stored hash |
| `get-wine-certificate` | `token-id: uint` | `optional tuple` | Returns complete certificate with current owner |

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
cd GrapeLock_contract
clarinet console
```

2. Deploy contracts automatically in the console environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet first

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Apply with caution:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add authorized certifiers:
```clarity
(contract-call? .GrapeLock add-certifier 'SP...)
```

2. Verify contract is operational:
```clarity
(contract-call? .GrapeLock is-contract-paused)
```

## Security Notes

### Access Control
- The contract owner is set at deployment time and cannot be changed
- Only the contract owner can add or remove certifiers
- Only authorized certifiers and the contract owner can mint new wine NFTs
- Only token owners can transfer their NFTs or add provenance events

### Authentication Hash
- The 32-byte authentication hash should be generated from wine-specific attributes
- Consider using a combination of: serial number, winery certificate, production lot, and physical markers
- Store the hash generation method securely off-chain

### Emergency Procedures
- The contract can be paused to prevent all minting, transfers, and provenance updates
- Only use pause functionality in genuine emergencies
- Ensure multiple stakeholders can contact the contract owner for emergencies

### Best Practices
- Verify certifier addresses thoroughly before authorization
- Maintain secure backup of contract owner keys
- Regularly audit provenance records for anomalies
- Use hardware wallets for contract owner and certifier accounts
- Test all operations on testnet before mainnet transactions

### Audit Status
- This contract should undergo a professional security audit before mainnet deployment
- Review all access control logic before production use
- Consider implementing additional safeguards such as multi-signature requirements for high-value operations

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions or support, please open an issue in the repository.
