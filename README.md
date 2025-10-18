# Dance Choreography IP Registry

A comprehensive smart contract solution for managing dance choreography intellectual property rights, ownership, and performance licensing on the Stacks blockchain.

## Overview

The Dance Choreography IP Registry enables choreographers to register their original work, establish ownership rights, manage performance licenses, and track royalties. Built with Clarity smart contracts, this system provides transparent, immutable records of choreography ownership and usage rights.

## Features

- **Choreography Registration**: Register original dance works with detailed metadata including title, description, duration, and style
- **Ownership Management**: Transfer and verify ownership of registered choreography
- **Performance Licensing**: Grant time-bound or perpetual licenses with customizable performance limits
- **License Types**: Support for single-use, annual, and perpetual license agreements
- **Performance Tracking**: Record and track individual performances with venue and recording status
- **Royalty Configuration**: Set and update royalty percentages with designated beneficiaries
- **License Validation**: Automatic verification of license validity based on expiration and usage limits
- **Performance History**: Comprehensive audit trail of all performances by licensee
- **License Revocation**: Owner-controlled ability to revoke granted licenses

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0

### Data Structures

#### Choreography Record
- Owner principal
- Title (max 100 ASCII characters)
- Description (max 500 UTF-8 characters)
- Creation block height
- Duration in seconds
- Style classification (max 50 ASCII characters)

#### Performance License
- Grant and expiration block heights
- License type (single-use, annual, perpetual)
- Performance counter
- Maximum performance limit (0 for unlimited)

#### Royalty Settings
- Percentage in basis points (100 = 1%, max 10000 = 100%)
- Beneficiary principal

