# Merchant-Rail

A decentralized payment processing system built on the Stacks blockchain that enables merchants to create on-chain wallets and generate QR-encoded payment requests for seamless cryptocurrency transactions.

## Overview

Merchant-Rail provides a trustless payment infrastructure where merchants can register their businesses, generate payment requests, and receive cryptocurrency payments directly to their wallets. The system maintains a complete transaction history on-chain, ensuring transparency and auditability.

## Features

- Decentralized merchant registration system
- QR-code based payment request generation
- On-chain payment processing and verification
- Transaction history tracking
- Support for STX and other token types
- Merchant wallet management
- Active merchant status monitoring

## Contract Functions

### Public Functions

#### register-merchant

Registers a new merchant in the system and creates an on-chain wallet.

**Parameters:**
- `business-name` (string-utf8 100): The name of the merchant's business

**Returns:**
- Success: `{merchant-identifier: uint, wallet-address: principal}`
- Error codes: ERR-INVALID-BUSINESS-NAME

**Example:**
```clarity
(contract-call? .merchant-rail register-merchant u"Coffee Shop")
```

#### encode-payment-qr

Generates a payment request that can be encoded into a QR code for customer scanning.

**Parameters:**
- `merchant-identifier` (uint): The unique ID of the registered merchant
- `payment-amount` (uint): The amount to be paid in the smallest currency unit
- `currency-type` (string-ascii 10): The token type (e.g., "STX")

**Returns:**
- Success: `{payment-id: uint, merchant-id: uint, merchant-wallet: principal, amount: uint, token-type: string-ascii}`
- Error codes: ERR-MERCHANT-DOES-NOT-EXIST, ERR-INVALID-PAYMENT-AMOUNT, ERR-INVALID-CURRENCY-TYPE

**Example:**
```clarity
(contract-call? .merchant-rail encode-payment-qr u1 u1000000 "STX")
```

#### process-payment-from-qr

Processes a payment from a QR code scan, transferring tokens from the customer to the merchant.

**Parameters:**
- `transaction-identifier` (uint): The unique payment request ID
- `currency-type` (string-ascii 10): The token type being paid

**Returns:**
- Success: `true`
- Error codes: ERR-INVALID-QR-PARAMETERS, ERR-TRANSACTION-EXECUTION-FAILED

**Example:**
```clarity
(contract-call? .merchant-rail process-payment-from-qr u1 "STX")
```

### Read-Only Functions

#### get-merchant-payments

Retrieves payment information for a specific merchant.

**Parameters:**
- `merchant-identifier` (uint): The merchant's unique ID

**Returns:**
- Success: `merchant-identifier`
- Error codes: ERR-MERCHANT-DOES-NOT-EXIST

#### get-merchant-details

Retrieves complete details of a registered merchant.

**Parameters:**
- `merchant-identifier` (uint): The merchant's unique ID

**Returns:**
- Optional merchant data structure or none

#### get-payment-details

Retrieves complete details of a transaction.

**Parameters:**
- `transaction-identifier` (uint): The transaction's unique ID

**Returns:**
- Optional transaction data structure or none

## Data Structures

### Merchant Record

```clarity
{
  merchant-id: uint,
  business-name: (string-utf8 100),
  payment-wallet: principal,
  is-active-merchant: bool,
  registration-block: uint
}
```

### Transaction Record

```clarity
{
  transaction-id: uint,
  associated-merchant: uint,
  payment-amount: uint,
  currency-type: (string-ascii 10),
  transaction-status: (string-ascii 20),
  block-timestamp: uint,
  merchant-wallet: principal
}
```

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS` (u100): Unauthorized access attempt
- `ERR-MERCHANT-DOES-NOT-EXIST` (u101): Merchant not found or inactive
- `ERR-INVALID-QR-PARAMETERS` (u102): Invalid QR code parameters provided
- `ERR-TRANSACTION-EXECUTION-FAILED` (u103): Payment transfer failed
- `ERR-INVALID-BUSINESS-NAME` (u104): Business name is empty or invalid
- `ERR-INVALID-PAYMENT-AMOUNT` (u105): Payment amount must be greater than zero
- `ERR-INVALID-CURRENCY-TYPE` (u106): Currency type is empty or invalid