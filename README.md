# CareTrace

A blockchain-based medical device certification and recall management system built on the Stacks blockchain. CareTrace tokenizes medical device certification data as NFTs, enabling rapid, transparent, and auditable recall management via smart contracts.

## Overview

CareTrace provides a decentralized solution for managing medical device certifications and recalls. By leveraging NFT technology and smart contracts, the system ensures immutable record-keeping, transparent tracking, and efficient recall processes for medical devices throughout their lifecycle.

## Features

- **NFT-Based Certifications**: Medical device certifications are minted as SIP-009 compliant NFTs, providing unique, transferable digital certificates
- **Comprehensive Certification Data**: Store detailed information including device ID, manufacturer, certification dates, lot numbers, and metadata URIs
- **Recall Management**: Rapid initiation and tracking of device recalls with severity levels and affected lot tracking
- **Role-Based Access Control**: Separate authorization for certifiers and recall managers
- **Audit Trail**: Complete certification history tracking all events (minting, transfers, recalls, updates)
- **Batch Operations**: Support for recalling multiple devices by lot number
- **Expiry Validation**: Automatic validation of certification validity based on expiry dates
- **Manufacturer Tracking**: Easy querying of all devices certified for a specific manufacturer
- **Contract Pause Mechanism**: Emergency pause functionality for critical situations
- **SIP-009 Compliance**: Full compliance with Stacks NFT standard

## Technical Specifications

### Blockchain
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Token Standard**: SIP-009 Non-Fungible Token
- **Epoch**: Latest

### Contract Architecture

#### Data Structures

**NFT Token**
- Type: `medical-device-cert`
- Identifier: `uint`

**Certification Record**
```clarity
{
    device-id: (string-ascii 64),
    manufacturer: principal,
    device-name: (string-utf8 256),
    certification-date: uint,
    expiry-date: uint,
    certification-body: (string-ascii 128),
    device-category: (string-ascii 64),
    lot-number: (string-ascii 64),
    is-recalled: bool,
    metadata-uri: (string-utf8 256)
}
```

**Recall Record**
```clarity
{
    recall-date: uint,
    recall-reason: (string-utf8 512),
    severity-level: (string-ascii 32),
    recalled-by: principal,
    affected-lots: (list 50 (string-ascii 64))
}
```

#### Error Codes
- `u100`: Not authorized
- `u101`: Certification not found
- `u102`: Certification already exists
- `u103`: Device recalled
- `u104`: Invalid certification
- `u105`: Certification expired
- `u106`: Not manufacturer

