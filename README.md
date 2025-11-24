# deedToken

A non-fungible token (NFT) smart contract for on-chain real estate ownership on the Stacks blockchain. DeedToken enables atomic title transfers validated by an oracle that interfaces with existing land registries, providing a bridge between traditional real estate record systems and blockchain-based ownership.

## Overview

DeedToken implements a SIP-009 compliant NFT standard for representing real estate property ownership. Each token represents a unique property deed with associated metadata including property address, registry ID, square footage, and validation status. All ownership transfers require oracle validation to ensure compliance with off-chain land registry systems, preventing fraudulent transfers and maintaining legal alignment.

## Features

- **SIP-009 NFT Compliance**: Fully compatible with the Stacks NFT standard
- **Oracle-Validated Transfers**: All transfers require validation from a designated oracle that checks against existing land registries
- **Atomic Title Transfers**: Two-step transfer process ensuring registry validation before ownership changes
- **Property Metadata Storage**: On-chain storage of property address, registry ID, and square footage
- **Deed Freeze Mechanism**: Ability to freeze deeds for disputed or problematic properties
- **Validation Tracking**: Historical record of all oracle validations with block height timestamps
- **Pending Transfer Queue**: Transparent system for tracking transfers awaiting oracle approval
- **Burn Capability**: Oracle can burn tokens for invalidated properties

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Token Standard**: SIP-009 (Non-Fungible Token)
- **Contract Version**: 1.0.0

### Token Structure

Each DeedToken contains the following metadata:
- `property-address`: String up to 256 ASCII characters
- `registry-id`: String up to 128 ASCII characters (unique identifier from land registry)
- `square-footage`: Unsigned integer representing property size
- `validated`: Boolean indicating oracle validation status
- `frozen`: Boolean indicating if transfers are currently blocked

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-token-owner | Caller does not own the specified token |
| u102 | err-token-exists | Token ID already exists |
| u103 | err-token-not-found | Token ID does not exist |
| u104 | err-not-oracle | Action requires oracle privileges |
| u105 | err-transfer-not-validated | Transfer has not been validated by oracle |
| u106 | err-deed-frozen | Deed is frozen and cannot be transferred |
| u107 | err-invalid-registry-id | Registry ID is invalid or empty |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd deedToken
```

2. Install dependencies:
```bash
cd deedToken_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Read-Only Functions

#### Get Last Token ID
```clarity
(contract-call? .deedToken get-last-token-id)
;; Returns: (ok u5) - the ID of the most recently minted token
```

#### Get Token Owner
```clarity
(contract-call? .deedToken get-owner u1)
;; Returns: (ok (some ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM))
```

#### Get Deed Metadata
```clarity
(contract-call? .deedToken get-deed-metadata u1)
;; Returns: (ok (some {
;;   property-address: "123 Main St, City, State 12345",
;;   registry-id: "REG-2024-001",
;;   square-footage: u2500,
;;   validated: true,
;;   frozen: false
;; }))
```

#### Check if Deed is Frozen
```clarity
(contract-call? .deedToken is-deed-frozen u1)
;; Returns: (ok false)
```

#### Get Validation Status
```clarity
(contract-call? .deedToken get-validation-status u1 "REG-2024-001")
;; Returns: (ok (some {
;;   validated-at: u1000,
;;   validator: ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
;; }))
```

#### Get Pending Transfer
```clarity
(contract-call? .deedToken get-pending-transfer u1)
;; Returns: (ok (some {
;;   from: ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM,
;;   to: ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG,
;;   validated: false
;; }))
```

### Public Functions

#### Mint New Deed (Oracle Only)
```clarity
(contract-call? .deedToken mint-deed
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "123 Main St, City, State 12345"
  "REG-2024-001"
  u2500
)
;; Returns: (ok u1) - the newly minted token ID
```

#### Initiate Transfer
```clarity
;; Token owner initiates transfer
(contract-call? .deedToken initiate-transfer
  u1
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
;; Returns: (ok true)
;; Creates a pending transfer awaiting oracle validation
```

#### Validate and Execute Transfer (Oracle Only)
```clarity
;; Oracle validates and executes the transfer
(contract-call? .deedToken validate-and-transfer u1)
;; Returns: (ok true)
;; Completes the transfer and clears pending status
```

#### Direct Transfer (Oracle Only)
```clarity
;; Oracle executes direct transfer (SIP-009 compliance)
(contract-call? .deedToken transfer
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
;; Returns: (ok true)
```

#### Freeze/Unfreeze Deed (Oracle Only)
```clarity
;; Freeze a deed (prevents transfers)
(contract-call? .deedToken set-deed-frozen u1 true)
;; Returns: (ok true)

;; Unfreeze a deed (allows transfers)
(contract-call? .deedToken set-deed-frozen u1 false)
;; Returns: (ok true)
```

#### Update Oracle Address (Contract Owner Only)
```clarity
(contract-call? .deedToken set-oracle-address
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
)
;; Returns: (ok true)
```

