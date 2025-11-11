# 🐟 Fisheries Catch Limit Tracker

A comprehensive Clarity smart contract for tracking fishing quotas, catch records, and license management on the Stacks blockchain.

## 📋 Overview

The Fisheries Catch Limit Tracker is designed to help manage sustainable fishing practices by:

- 🎣 **License Management**: Issue, track, and suspend fishing licenses
- 🐠 **Species Quotas**: Set and monitor catch limits for different fish species
- 📊 **Catch Recording**: Log and verify fishing activities
- 🚤 **Vessel Registration**: Register and manage fishing vessels
- 🗓️ **Seasonal Controls**: Manage fishing seasons and quotas

## ⚡ Features

### 🏛️ Administrative Functions
- Issue and suspend fishing licenses
- Set species-specific quotas and limits
- Allocate individual fisher quotas
- Verify catch records
- Register vessels
- Control fishing seasons

### 👤 Fisher Functions
- Record catch data with location
- Check remaining quota
- View license status
- Access catch history

### 📖 Read-Only Functions
- Query license information
- Check species quotas
- View catch records
- Get vessel details
- Monitor season status

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Fisheries-Catch-Limit-Tracker
```

2. Check contract syntax:
```bash
clarinet check
```

3. Install dependencies for testing:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## 📝 Contract Usage

### 1. Issue a Fishing License
```clarity
(contract-call? .fisheries-catch-limit-tracker issue-fishing-license
  'SP1FISHER123...
  "commercial"
  u52560) ;; ~1 year in blocks
```

### 2. Set Species Quota
```clarity
(contract-call? .fisheries-catch-limit-tracker set-species-quota
  "tuna"
  u10000    ;; total quota
  u25       ;; minimum size
  u500)     ;; max per trip
```

### 3. Allocate Fisher Quota
```clarity
(contract-call? .fisheries-catch-limit-tracker allocate-fisher-quota
  'SP1FISHER123...
  "tuna"
  u1000)
```

### 4. Record a Catch
```clarity
(contract-call? .fisheries-catch-limit-tracker record-catch
  "tuna"
  u250
  "Pacific Ocean - 36.7783°N, 119.4179°W")
```

### 5. Register a Vessel
```clarity
(contract-call? .fisheries-catch-limit-tracker register-vessel
  'SP1FISHER123...
  "Sea Explorer"
  "ABC-123"
  u5000     ;; capacity
  "trawler")
```

## 🔍 Query Functions

### Check License Status
```clarity
(contract-call? .fisheries-catch-limit-tracker get-fishing-license 'SP1FISHER123...)
```

### View Remaining Quota
```clarity
(contract-call? .fisheries-catch-limit-tracker get-fisher-remaining-quota
  'SP1FISHER123...
  "tuna")
```

### Get Season Information
```clarity
(contract-call? .fisheries-catch-limit-tracker get-season-status)
```

## 🔐 Access Control

The contract implements role-based access control:

- **Contract Owner**: Can issue licenses, set quotas, verify catches, and manage seasons
- **Licensed Fishers**: Can record catches within their allocated quotas
- **Public**: Can query contract state and verify information

## 🏗️ Data Structures

### License Structure
```clarity
{
  license-id: uint,
  issued-at: uint,
  expires-at: uint,
  status: (string-ascii 20),
  license-type: (string-ascii 50)
}
```

### Species Quota Structure
```clarity
{
  total-quota: uint,
  remaining-quota: uint,
  min-size: uint,
  max-per-trip: uint
}
```

### Catch Record Structure
```clarity
{
  fisher: principal,
  species: (string-ascii 50),
  amount: uint,
  location: (string-ascii 100),
  timestamp: uint,
  verified: bool,
  season: uint
}
```

## ⚠️ Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-found` | Requested resource not found |
| u102 | `err-already-exists` | Resource already exists |
| u103 | `err-insufficient-quota` | Not enough quota available |
| u104 | `err-invalid-amount` | Invalid amount provided |
| u105 | `err-license-expired` | Fisher's license has expired |
| u106 | `err-license-suspended` | Fisher's license is suspended |
| u107 | `err-invalid-species` | Invalid species specified |
| u108 | `err-season-closed` | Fishing season is closed |

## 🧪 Testing

The contract includes comprehensive tests covering:
- License management workflows
- Quota allocation and tracking
- Catch recording validation
- Access control enforcement
- Error condition handling

Run the test suite:
```bash
npm test
```

## 🌊 Sustainability Features

- **Quota Management**: Prevents overfishing by enforcing catch limits
- **Seasonal Controls**: Allows for breeding season protections
- **Size Restrictions**: Enforces minimum size requirements
- **Trip Limits**: Controls maximum catch per fishing trip
- **Verification System**: Ensures catch reporting accuracy


## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

---

*Built with ❤️ for sustainable fishing practices on the Stacks blockchain* 🌊

# Fisheries Catch Limit Tracker