#### Storage Limits
- Maximum certifications per manufacturer: 1,000
- Maximum history events per certification: 100
- Maximum affected lots per recall: 50

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js (v16 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CareTrace
```

2. Install dependencies:
```bash
cd CareTrace_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Minting a Certification

Only authorized certifiers or the contract owner can mint certifications.

```clarity
(contract-call? .CareTrace mint-certification
    "DEV-2024-001"                          ;; device-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; manufacturer
    u"Cardiac Monitor Model X"              ;; device-name
    u144000                                 ;; certification-date (block height)
    u244000                                 ;; expiry-date (block height)
    "FDA"                                   ;; certification-body
    "Class-II-Medical"                      ;; device-category
    "LOT-2024-A1"                          ;; lot-number
    u"ipfs://Qm..."                        ;; metadata-uri
)
```

### Initiating a Recall

Recall managers can initiate recalls for certified devices.

```clarity
(contract-call? .CareTrace initiate-recall
    u1                                      ;; cert-id
    u"Battery defect causing potential safety hazard"  ;; recall-reason
    "HIGH"                                  ;; severity-level
    (list "LOT-2024-A1" "LOT-2024-A2")     ;; affected-lots
)
```

### Checking Certification Status

```clarity
;; Get full certification details
(contract-call? .CareTrace get-certification u1)

;; Check if device is recalled
(contract-call? .CareTrace is-device-recalled u1)

;; Check if certification is valid (not recalled and not expired)
(contract-call? .CareTrace is-certification-valid u1)

;; Get recall information
(contract-call? .CareTrace get-recall-info u1)
```

### Transferring Certification NFT

Only the current owner can transfer the certification NFT.

```clarity
(contract-call? .CareTrace transfer
    u1                                      ;; token-id
    tx-sender                              ;; sender
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; recipient
)
```

### Viewing Certification History

```clarity
;; Get complete audit trail for a certification
(contract-call? .CareTrace get-certification-history u1)
```

### Querying Manufacturer Devices

```clarity
;; Get all certification IDs for a manufacturer
(contract-call? .CareTrace get-manufacturer-devices
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`add-authorized-certifier (certifier principal)`**
- Authorizes a principal to mint certifications
- Callable by: Contract owner only
- Returns: `(response bool uint)`

**`remove-authorized-certifier (certifier principal)`**
- Removes authorization from a certifier
- Callable by: Contract owner only
- Returns: `(response bool uint)`

**`add-recall-manager (manager principal)`**
- Authorizes a principal to initiate recalls
- Callable by: Contract owner only
- Returns: `(response bool uint)`

**`remove-recall-manager (manager principal)`**
- Removes recall manager authorization
- Callable by: Contract owner only
- Returns: `(response bool uint)`

**`set-contract-paused (paused bool)`**
- Pauses or unpauses the contract
- Callable by: Contract owner only
- Returns: `(response bool uint)`

#### Certification Management

**`mint-certification (...)`**
- Mints a new medical device certification NFT
- Callable by: Authorized certifiers or contract owner
- Parameters: device-id, manufacturer, device-name, certification-date, expiry-date, certification-body, device-category, lot-number, metadata-uri
- Returns: `(response uint uint)` - New certification ID on success

**`update-metadata-uri (cert-id uint) (new-uri (string-utf8 256))`**
- Updates the metadata URI for a certification
- Callable by: Manufacturer (NFT owner) only
- Returns: `(response bool uint)`

#### Recall Management

**`initiate-recall (cert-id uint) (recall-reason string) (severity-level string) (affected-lots list)`**
- Initiates a recall for a specific certification
- Callable by: Recall managers or contract owner
- Marks certification as recalled and stores recall details
- Returns: `(response bool uint)`

**`batch-recall-by-lot (lot-number string) (recall-reason string) (severity-level string)`**
- Placeholder for batch recall operations
- Callable by: Recall managers or contract owner
- Returns: `(response bool uint)`

#### SIP-009 Standard Functions

**`transfer (token-id uint) (sender principal) (recipient principal)`**
- Transfers certification NFT ownership
- Cannot transfer recalled certifications
- Blocked when contract is paused
- Returns: `(response bool uint)`

**`get-last-token-id ()`**
- Returns the ID of the most recently minted certification
- Returns: `(response uint uint)`

**`get-token-uri (token-id uint)`**
- Returns the metadata URI for a certification
- Returns: `(response (optional (string-utf8 256)) uint)`

**`get-owner (token-id uint)`**
- Returns the current owner of a certification NFT
- Returns: `(response (optional principal) uint)`

### Read-Only Functions

**`get-certification (cert-id uint)`**
- Returns complete certification details
- Returns: `(optional certification-record)`

**`get-recall-info (cert-id uint)`**
- Returns recall information if device is recalled
- Returns: `(optional recall-record)`

**`is-device-recalled (cert-id uint)`**
- Checks if a device is currently recalled
- Returns: `(response bool uint)`

**`is-certification-valid (cert-id uint)`**
- Checks if certification is valid (not recalled and not expired)
- Returns: `(response bool uint)`

**`is-authorized-certifier (address principal)`**
- Checks if an address is an authorized certifier
- Returns: `bool`

**`is-recall-manager (address principal)`**
- Checks if an address is an authorized recall manager
- Returns: `bool`

**`get-manufacturer-devices (manufacturer principal)`**
- Returns list of all certification IDs for a manufacturer
- Returns: `(list 1000 uint)`

**`get-certification-history (cert-id uint)`**
- Returns complete audit trail for a certification
- Returns: `(list 100 event-record)`

**`get-contract-paused ()`**
- Returns current pause status of contract
- Returns: `bool`

**`get-contract-owner ()`**
- Returns the contract owner principal
- Returns: `principal`

## Deployment Guide

### Local Development with Clarinet

1. Navigate to the contract directory:
```bash
cd CareTrace_contract
```

2. Check the contract:
```bash
clarinet check
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage and cost analysis:
```bash
npm run test:report
```

5. Start a local development session:
```bash
clarinet integrate
```

### Testnet Deployment

1. Configure your testnet deployment settings in `Clarinet.toml` or deployment configuration

2. Ensure you have testnet STX tokens in your deployment wallet

3. Deploy using Clarinet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply -p <deployment-plan>
```

4. Verify deployment:
```bash
# Check contract on testnet explorer
# https://explorer.stacks.co/txid/<transaction-id>?chain=testnet
```

### Mainnet Deployment

1. Thoroughly test on testnet before mainnet deployment

2. Audit the contract code for security vulnerabilities

3. Configure mainnet deployment settings

4. Deploy using Clarinet:
```bash
clarinet deployment generate --mainnet
clarinet deployment apply -p <deployment-plan>
```

5. Initialize the contract:
   - Verify contract owner is set correctly
   - Add initial authorized certifiers
   - Add initial recall managers

### Post-Deployment Verification

1. Verify contract deployment on Stacks Explorer
2. Test basic operations (authorization, minting, queries)
3. Confirm read-only functions return expected values
4. Monitor contract events and transactions

## Testing

The project includes comprehensive unit tests using Vitest and the Clarinet SDK.

### Running Tests

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode for development
npm run test:watch
```

### Test Coverage

Tests should cover:
- Authorization and access control
- Certification minting
- NFT transfers
- Recall initiation
- Certification validation
- Edge cases and error conditions

## Security Notes

### Access Control

1. **Contract Owner**: The deploying principal has exclusive rights to:
   - Add/remove authorized certifiers
   - Add/remove recall managers
   - Pause/unpause the contract

2. **Authorized Certifiers**: Designated principals who can:
   - Mint new certification NFTs
   - Must be explicitly authorized by contract owner

3. **Recall Managers**: Designated principals who can:
   - Initiate device recalls
   - Execute batch recall operations

4. **Manufacturers**: NFT owners (typically manufacturers) who can:
   - Transfer certification NFTs
   - Update metadata URIs for their certifications

### Security Considerations

1. **Immutability**: Once a certification is minted, core data cannot be altered (only metadata URI can be updated by manufacturer)

2. **Recall Prevention**: Recalled certifications cannot be transferred, preventing circulation of recalled devices

3. **Expiry Validation**: The system checks certification expiry against block height for validity

4. **Audit Trail**: All significant events are recorded in certification history for transparency

5. **Pause Mechanism**: Contract owner can pause operations in emergency situations

### Best Practices

1. **Authorization Management**:
   - Carefully vet all certifiers before authorization
   - Use multi-signature wallets for contract owner operations
   - Regularly review and update authorized principals

2. **Metadata Storage**:
   - Store detailed certification data off-chain (IPFS recommended)
   - Ensure metadata URIs are persistent and immutable
   - Include cryptographic hashes in metadata for verification

3. **Recall Management**:
   - Document clear procedures for recall initiation
   - Establish severity level standards
   - Maintain off-chain notification systems for recall alerts

4. **Testing**:
   - Thoroughly test all functions before mainnet deployment
   - Perform security audits by qualified professionals
   - Test emergency pause procedures

5. **Monitoring**:
   - Monitor contract events for suspicious activity
   - Track certification minting rates
   - Alert on recall events

### Known Limitations

1. **Batch Operations**: The `batch-recall-by-lot` function requires manual iteration for each certification ID

2. **Storage Limits**:
   - Maximum 1,000 certifications per manufacturer
   - Maximum 100 history events per certification
   - Maximum 50 affected lots per recall

3. **Block Height as Timestamp**: Uses Stacks block height instead of Unix timestamps for expiry validation

## License

Please refer to the project's license file for licensing information.

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or contact the development team.

## Version

Current Version: 1.0.0

---

Built with Clarity on the Stacks blockchain.
