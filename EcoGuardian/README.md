# EcoGuardian - Decentralized Environmental Conservation Protocol

A Stacks smart contract that enables decentralized environmental conservation through carbon credits, community voting, and reputation-based governance.

## Overview

EcoGuardian is a blockchain-based platform that incentivizes environmental conservation by allowing participants (eco-guardians) to stake carbon credits, propose conservation initiatives, and vote on community projects. The system uses a reputation-based influence mechanism where voting power is determined by both carbon credits staked and eco-rating earned through participation.

## Key Features

- **Carbon Credit Staking**: Users can deposit STX tokens as carbon credits to become certified eco-guardians
- **Conservation Initiatives**: Certified guardians can propose environmental projects for community voting
- **Reputation System**: Eco-ratings enhance voting influence and reward active participants
- **Democratic Governance**: Community-driven decision making with configurable approval thresholds
- **Green Rewards**: Passive rewards for long-term commitment to environmental conservation

## Contract Architecture

### Data Structures

#### Eco-Guardians
```clarity
{
    carbon-credits: uint,      // Amount of STX staked as carbon credits
    eco-rating: uint,         // Environmental reputation score (0-100)
    last-activity-block: uint, // Block height of last activity
    is-certified: bool        // Certification status
}
```

#### Conservation Initiatives
```clarity
{
    coordinator: principal,           // Initiative proposer
    project-name: (string-ascii 100), // Project title
    impact-description: (string-utf8 500), // Detailed description
    support-votes: uint,             // Total influence supporting
    opposition-votes: uint,          // Total influence opposing
    deadline-block: uint,           // Voting deadline
    implemented: bool,              // Implementation status
    initiative-category: (string-ascii 20) // Project category
}
```

#### Eco-Ratings
```clarity
{
    rating: uint,           // Current rating (0-100)
    last-assessment: uint,  // Last rating update block
    green-actions: uint     // Number of positive actions taken
}
```

## Core Functions

### Guardian Management

#### `deposit-carbon-credits (credits uint)`
Stake STX tokens to become an eco-guardian or increase existing stake.

**Parameters:**
- `credits`: Amount of STX to stake

**Requirements:**
- Must have sufficient STX balance
- Credits must be greater than 0

**Returns:** `(ok uint)` - Amount of credits deposited

#### `withdraw-carbon-credits (credits uint)`
Withdraw previously staked carbon credits.

**Parameters:**
- `credits`: Amount to withdraw

**Requirements:**
- Must be a registered guardian
- Must have sufficient credits staked
- Credits must be greater than 0

**Returns:** `(ok uint)` - Amount withdrawn

### Initiative Management

#### `launch-conservation-initiative`
Propose a new environmental conservation project.

**Parameters:**
- `project-name`: Project title (max 100 chars)
- `impact-description`: Detailed project description (max 500 chars)
- `initiative-category`: Project category (max 20 chars)
- `duration`: Voting period in blocks

**Requirements:**
- Must be a certified guardian
- Must have at least 500 carbon credits staked

**Returns:** `(ok uint)` - Initiative ID

#### `cast-conservation-vote (initiative-id uint) (support bool)`
Vote on a conservation initiative.

**Parameters:**
- `initiative-id`: ID of the initiative
- `support`: true for support, false for opposition

**Requirements:**
- Must be a certified guardian
- Initiative must be active (before deadline)
- Cannot vote twice on same initiative

**Returns:** `(ok bool)`

#### `implement-initiative (initiative-id uint)`
Finalize an initiative after voting period ends.

**Parameters:**
- `initiative-id`: ID of the initiative

**Requirements:**
- Voting period must be over
- Initiative must not be already implemented

**Returns:** `(ok {approved: bool, approval-percentage: uint})`

### Reward System

#### `harvest-green-rewards`
Claim passive rewards based on staked credits, eco-rating, and time since last activity.

**Formula:** `(carbon-credits × eco-rating × blocks-since-activity) ÷ 15000`

