# ArtVerify - Decentralized Art Authentication Network

## Overview

ArtVerify is a blockchain-based smart contract system built on the Stacks blockchain that enables decentralized authentication of digital artworks. The platform creates a trustless network where art critics can stake tokens, authenticate artworks, and earn rewards for their expertise, while artists can get their work verified through a transparent, community-driven process.

## Key Features

- **Decentralized Authentication**: Community-driven art verification without central authority
- **Stake-based Critic System**: Critics must stake STX tokens to participate, ensuring skin in the game
- **Reward Mechanism**: Critics earn STX rewards for each authentication they perform
- **Objection System**: Community members can challenge questionable authentications
- **Transparent Tracking**: All authentications and scores are permanently recorded on-chain
- **Multi-status Workflow**: Artworks progress through different verification states

## Architecture

### Core Components

1. **Art Gallery**: Central registry of submitted artworks
2. **Authentication Reports**: Detailed critic evaluations of artworks
3. **Art Critics**: Registered evaluators who stake tokens to participate
4. **Reward System**: Automatic compensation for authentic evaluations

### Data Structures

#### ArtGallery Map
```clarity
{
  artwork-id: uint,
  artist: principal,
  artwork-hash: (string-ascii 64),
  status: (string-ascii 20),
  authentication-count: uint,
  total-authenticity-score: uint,
  creation-time: uint
}
```

#### AuthenticationReports Map
```clarity
{
  artwork-id: uint,
  critic: principal,
  authenticity-score: uint,
  analysis-hash: (string-ascii 64),
  timestamp: uint,
  status: (string-ascii 20)
}
```

#### ArtCritics Map
```clarity
{
  critic: principal,
  stake: uint,
  authentication-count: uint,
  expertise-rating: uint,
  status: (string-ascii 20)
}
```

## Getting Started

### For Artists

#### 1. Submit Artwork for Authentication
```clarity
(contract-call? .artverify submit-artwork 
  "artwork-hash-sha256-64-chars" 
  u1) ;; artwork-id
```

**Parameters:**
- `artwork-hash`: SHA256 hash of your artwork (64 character string)
- `artwork-id`: Unique identifier for your artwork (must be ≥ 0)

**Requirements:**
- Artwork hash cannot be empty
- Artwork ID must not already exist
- Artwork ID must be a valid positive integer

#### 2. Update Artwork Status
```clarity
(contract-call? .artverify update-artwork-status 
  u1 ;; artwork-id
  "verified") ;; new-status
```

**Valid Statuses:**
- `"pending"`: Initial submission state
- `"authenticated"`: Has received critic evaluations
- `"rejected"`: Marked as inauthentic
- `"verified"`: Final verified state

### For Art Critics

#### 1. Register as a Critic
```clarity
(contract-call? .artverify register-critic)
```

**Requirements:**
- Must have minimum stake amount in STX balance (default: 100 STX)
- Cannot already be registered as a critic
- Stake amount will be automatically transferred to contract

#### 2. Submit Authentication Report
```clarity
(contract-call? .artverify submit-authentication
  u1 ;; artwork-id
  u85 ;; authenticity-score (0-100)
  "analysis-hash-64-chars") ;; analysis-hash
```

**Parameters:**
- `artwork-id`: ID of artwork to authenticate
- `authenticity-score`: Score from 0-100 indicating authenticity confidence
- `analysis-hash`: Hash of your detailed analysis

**Requirements:**
- Must be registered as active critic
- Cannot authenticate your own artwork
- Cannot authenticate same artwork twice
- Analysis hash cannot be empty
- Authenticity score must be between 0-100

**Rewards:**
- Automatically receive authentication reward (default: 50 STX)
- Expertise rating increases by 1 point

#### 3. Object to Authentication
```clarity
(contract-call? .artverify object-authentication
  u1 ;; artwork-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; critic-principal
  "Reason for objection - detailed explanation")
```

**Requirements:**
- Must pay objection fee (equal to minimum stake)
- Cannot object to your own authentication
- Must provide non-empty reason

#### 4. Withdraw Stake
```clarity
(contract-call? .artverify withdraw-stake)
```

**Requirements:**
- Critic status must be "paused" or "inactive"
- Only available after curator suspension or voluntary pause

### For Community Members

#### View Artwork Details
```clarity
(contract-call? .artverify get-artwork-details u1)
```

#### View Authentication Report
```clarity
(contract-call? .artverify get-authentication-details 
  u1 ;; artwork-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7) ;; critic
```

