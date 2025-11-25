# Social NFT Rewards System

Incentivize community engagement and content creation through a decentralized rewards distribution platform built on Stacks.

## Overview

The Social NFT Rewards System enables platforms to reward users for meaningful social interactions, content creation, and NFT engagement. Verified curators can distribute rewards while users can claim tokens for their contributions to the ecosystem.

## Key Features

- **Engagement Tracking**: Record and reward user interactions with content
- **Curator System**: Verified curators can distribute rewards to deserving creators
- **Content Boosts**: Create reward pools for popular or quality content
- **Flexible Rewards**: Support for multiple engagement types and platforms
- **Transparent Distribution**: All reward claims and distributions are logged on-chain
- **Emergency Controls**: Admin can pause the system if needed

## User Roles

### Admin
- Verify and remove curators
- Mint initial reward supply
- Toggle system on/off
- Update platform metadata

### Curators
- Distribute rewards to creators
- Validate quality content
- Manage reward pools

### Users
- Claim engagement rewards
- Transfer social points
- Participate in the ecosystem

## Main Functions

### For Users
```clarity
;; Claim rewards for engagement
(claim-engagement-reward reward-amount engagement-type content-ref)

;; Transfer points to others
(transfer amount sender recipient memo)
```

### For Curators
```clarity
;; Distribute rewards to creators
(distribute-reward reward-amount recipient platform-id action-ref)
```

### For Admins
```clarity
;; Verify new curator
(verify-curator curator-address)

;; Toggle system status
(toggle-system)
```

## Engagement Types

The system supports various engagement types (represented as uint):
- 1: Content creation
- 2: Quality comments
- 3: NFT curation
- 4: Community moderation
- 5: Platform promotion
- 6+ : Custom platform-specific actions

## Token Economics

- **Token Name**: SocialRewards
- **Symbol**: SOCIAL
- **Decimals**: 6
- **Max Supply**: 8,000,000,000 SOCIAL
- **Initial Supply**: 4,000,000,000 SOCIAL

## Integration Example

```clarity
;; Step 1: Verify curator
(contract-call? .social-nft-rewards verify-curator 'SP2...)

;; Step 2: Curator distributes reward
(contract-call? .social-nft-rewards distribute-reward u1000000 'SP3... u1 0xabc...)

;; Step 3: User claims engagement reward
(contract-call? .social-nft-rewards claim-engagement-reward u500000 u2 0xdef...)
```

## Security Features

- Duplicate action prevention
- Curator authorization checks
- Address validation on all operations
- Global pause mechanism
- Event logging for auditing

## Development Setup

```bash
# Clone repository
git clone <repo-url>

# Install dependencies
clarinet check

# Run tests
clarinet test

# Deploy
clarinet deploy
```

## Testing

The contract includes comprehensive tests for:
- Curator verification and removal
- Reward distribution flows
- Engagement claim validation
- Access control mechanisms
- Duplicate prevention

## Events

All significant actions emit events:
- `engagement-claimed`: When users claim rewards
- `reward-distributed`: When curators distribute rewards

## Use Cases

1. **Social Media Platforms**: Reward quality content creation
2. **NFT Marketplaces**: Incentivize curation and discovery
3. **Community DAOs**: Distribute governance participation rewards
4. **Creator Platforms**: Compensate contributors automatically
5. **Gaming Communities**: Reward helpful community members

## Roadmap

- [ ] Multi-tier curator system
- [ ] Automated reward calculations
- [ ] Reputation scoring
- [ ] Cross-platform integration
- [ ] Analytics dashboard