**Requirements:**
- Must be a certified guardian
- Reward must be greater than 0

**Returns:** `(ok uint)` - Reward amount

### Read-Only Functions

#### `get-guardian-profile (guardian principal)`
Retrieve guardian information.

#### `get-conservation-initiative (initiative-id uint)`
Get initiative details.

#### `get-guardian-vote (initiative-id uint) (guardian principal)`
Check if and how a guardian voted on an initiative.

#### `get-eco-rating (user principal)`
Get user's eco-rating information.

#### `calculate-influence-power (guardian principal)`
Calculate voting influence: `carbon-credits × eco-rating`

#### `is-initiative-active (initiative-id uint)`
Check if an initiative is still accepting votes.

## Usage Examples

### Becoming an Eco-Guardian

```clarity
;; Deposit 1000 STX as carbon credits
(contract-call? .ecoguardian deposit-carbon-credits u1000)
```

### Proposing an Initiative

```clarity
;; Launch a reforestation project with 1440 block voting period (~10 days)
(contract-call? .ecoguardian launch-conservation-initiative 
    "Amazon Reforestation Project"
    "Plant 10,000 trees in deforested areas of the Amazon rainforest"
    "Reforestation"
    u1440)
```

### Voting on Initiatives

```clarity
;; Vote in support of initiative #1
(contract-call? .ecoguardian cast-conservation-vote u1 true)

;; Vote against initiative #2
(contract-call? .ecoguardian cast-conservation-vote u2 false)
```

### Checking Initiative Results

```clarity
;; Implement initiative #1 after voting period
(contract-call? .ecoguardian implement-initiative u1)
```

## Governance Parameters

### Conservation Threshold
- Default: 80% approval required for initiative passage
- Adjustable by contract admin
- Range: 1-100%

### Minimum Requirements
- **Initiative Proposal**: 500+ carbon credits
- **Voting Participation**: Must be certified guardian
- **Green Rewards**: Must have positive reward calculation

## Eco-Rating System

The eco-rating system encourages active participation:

- **Initial Rating**: 50/100 for new guardians
- **Voting Participation**: +3 points per vote
- **Successful Initiative**: +8 points for coordinator
- **Maximum Rating**: 100 points
- **Impact**: Higher ratings increase voting influence and green rewards

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 200 | `err-admin-only` | Action requires admin privileges |
| 201 | `err-guardian-not-found` | Guardian not registered |
| 202 | `err-insufficient-credits` | Not enough carbon credits |
| 203 | `err-guardian-exists` | Guardian already exists |
| 204 | `err-invalid-credits` | Invalid credit amount |
| 205 | `err-initiative-expired` | Initiative voting period ended |
| 206 | `err-vote-recorded` | Already voted on initiative |
| 207 | `err-not-guardian` | Not a certified guardian |

## Deployment

1. Deploy contract to Stacks blockchain
2. Contract deployer becomes admin with 100 eco-rating
3. Users can begin depositing carbon credits to participate

## Security Considerations

- **Sybil Resistance**: Economic barriers (STX staking) prevent spam
- **Vote Integrity**: One vote per guardian per initiative
- **Influence Weighting**: Credits + rating prevents gaming
- **Admin Controls**: Limited to threshold adjustment only

## Development Roadmap

### Phase 1 (Current)
- ✅ Core staking and voting functionality
- ✅ Eco-rating system
- ✅ Initiative management

### Phase 2 (Future)
- 🔄 Integration with carbon offset verification oracles
- 🔄 Multi-token support for different carbon credit types
- 🔄 Advanced governance features (delegation, quadratic voting)
- 🔄 Mobile app interface

### Phase 3 (Future)
- 🔄 Cross-chain carbon credit bridges
- 🔄 Integration with IoT environmental sensors
- 🔄 Automated impact verification

## Contributing

We welcome contributions to improve EcoGuardian! Please:

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests
4. Submit a pull request