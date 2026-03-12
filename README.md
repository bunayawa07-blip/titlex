## Overview

TitleX is a decentralized land title marketplace built on the Stacks blockchain using Clarity smart contracts. It provides a secure, transparent, and immutable system for property ownership registration, transfer, and verification.

## Features

- **Property Registration**: Register land titles with comprehensive details including location, area, and property type
- **Ownership Transfer**: Secure peer-to-peer property transfers with price negotiation
- **Title Verification**: Public verification of property ownership and title authenticity
- **Listing Management**: Property owners can list their titles for sale with custom pricing
- **Offer System**: Buyers can make offers on listed properties
- **Transaction History**: Complete audit trail of all property transfers
- **Property Search**: Query properties by ID, owner, or listing status

## Smart Contract Architecture

The TitleX system consists of a single comprehensive smart contract (`land-title-marketplace.clar`) that handles:

1. **Title Registration**: Create new property titles with unique identifiers
2. **Ownership Management**: Track current and historical ownership
3. **Marketplace Operations**: List, buy, and transfer properties
4. **Offer Management**: Submit and accept offers on properties
5. **Access Control**: Ensure only authorized users can perform specific actions

## Data Structures

### Property Title
- Property ID
- Owner address
- Location coordinates
- Property area (square meters)
- Property type (residential, commercial, agricultural)
- Registration timestamp
- Verification status

### Marketplace Listing
- Listed property ID
- Seller address
- Asking price
- Listing status (active/sold/cancelled)
- Listing timestamp

### Offer
- Offer ID
- Property ID
- Buyer address
- Offer amount
- Offer status (pending/accepted/rejected)

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Installation

```bash
cd titlex
npm install
```

### Check Contracts

```bash
clarinet check
```

### Run Tests

```bash
npm test
```

## Usage Examples

### Register a Property

```clarity
(contract-call? .land-title-marketplace register-property 
  "123 Main Street, CityName" 
  u5000 
  "residential")
```

### List Property for Sale

```clarity
(contract-call? .land-title-marketplace list-property-for-sale 
  u1 
  u100000000)
```

### Make an Offer

```clarity
(contract-call? .land-title-marketplace make-offer 
  u1 
  u95000000)
```

### Accept Offer and Transfer

```clarity
(contract-call? .land-title-marketplace accept-offer-and-transfer 
  u1)
```

## Security Features

- Ownership validation on all transfers
- Immutable registration records
- Double-listing prevention
- Atomic offer acceptance and transfer
- Public verification of all transactions

## License

MIT License

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Contact

For questions or support, please open an issue on GitHub.
