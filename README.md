# GreenBond

A decentralized smart contract platform for issuing and trading carbon-backed bonds as sustainable finance instruments on the Stacks blockchain.

## Overview

GreenBond enables the on-chain issuance, trading, and management of green bonds backed by carbon credits. The contract provides a transparent and immutable system for tracking sustainable finance instruments, allowing verified carbon credit providers to issue bonds and investors to trade them in a decentralized manner.

## Features

- **Carbon-Backed Bond Issuance**: Verified providers can issue green bonds backed by carbon credits
- **Decentralized Trading**: Peer-to-peer transfer of bond tokens between accounts
- **Provider Verification System**: Contract owner can verify carbon credit providers
- **Bond Redemption**: Automatic redemption of bonds at maturity with calculated returns
- **Approval Mechanism**: Operator approval system for delegated bond management
- **Carbon Offset Tracking**: Track total carbon credits offset through the platform
- **Interest Calculation**: Built-in coupon rate calculation using basis points
- **Bond Lifecycle Management**: Issue, transfer, redeem, and deactivate bonds
- **Transparent Accounting**: On-chain tracking of all bond balances and transactions

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3
- **Token Standard**: Fungible token implementation for green bonds
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

The GreenBond contract implements the following key components:

- **Fungible Token**: `green-bond-token` for representing bond ownership
- **Bond Registry**: Stores comprehensive bond details including issuer, face value, coupon rate, maturity date, and carbon credits
- **Balance Tracking**: Maps bond ownership and balances per user per bond
- **Provider Verification**: Registry of verified carbon credit providers
- **Approval System**: Operator approvals for delegated bond management

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GreenBond
```

2. Navigate to the contract directory:
```bash
cd GreenBond_contract
```

3. Verify the installation:
```bash
clarinet --version
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Starting the Console

```bash
clarinet console
```

### 1. Add a Verified Carbon Credit Provider

Only the contract owner can add verified providers:

```clarity
(contract-call? .GreenBond add-verified-provider 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 2. Issue a Green Bond

Verified providers can issue bonds backed by carbon credits:

```clarity
(contract-call? .GreenBond issue-bond
  u1000000     ;; face-value: 1,000,000 microSTX
  u500         ;; coupon-rate: 5% (500 basis points)
  u52560       ;; maturity-blocks: ~1 year (assuming 10 min blocks)
  u100         ;; carbon-credits: 100 tons CO2
  u1000        ;; total-supply: 1,000 bonds
)
```

### 3. Transfer Bonds

Transfer bonds to another principal:

```clarity
(contract-call? .GreenBond transfer-bond
  u0                                                    ;; bond-id
  u100                                                  ;; amount
  tx-sender                                            ;; sender
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; recipient
)
```

### 4. Set Approval for Operator

Allow another principal to manage your bonds:

```clarity
(contract-call? .GreenBond set-approval
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; operator
  true                                         ;; approved
)
```

### 5. Redeem Bond at Maturity

Bond holders can redeem their bonds after maturity:

```clarity
(contract-call? .GreenBond redeem-bond u0)  ;; bond-id
```

### 6. Query Bond Information

Get details about a specific bond:

```clarity
(contract-call? .GreenBond get-bond u0)
```

### 7. Check Bond Balance

Query bond balance for a specific owner:

```clarity
(contract-call? .GreenBond get-bond-balance
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; owner
  u0                                            ;; bond-id
)
```

### 8. Calculate Bond Value

Calculate current value including interest:

```clarity
(contract-call? .GreenBond calculate-bond-value
  u0      ;; bond-id
  u100    ;; amount
)
```

### 9. Get Total Carbon Offset

View total carbon credits offset through the platform:

```clarity
(contract-call? .GreenBond get-total-carbon-offset)
```

## Contract Functions Documentation

### Public Functions

#### `add-verified-provider`
```clarity
(define-public (add-verified-provider (provider principal)))
```
Adds a verified carbon credit provider. Only callable by contract owner.

**Parameters:**
- `provider`: Principal address to verify

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner

---

#### `issue-bond`
```clarity
(define-public (issue-bond
  (face-value uint)
  (coupon-rate uint)
  (maturity-blocks uint)
  (carbon-credits uint)
  (total-supply uint)))
