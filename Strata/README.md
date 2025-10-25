# Strata 🏔️

**Decentralized Quadratic Funding on Stacks**

Strata is a quadratic funding platform built on the Stacks blockchain, enabling communities to democratically fund public goods with Bitcoin-secured smart contracts. By leveraging quadratic funding mechanisms, Strata amplifies the voice of the community while mitigating plutocratic influence.

## 🌟 What is Quadratic Funding?

Quadratic funding is a mathematically optimal way to fund public goods in a democratic community. Instead of one-dollar-one-vote, it uses a formula that values the number of contributors over the size of contributions:

- Small contributions from many people receive more matching funds
- Large contributions from few people receive less matching
- The optimal outcome for community preference is achieved

## ✨ Features

- **Create Funding Rounds**: Launch time-bound funding campaigns with matching pools
- **Submit Projects**: Projects can apply to funding rounds for community support
- **Contribute with STX**: Back projects you believe in with Stacks (STX) tokens
- **Quadratic Matching**: Automatically calculated matching funds based on contribution patterns
- **Bitcoin-Secured**: All transactions secured by Bitcoin through Stacks' Proof of Transfer
- **Transparent**: All contributions and distributions are on-chain and verifiable

## 🏗️ Architecture

### Smart Contract Components

**Funding Rounds**
- Time-bound campaigns with start and end blocks
- Matching pool funded by grants, DAOs, or sponsors
- Multiple projects can participate per round

**Projects**
- Community-submitted proposals seeking funding
- Track total contributions and unique contributor count
- Owned and managed by project creators

**Contributions**
- One contribution per address per project
- All contributions locked in contract until round finalization
- Transparent tracking of all backers

**Matching Algorithm**
- Simplified quadratic formula: `√(contributor_count) × base_amount`
- Fair distribution from matching pool to projects
- Prevents whale dominance in funding allocation

## 📖 Usage

### Creating a Funding Round

```clarity
(contract-call? .strata create-round 
  "Build the Future Q1 2025" 
  "Funding innovative projects on Stacks"
  u8640)  ;; ~2 months in blocks
```

### Adding to Matching Pool

```clarity
(contract-call? .strata add-to-matching-pool 
  u1          ;; round-id
  u50000000)  ;; 50 STX in microSTX
```

### Submitting a Project

```clarity
(contract-call? .strata submit-project
  u1  ;; round-id
  "My Awesome DeFi Protocol"
  "A revolutionary lending platform on Stacks")
```

### Contributing to a Project

```clarity
(contract-call? .strata contribute
  u1        ;; round-id
  u1        ;; project-id
  u5000000) ;; 5 STX
```

### Withdrawing Funds (Project Owners)

```clarity
(contract-call? .strata withdraw-funds
  u1  ;; round-id
  u1) ;; project-id
```

## 🔒 Security Considerations

- **One contribution per address**: Prevents gaming the system with multiple small contributions
- **Time-locked rounds**: Contributions only accepted during active round period
- **Owner-only withdrawals**: Only project owners can withdraw their raised funds
- **Finalization required**: Rounds must be finalized before fund distribution
- **Contract-held funds**: All STX held securely in contract until withdrawal

## 🛣️ Roadmap

- [ ] **V1**: Basic quadratic funding with single contribution per user
- [ ] **V2**: Enhanced QF algorithm with full quadratic calculation
- [ ] **V3**: Sybil resistance mechanisms (BrightID, Gitcoin Passport integration)
- [ ] **V4**: Multi-token support (fungible tokens beyond STX)
- [ ] **V5**: NFT rewards for contributors
- [ ] **V6**: Grant program analytics and reporting dashboard

## 🤝 Contributing

We welcome contributions from the community! Here's how you can help:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request
