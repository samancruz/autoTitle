# autoTitle

A blockchain-based vehicle ownership NFT system built on the Stacks blockchain using Clarity smart contracts. autoTitle tokenizes vehicle ownership as non-fungible tokens, providing an immutable on-chain record for title provenance and facilitating trustless transfer settlement.

## Overview

autoTitle transforms traditional vehicle title management by leveraging blockchain technology to create verifiable, transferable digital vehicle titles. Each vehicle is represented as a unique NFT with associated metadata including VIN, make, model, and year. The system maintains a complete transfer history for each vehicle, enabling transparent provenance tracking.

## Features

- **NFT-Based Vehicle Titles**: Each vehicle title is represented as a unique non-fungible token (NFT) compliant with the SIP-009 standard
- **VIN Validation**: Enforces standard 17-character Vehicle Identification Numbers (VIN) for uniqueness and authenticity
- **Immutable Ownership Records**: On-chain storage of vehicle metadata including VIN, make, model, year, and minting details
- **Complete Transfer History**: Automatic tracking of all ownership transfers with timestamps and block heights
- **Authorized Registrar System**: Role-based access control for minting new titles, supporting DMV and authorized dealer workflows
- **Provenance Tracking**: Query complete ownership history for any vehicle by token ID or VIN
- **Title Burning**: Authorized removal of titles for totaled or scrapped vehicles
- **Trustless Transfers**: Direct peer-to-peer vehicle title transfers without intermediaries

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Token Standard**: SIP-009 NFT Trait
- **Contract Version**: 1.0.0
- **VIN Format**: 17-character ASCII string (ISO 3779 standard)

### Data Structures

#### Vehicle Information
Each vehicle title stores:
- `vin`: 17-character Vehicle Identification Number
- `make`: Vehicle manufacturer (up to 50 characters)
- `model`: Vehicle model name (up to 50 characters)
- `year`: Manufacturing year
- `minted-at`: Block height at minting
- `minted-by`: Principal address of the registrar who minted the title

#### Transfer History
Each transfer record includes:
- `from`: Sender's principal address
- `to`: Recipient's principal address
- `timestamp`: Block height of transfer
- `block-height`: Block height of transfer

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-token-owner | Sender does not own the specified token |
| u102 | err-vehicle-exists | Vehicle with this VIN already exists |
| u103 | err-vehicle-not-found | Vehicle token ID not found |
| u104 | err-transfer-failed | NFT transfer operation failed |
| u105 | err-invalid-vin | VIN does not meet format requirements |
| u106 | err-unauthorized | Caller is not authorized for this operation |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd autoTitle
```

2. Navigate to the contract directory:
```bash
cd autoTitle_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Minting a New Vehicle Title

Only authorized registrars can mint new vehicle titles. The contract owner is automatically authorized upon deployment.

```clarity
;; Mint a new vehicle title
(contract-call? .autoTitle mint-vehicle-title
  "1HGBH41JXMN109186"  ;; VIN (17 characters)
  "Honda"               ;; Make
  "Accord"              ;; Model
  u2021                 ;; Year
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)  ;; Owner principal
```

### Transferring a Vehicle Title

Vehicle owners can transfer their titles to new owners:

```clarity
;; Transfer token #1 from current owner to new owner
(contract-call? .autoTitle transfer-title
  u1  ;; Token ID
  tx-sender  ;; Current owner (must match tx-sender)
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)  ;; New owner
```

### Querying Vehicle Information

#### Get Vehicle Details by Token ID

```clarity
;; Get vehicle information
(contract-call? .autoTitle get-vehicle-info u1)

;; Returns:
;; (some {
;;   vin: "1HGBH41JXMN109186",
;;   make: "Honda",
;;   model: "Accord",
;;   year: u2021,
;;   minted-at: u12345,
;;   minted-by: ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
;; })
```

#### Get Token ID by VIN

```clarity
;; Lookup token by VIN
(contract-call? .autoTitle get-token-by-vin "1HGBH41JXMN109186")

;; Returns: (some u1)
```

#### Get Vehicle Owner

```clarity
;; Get current owner of token
(contract-call? .autoTitle get-owner u1)

;; Returns: (ok (some ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM))
```

#### Query Transfer History

```clarity
;; Get specific transfer record
(contract-call? .autoTitle get-transfer-record u1 u0)

;; Returns minting event:
;; (some {
;;   from: ST1...,  ;; Registrar
;;   to: ST2...,    ;; Initial owner
;;   timestamp: u12345,
;;   block-height: u12345
;; })

;; Get total number of transfers
(contract-call? .autoTitle get-transfer-count u1)

;; Returns: u2 (minting + 1 transfer)
```

### Managing Authorized Registrars

Only the contract owner can add or remove authorized registrars:

```clarity
;; Add a new authorized registrar (e.g., DMV)
(contract-call? .autoTitle set-registrar
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
  true)

;; Remove registrar authorization
(contract-call? .autoTitle set-registrar
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
  false)

;; Check if address is authorized
(contract-call? .autoTitle is-authorized-registrar
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Burning a Vehicle Title

Authorized registrars or the contract owner can burn titles for scrapped vehicles:

```clarity
;; Burn a vehicle title
(contract-call? .autoTitle burn-title u1)
```

## Contract Functions Documentation

### Public Functions

#### `mint-vehicle-title`
Creates a new vehicle title NFT.

**Parameters:**
- `vin` (string-ascii 17): Vehicle Identification Number
- `make` (string-ascii 50): Vehicle manufacturer
- `model` (string-ascii 50): Vehicle model
- `year` (uint): Manufacturing year
- `owner` (principal): Initial owner's address

**Returns:** `(response uint uint)` - Token ID on success

**Authorization:** Authorized registrars only

#### `transfer-title`
Transfers vehicle title to a new owner.

**Parameters:**
- `token-id` (uint): Token identifier
- `sender` (principal): Current owner
- `recipient` (principal): New owner

**Returns:** `(response bool uint)` - true on success

**Authorization:** Token owner only

#### `burn-title`
Permanently removes a vehicle title NFT.

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `(response bool uint)` - true on success

**Authorization:** Contract owner or authorized registrar

#### `set-registrar`
Adds or removes authorized registrar status.

**Parameters:**
- `registrar` (principal): Address to authorize/deauthorize
- `authorized` (bool): true to authorize, false to revoke

**Returns:** `(response bool uint)` - true on success

**Authorization:** Contract owner only

#### `transfer`
SIP-009 compliant transfer function (wrapper for transfer-title).

**Parameters:**
- `token-id` (uint): Token identifier
- `sender` (principal): Current owner
- `recipient` (principal): New owner

**Returns:** `(response bool uint)` - true on success

### Read-Only Functions

#### `get-vehicle-info`
Retrieves complete vehicle information.

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `(optional {...})` - Vehicle data or none

#### `get-token-by-vin`
Looks up token ID by VIN.

**Parameters:**
- `vin` (string-ascii 17): Vehicle Identification Number

**Returns:** `(optional uint)` - Token ID or none

#### `get-transfer-record`
Retrieves a specific transfer history entry.

**Parameters:**
- `token-id` (uint): Token identifier
- `transfer-index` (uint): Transfer sequence number

**Returns:** `(optional {...})` - Transfer data or none

#### `get-transfer-count`
Gets total number of transfers for a token.

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `uint` - Number of transfers

#### `is-authorized-registrar`
Checks if an address has registrar authorization.

**Parameters:**
- `registrar` (principal): Address to check

**Returns:** `bool` - true if authorized

#### `get-last-token-id`
Gets the most recently minted token ID.

**Returns:** `(response uint uint)` - Last token ID

#### `get-owner`
Gets the owner of a specific token.

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `(response (optional principal) uint)` - Owner address

#### `get-token-uri`
SIP-009 compliant URI function (currently returns none).

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `(response (optional string-ascii 256) uint)` - Token URI

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet and obtain testnet STX from the [faucet](https://explorer.stacks.co/sandbox/faucet?chain=testnet)

2. Update the testnet configuration in `autoTitle_contract/settings/Testnet.toml`

3. Deploy using Clarinet:
```bash
cd autoTitle_contract
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure you have sufficient STX for deployment fees

2. Update mainnet configuration in `autoTitle_contract/settings/Mainnet.toml`:
```toml
[autoTitle]
path = "contracts/autoTitle.clar"
clarity_version = 3
epoch = "latest"
```

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Add authorized registrars (DMVs, authorized dealers):
```bash
stacks call <contract-address> set-registrar <registrar-address> true
```

2. Document the contract address and share with authorized parties

3. Set up monitoring for contract events and transfers

## Testing

Run the test suite using Clarinet:

```bash
cd autoTitle_contract
clarinet test
```

Run contract checks:
```bash
clarinet check
```

Interactive testing in the console:
```bash
clarinet console
```

## Security Notes

### Access Control

- **Minting Authorization**: Only addresses explicitly authorized by the contract owner can mint new titles. The contract owner is automatically authorized at deployment.
- **Transfer Authorization**: Only the current owner of a vehicle title can initiate transfers.
- **Burn Authorization**: Only the contract owner or authorized registrars can burn titles.

### VIN Validation

- VINs must be exactly 17 characters (ISO 3779 standard)
- Each VIN can only be minted once, preventing duplicate title creation
- VIN uniqueness is enforced at the contract level

### Immutability Considerations

- Vehicle metadata (VIN, make, model, year) cannot be modified after minting
- Transfer history is append-only and cannot be altered
- Burned titles cannot be recovered or re-minted

### Best Practices

1. **Registrar Security**: Protect registrar private keys with hardware wallets or multi-sig setups
2. **VIN Verification**: Validate VINs off-chain before minting to ensure accuracy
3. **Owner Verification**: Verify recipient addresses before transfers to prevent irreversible mistakes
4. **Regular Audits**: Periodically review authorized registrars and revoke unused access
5. **Backup Systems**: Maintain off-chain records as backup for disaster recovery

### Known Limitations

- The contract does not validate VIN checksums (digit 9 of standard VINs)
- Token URIs are not implemented (returns none)
- No support for partial ownership or lienholder information
- Transfer history queries require sequential access by index

### Audit Status

This contract has not undergone a formal security audit. Users should conduct their own security review before deploying to mainnet.

## License

[Specify your license here]

## Contributing

Contributions are welcome. Please open an issue or submit a pull request.

## Support

For questions or issues, please open an issue on the repository or contact the development team.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contracts. Designed to bring transparency and efficiency to vehicle title management.