```
Issues a new green bond backed by carbon credits. Only verified providers can issue bonds.

**Parameters:**
- `face-value`: Face value of each bond unit
- `coupon-rate`: Interest rate in basis points (500 = 5%)
- `maturity-blocks`: Number of blocks until maturity
- `carbon-credits`: Amount of carbon credits backing the bond (in tons CO2)
- `total-supply`: Total number of bonds to issue

**Returns:** `(response uint uint)` - Bond ID on success

**Errors:**
- `err-not-authorized` (u101): Caller is not a verified provider
- `err-invalid-amount` (u106): Invalid supply or carbon credits amount

---

#### `transfer-bond`
```clarity
(define-public (transfer-bond
  (bond-id uint)
  (amount uint)
  (sender principal)
  (recipient principal)))
```
Transfers bond tokens from sender to recipient.

**Parameters:**
- `bond-id`: ID of the bond to transfer
- `amount`: Number of bonds to transfer
- `sender`: Address sending the bonds
- `recipient`: Address receiving the bonds

**Returns:** `(response bool uint)`

**Errors:**
- `err-bond-not-found` (u102): Bond does not exist
- `err-not-authorized` (u101): Caller not authorized to transfer
- `err-bond-not-active` (u105): Bond is not active
- `err-insufficient-balance` (u104): Insufficient bond balance
- `err-invalid-amount` (u106): Invalid transfer amount

---

#### `redeem-bond`
```clarity
(define-public (redeem-bond (bond-id uint)))
```
Redeems bonds at maturity, burning the bond tokens and calculating redemption value.

**Parameters:**
- `bond-id`: ID of the bond to redeem

**Returns:** `(response uint uint)` - Redemption value on success

**Errors:**
- `err-bond-not-found` (u102): Bond does not exist
- `err-maturity-not-reached` (u107): Maturity date not yet reached
- `err-bond-not-active` (u105): Bond is not active
- `err-already-redeemed` (u108): Bond already redeemed
- `err-insufficient-balance` (u104): No bonds to redeem

---

#### `set-approval`
```clarity
(define-public (set-approval (operator principal) (approved bool)))
```
Sets or revokes approval for an operator to manage caller's bonds.

**Parameters:**
- `operator`: Principal to grant/revoke approval
- `approved`: Boolean approval status

**Returns:** `(response bool uint)`

---

#### `deactivate-bond`
```clarity
(define-public (deactivate-bond (bond-id uint)))
```
Deactivates a bond, preventing further transfers. Only callable by bond issuer.

**Parameters:**
- `bond-id`: ID of the bond to deactivate

**Returns:** `(response bool uint)`

**Errors:**
- `err-bond-not-found` (u102): Bond does not exist
- `err-not-authorized` (u101): Caller is not the bond issuer

---

### Read-Only Functions

#### `get-bond`
```clarity
(define-read-only (get-bond (bond-id uint)))
```
Returns detailed information about a bond.

**Returns:** Optional bond data including issuer, face-value, coupon-rate, maturity-date, carbon-credits, total-supply, is-active, and redeemed status.

---

#### `get-bond-balance`
```clarity
(define-read-only (get-bond-balance (owner principal) (bond-id uint)))
```
Returns the bond balance for a specific owner and bond.

**Returns:** `uint` - Bond balance

---

#### `is-approved`
```clarity
(define-read-only (is-approved (owner principal) (operator principal)))
```
Checks if an operator is approved to manage an owner's bonds.

**Returns:** `bool` - Approval status

---

#### `get-provider-info`
```clarity
(define-read-only (get-provider-info (provider principal)))
```
Returns verification status and total credits issued for a provider.

**Returns:** Optional provider data with verified status and total-credits-issued.

---

#### `get-total-carbon-offset`
```clarity
(define-read-only (get-total-carbon-offset))
```
Returns the total carbon credits offset tracked by the contract.

**Returns:** `(response uint uint)` - Total carbon offset in tons CO2

---

#### `get-next-bond-id`
```clarity
(define-read-only (get-next-bond-id))
```
Returns the next bond ID that will be issued.

**Returns:** `(response uint uint)` - Next bond ID

---

#### `calculate-bond-value`
```clarity
(define-read-only (calculate-bond-value (bond-id uint) (amount uint)))
```
Calculates the current value of bonds including accrued interest.

**Parameters:**
- `bond-id`: ID of the bond
- `amount`: Number of bonds to calculate value for

**Returns:** `(response uint uint)` - Total value including interest

---

## Deployment Guide

### Local Development (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `GreenBond_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `GreenBond_contract/settings/Mainnet.toml`