#### View Critic Profile
```clarity
(contract-call? .artverify get-critic-details
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Check Critic Earnings
```clarity
(contract-call? .artverify get-critic-earnings
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### For Gallery Curators

#### Update System Settings
```clarity
(contract-call? .artverify update-gallery-settings
  u150 ;; new-min-stake
  u75) ;; new-authentication-reward
```

#### Suspend Critic
```clarity
(contract-call? .artverify suspend-critic
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Economics

### Staking Mechanism
- **Minimum Stake**: 100 STX (configurable)
- **Purpose**: Ensures critics have economic incentive for honest evaluations
- **Withdrawal**: Only possible when critic is paused/inactive

### Reward System
- **Authentication Reward**: 50 STX per evaluation (configurable)
- **Funding**: Rewards paid from contract balance
- **Qualification**: Must be active critic with valid authentication

### Objection System
- **Objection Fee**: Equal to minimum stake amount
- **Purpose**: Prevent spam objections while allowing community oversight
- **Effect**: Marks authentication report as "objected" for review

## Security Features

### Access Control
- Artists can only update their own artworks
- Critics cannot authenticate their own work
- Only gallery curator can modify system settings
- Staking requirements prevent Sybil attacks

### Validation Checks
- Input sanitization for all string parameters
- Numeric range validation for scores and IDs
- Existence checks prevent double-submissions
- Balance verification before transfers

### Error Handling
The contract includes comprehensive error codes:

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Insufficient permissions |
| u101 | ERR-ARTWORK-NOT-FOUND | Artwork doesn't exist |
| u102 | ERR-ALREADY-AUTHENTICATED | Duplicate authentication attempt |
| u103 | ERR-INVALID-AUTHENTICITY-SCORE | Score not in 0-100 range |
| u104 | ERR-INSUFFICIENT-BALANCE | Not enough STX for operation |
| u105 | ERR-NOT-CRITIC | User not registered as critic |
| u106 | ERR-ARTWORK-EXISTS | Artwork ID already taken |
| u107 | ERR-EMPTY-HASH | Hash parameter cannot be empty |
| u108 | ERR-INVALID-ID | Invalid artwork ID |
| u109 | ERR-EMPTY-REASON | Objection reason cannot be empty |
| u110 | ERR-SELF-OBJECTION | Cannot object to own authentication |
| u111 | ERR-EMPTY-STATUS | Status parameter cannot be empty |
| u112 | ERR-INVALID-STATUS | Status not in allowed values |
| u113 | ERR-ALREADY-REGISTERED | Critic already registered |

## Workflow Examples

### Complete Authentication Flow

1. **Artist submits artwork**
   ```clarity
   (submit-artwork "a1b2c3d4e5f6..." u1)
   ```

2. **Critics register and authenticate**
   ```clarity
   (register-critic) ;; Critic A
   (submit-authentication u1 u90 "analysis1...")
   
   (register-critic) ;; Critic B  
   (submit-authentication u1 u85 "analysis2...")
   ```

3. **Community review**
   ```clarity
   (get-artwork-details u1) ;; Check scores and count
   ```

4. **Final verification**
   ```clarity
   (update-artwork-status u1 "verified") ;; Artist confirms
   ```

### Objection Flow

1. **Community member objects to authentication**
   ```clarity
   (object-authentication u1 'SP2J6ZY... "Suspicious high score without justification")
   ```

2. **Authentication marked for review**
   - Status changes to "objected"
   - Objection fee transferred to contract
   - Community can evaluate the concern

## Best Practices

### For Artists
- Use strong, unique hashes for artwork identification
- Keep original files and hash generation records
- Monitor authentication progress and respond to community feedback
- Only update status to "verified" after thorough community review

### For Critics
- Conduct thorough analysis before submitting authenticity scores
- Document analysis methodology in hash reference
- Maintain consistent evaluation standards
- Respond professionally to objections

### For Community
- Review authentication reports before objecting
- Provide detailed, constructive objection reasons
- Consider critic's expertise rating and history
- Support honest critics through the reward system

## Development and Testing

### Local Development
1. Set up Stacks development environment
2. Deploy contract to local testnet
3. Test all functions with different user roles
4. Verify economic incentives work as expected

### Integration
- Compatible with Stacks wallet integrations
- Can be integrated with IPFS for artwork storage
- Supports web3 frontend frameworks
- API-friendly read-only functions

## Future Enhancements

- **Reputation System**: Advanced critic scoring based on accuracy
- **Category Specialization**: Critics can specialize in art types
- **Automated Rewards**: Time-based or milestone-based bonus systems
- **Governance**: Community voting on system parameters
- **Cross-chain Integration**: Support for other blockchain networks