#### Burn Deed (Oracle Only)
```clarity
(contract-call? .deedToken burn-deed u1)
;; Returns: (ok true)
;; Permanently destroys the token and removes metadata
```

## Contract Functions Documentation

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-last-token-id` | None | `(response uint uint)` | Returns the ID of the last minted token |
| `get-token-uri` | `token-id: uint` | `(response (optional string-ascii) uint)` | Returns IPFS URI for token metadata |
| `get-owner` | `token-id: uint` | `(response (optional principal) uint)` | Returns the owner's principal address |
| `get-deed-metadata` | `token-id: uint` | `(response (optional {...}) uint)` | Returns all metadata for a deed |
| `get-validation-status` | `token-id: uint, registry-id: string-ascii` | `(response (optional {...}) uint)` | Returns validation details |
| `get-pending-transfer` | `token-id: uint` | `(response (optional {...}) uint)` | Returns pending transfer details |
| `is-deed-frozen` | `token-id: uint` | `(response bool uint)` | Returns freeze status |
| `get-oracle-address` | None | `(response principal uint)` | Returns current oracle address |

### Public Functions

| Function | Access Control | Parameters | Description |
|----------|----------------|------------|-------------|
| `mint-deed` | Oracle Only | `recipient, property-address, registry-id, square-footage` | Mints a new deed token |
| `initiate-transfer` | Token Owner | `token-id, recipient` | Initiates transfer pending oracle validation |
| `validate-and-transfer` | Oracle Only | `token-id` | Validates and executes pending transfer |
| `transfer` | Oracle Only | `token-id, sender, recipient` | Direct SIP-009 compliant transfer |
| `set-deed-frozen` | Oracle Only | `token-id, frozen` | Freezes or unfreezes a deed |
| `set-oracle-address` | Contract Owner | `new-oracle` | Updates the oracle principal |
| `burn-deed` | Oracle Only | `token-id` | Burns a token permanently |

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
cd deedToken_contract
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .deedToken get-last-token-id)
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Check deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure all tests pass:
```bash
npm run test:report
```

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment configuration carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Set the oracle address:
```clarity
(contract-call? .deedToken set-oracle-address '<oracle-principal>)
```

2. Document the contract address and oracle address
3. Set up oracle infrastructure to monitor and validate transfers
4. Establish procedures for handling disputed properties (freeze mechanism)

## Security Considerations

### Access Control

- **Contract Owner**: Can only update the oracle address. Cannot mint tokens or interfere with transfers.
- **Oracle**: Has elevated privileges including minting, validating transfers, freezing deeds, and burning tokens. The oracle must be a trusted entity with secure key management.
- **Token Owners**: Can only initiate transfers of tokens they own. Cannot complete transfers without oracle validation.

### Oracle Trust Model

The security of this contract depends on the oracle's integrity. The oracle should:
- Maintain secure connections to official land registries
- Validate property ownership before minting tokens
- Verify legal transfer requirements before validating transfers
- Follow established procedures for freezing disputed properties
- Implement multi-signature controls for critical operations

### Best Practices

1. **Oracle Security**: The oracle private key should be stored in a hardware security module (HSM) or multi-signature wallet.

2. **Validation Procedures**: Establish clear protocols for:
   - Verifying initial property ownership before minting
   - Validating transfer legality with land registries
   - Handling ownership disputes
   - Freezing and unfreezing deeds

3. **Monitoring**: Implement monitoring systems to:
   - Track all minting events
   - Monitor pending transfers
   - Alert on unusual activity
   - Log oracle actions

4. **Freeze Mechanism**: Use the freeze capability for:
   - Properties under legal dispute
   - Suspected fraudulent activity
   - Properties with unclear ownership
   - Temporary holds during registry updates

5. **Burn Capability**: Only burn tokens when:
   - Property ownership has been legally invalidated
   - Duplicate tokens exist for the same property
   - Registry records show the property no longer exists

### Known Limitations

- **Oracle Dependency**: The system's security is dependent on oracle integrity. A compromised oracle could mint fraudulent tokens or approve invalid transfers.
- **Off-Chain Trust**: While transfers are on-chain, the initial validation relies on off-chain land registry data.
- **Irreversibility**: Blockchain transactions are irreversible. Once a transfer is validated, it cannot be undone without another transfer.
- **Registry Synchronization**: The system requires active oracle monitoring to keep on-chain ownership synchronized with land registry systems.

## Testing

The project uses Vitest with the Clarinet SDK for comprehensive testing.

### Run All Tests
```bash
npm test
```

### Run Tests with Coverage
```bash
npm run test:report
```

### Watch Mode
```bash
npm run test:watch
```

### Test Coverage

Tests should cover:
- Token minting by oracle
- Transfer initiation and validation workflow
- Access control enforcement
- Freeze/unfreeze functionality
- Burn functionality
- Error conditions
- SIP-009 compliance

## License

ISC

## Contributing

Contributions are welcome. Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## Support

For issues, questions, or contributions, please open an issue on the project repository.

## Acknowledgments

Built with Clarity smart contract language on the Stacks blockchain, leveraging Bitcoin's security for real estate tokenization.