2. Review and test thoroughly on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

**IMPORTANT**: Ensure you have sufficient STX for deployment fees and have thoroughly tested all functionality on devnet and testnet before deploying to mainnet.

## Security Notes

### Access Control

- **Contract Owner Privileges**: Only the contract owner can add verified carbon credit providers. The owner is set at deployment time and cannot be changed.
- **Provider Verification**: Only verified providers can issue bonds, ensuring quality control of carbon-backed instruments.
- **Issuer Controls**: Bond issuers can deactivate their bonds to prevent further trading if needed.

### Key Security Considerations

1. **Provider Verification**: The contract relies on the owner to verify legitimate carbon credit providers. Ensure thorough vetting before adding providers.

2. **No Built-in Payment Mechanism**: The current implementation does not include automatic STX or token payments on redemption. In production, integrate with a payment system or treasury.

3. **Immutable Bond Terms**: Once issued, bond parameters (face value, coupon rate, maturity) cannot be modified. Verify all parameters before issuance.

4. **Maturity Enforcement**: Bonds can only be redeemed after the maturity block height is reached. Plan maturity dates carefully.

5. **Balance Tracking**: The contract uses maps to track balances. Always verify balances before transfers to prevent errors.

6. **Approval Model**: The approval system allows operators full control over approved accounts' bonds. Grant approvals only to trusted parties.

7. **No Upgrade Path**: Clarity contracts are immutable once deployed. Plan for migration strategies if contract upgrades are needed.

### Recommended Security Practices

- Conduct a professional security audit before mainnet deployment
- Implement comprehensive unit and integration tests
- Use testnet extensively to validate all scenarios
- Monitor contract activity and bond issuance patterns
- Implement off-chain verification of carbon credit authenticity
- Document emergency procedures for handling issues
- Consider implementing circuit breakers for emergency pauses
- Maintain clear communication channels with bond holders

### Error Codes Reference

- `u100`: `err-owner-only` - Unauthorized: owner-only function
- `u101`: `err-not-authorized` - Unauthorized action
- `u102`: `err-bond-not-found` - Bond does not exist
- `u103`: `err-bond-already-exists` - Bond ID already exists
- `u104`: `err-insufficient-balance` - Insufficient bond balance
- `u105`: `err-bond-not-active` - Bond is not active
- `u106`: `err-invalid-amount` - Invalid amount provided
- `u107`: `err-maturity-not-reached` - Bond has not reached maturity
- `u108`: `err-already-redeemed` - Bond already redeemed

## Data Structures

### Bond Structure
```clarity
{
  issuer: principal,           ;; Bond issuer address
  face-value: uint,            ;; Face value per bond unit
  coupon-rate: uint,           ;; Interest rate in basis points
  maturity-date: uint,         ;; Block height at maturity
  carbon-credits: uint,        ;; Carbon credits backing (tons CO2)
  total-supply: uint,          ;; Total bonds issued
  is-active: bool,             ;; Bond active status
  redeemed: bool               ;; Redemption status
}
```

### Provider Structure
```clarity
{
  verified: bool,              ;; Verification status
  total-credits-issued: uint   ;; Total carbon credits issued
}
```

## Contributing

Contributions are welcome! Please ensure any pull requests:

- Include comprehensive tests
- Follow Clarity best practices
- Update documentation as needed
- Pass all existing tests

## License

This project is available for review and educational purposes. Please ensure proper licensing before production use.

## Disclaimer

This smart contract is provided as-is for sustainable finance applications. Users should:

- Conduct thorough testing before production use
- Obtain professional security audits
- Verify compliance with relevant regulations
- Understand the risks of blockchain-based financial instruments

The contract does not provide financial advice. Bond issuance and trading should comply with applicable securities laws and regulations in your jurisdiction.

## Support

For questions, issues, or contributions:

- Review the contract code in `GreenBond_contract/contracts/GreenBond.clar`
- Check Clarinet documentation: https://docs.hiro.so/clarinet
- Stacks documentation: https://docs.stacks.co
- Clarity language reference: https://docs.stacks.co/clarity

## Version

Current Version: 1.0.0