#### Performance Record
- Performance block height
- Venue information (max 100 UTF-8 characters)
- Recording status flag

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0 or higher
- [Node.js](https://nodejs.org/) v14 or higher (for testing)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd dance-choreography
```

2. Navigate to the contract directory:
```bash
cd dance-choreography_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register a Choreography

```clarity
(contract-call? .dance-choreography register-choreography
    "Contemporary Solo"
    u"An expressive contemporary piece exploring themes of freedom"
    u240  ;; 4 minutes in seconds
    "Contemporary"
    u500  ;; 5% royalty
)
;; Returns: (ok u1) - choreography ID
```

### Grant a Performance License

```clarity
(contract-call? .dance-choreography grant-license
    u1                           ;; choreography-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
    "annual"                     ;; license-type
    u52560                       ;; duration: ~1 year in blocks
    u10                          ;; max 10 performances
)
;; Returns: (ok true)
```

### Record a Performance

```clarity
(contract-call? .dance-choreography record-performance
    u1                           ;; choreography-id
    u1                           ;; performance-id
    u"Lincoln Center, New York"  ;; venue
    true                         ;; recorded
)
;; Returns: (ok true)
```

### Transfer Ownership

```clarity
(contract-call? .dance-choreography transfer-ownership
    u1                           ;; choreography-id
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; new-owner
)
;; Returns: (ok true)
```

### Check License Validity

```clarity
(contract-call? .dance-choreography is-license-valid
    u1                           ;; choreography-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
)
;; Returns: (ok true) or (ok false)
```

## Contract Functions Documentation

### Public Functions

#### register-choreography
```clarity
(define-public (register-choreography
    (title (string-ascii 100))
    (description (string-utf8 500))
    (duration uint)
    (style (string-ascii 50))
    (royalty-percentage uint))
)
```
**Description**: Registers a new choreography with the caller as owner.

**Parameters**:
- `title`: Name of the choreography
- `description`: Detailed description
- `duration`: Length in seconds
- `style`: Dance style classification
- `royalty-percentage`: Royalty in basis points (0-10000)

**Returns**: `(ok uint)` with the new choreography ID

**Errors**:
- `err-invalid-license (u104)`: Royalty percentage exceeds 100%

---

#### transfer-ownership
```clarity
(define-public (transfer-ownership
    (choreography-id uint)
    (new-owner principal))
)
```
**Description**: Transfers ownership of a choreography to a new principal.

**Authorization**: Only current owner

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Choreography doesn't exist
- `err-unauthorized (u102)`: Caller is not the owner

---

#### grant-license
```clarity
(define-public (grant-license
    (choreography-id uint)
    (licensee principal)
    (license-type (string-ascii 20))
    (duration-blocks uint)
    (max-performances uint))
)
```
**Description**: Grants a performance license to a specified principal.

**Authorization**: Only choreography owner

**Parameters**:
- `choreography-id`: ID of the choreography
- `licensee`: Principal receiving the license
- `license-type`: "single-use", "annual", or "perpetual"
- `duration-blocks`: Number of blocks until expiration
- `max-performances`: Maximum allowed performances (0 for unlimited)

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Choreography doesn't exist
- `err-unauthorized (u102)`: Caller is not the owner

---

#### record-performance
```clarity
(define-public (record-performance
    (choreography-id uint)
    (performance-id uint)
    (venue (string-utf8 100))
    (recorded bool))
)
```
**Description**: Records a performance and increments the license usage counter.

**Authorization**: Valid license holder

**Parameters**:
- `choreography-id`: ID of the choreography performed
- `performance-id`: Unique identifier for this performance
- `venue`: Location of the performance
- `recorded`: Whether the performance was recorded

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: No license found for caller
- `err-expired-license (u105)`: License has expired
- `err-invalid-license (u104)`: Performance limit reached

---

#### revoke-license
```clarity
(define-public (revoke-license
    (choreography-id uint)
    (licensee principal))
)
```
**Description**: Revokes an existing performance license.

**Authorization**: Only choreography owner

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Choreography doesn't exist
- `err-unauthorized (u102)`: Caller is not the owner

---

#### update-royalty-settings
```clarity
(define-public (update-royalty-settings
    (choreography-id uint)
    (royalty-percentage uint)
    (beneficiary principal))
)
```
**Description**: Updates royalty configuration for a choreography.

**Authorization**: Only choreography owner

**Parameters**:
- `choreography-id`: ID of the choreography
- `royalty-percentage`: New royalty in basis points (0-10000)
- `beneficiary`: Principal to receive royalties

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Choreography doesn't exist
- `err-unauthorized (u102)`: Caller is not the owner
- `err-invalid-license (u104)`: Royalty percentage exceeds 100%

---

### Read-Only Functions

#### get-choreography
```clarity
(define-read-only (get-choreography (choreography-id uint)))
```
**Returns**: `(ok (optional {...}))` with choreography details or none

---

#### get-license
```clarity
(define-read-only (get-license (choreography-id uint) (licensee principal)))
```
**Returns**: `(ok (optional {...}))` with license details or none

---

#### get-royalty-settings
```clarity
(define-read-only (get-royalty-settings (choreography-id uint)))
```
**Returns**: `(ok (optional {...}))` with royalty configuration or none

---

#### get-performance
```clarity
(define-read-only (get-performance
    (choreography-id uint)
    (licensee principal)
    (performance-id uint))
)
```
**Returns**: `(ok (optional {...}))` with performance record or none

---

#### is-license-valid
```clarity
(define-read-only (is-license-valid (choreography-id uint) (licensee principal)))
```
**Description**: Checks if a license is currently valid based on expiration and usage limits.

**Returns**: `(ok bool)` - true if valid, false otherwise

---

#### get-choreography-count
```clarity
(define-read-only (get-choreography-count))
```
**Returns**: `(ok uint)` - total number of registered choreographies

---

#### is-owner
```clarity
(define-read-only (is-owner (choreography-id uint) (caller principal)))
```
**Returns**: `(ok bool)` - true if caller owns the choreography, false otherwise

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Record the deployed contract address for future reference

### Post-Deployment Verification

After deployment, verify the contract:

```bash
# Check contract is deployed
clarinet contract check <contract-address>

# Test a read-only function
clarinet call <contract-address> get-choreography-count
```

## Security Notes

### Access Control

- **Owner-Only Operations**: Functions like `transfer-ownership`, `grant-license`, `revoke-license`, and `update-royalty-settings` enforce strict ownership verification
- **License Validation**: The `record-performance` function validates both license expiration and usage limits before allowing execution
- **Immutable Records**: Once registered, choreography metadata cannot be modified to ensure data integrity

### Best Practices

1. **Royalty Limits**: The contract enforces a maximum royalty of 10000 basis points (100%) to prevent invalid configurations

2. **License Expiration**: Always check license validity before performing, as expired licenses cannot be used

3. **Performance Tracking**: Each performance must have a unique `performance-id` per licensee to prevent duplicate records

4. **Block Height Usage**: The contract uses `block-height` for timestamps, which is reliable but not human-readable dates

5. **Principal Verification**: Always verify `tx-sender` in production to ensure proper authorization

### Known Considerations

- **No STX Transfers**: This contract focuses on rights management and does not handle payment processing. Integrate with separate payment contracts if needed.

- **Performance ID Management**: Licensees are responsible for generating unique performance IDs. Consider implementing a counter system in your application layer.

- **License Overlap**: The contract allows multiple licenses for the same choreography-licensee pair by overwriting. Implement application-level checks if this is undesired.

- **Gas Costs**: Large-scale operations (many licenses, performances) should be batched carefully to manage transaction costs.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-unauthorized | Caller lacks permission for this operation |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-license | License parameters are invalid |
| u105 | err-expired-license | License has expired |

## License

This project is provided as-is for demonstration and educational purposes. Review carefully before production use.

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting
- Code follows Clarity best practices
- Documentation is updated for new features

## Support

For issues, questions, or contributions, please refer to the project's issue tracker or documentation.
