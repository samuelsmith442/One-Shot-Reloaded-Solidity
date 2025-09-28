# RapBattle Protocol

RapBattle is a playful on-chain protocol that lets players mint "Rapper" NFTs, stake them to train away vices, and then battle head-to-head with on-chain bets using a custom fungible token (CRED).

## Core Components

### Rapper NFTs (ERC-721)
- One-click mint from the Rappers collection
- Each token has stats (skill, vice, wins) that affect battle outcomes
- Stats are stored in a mapping within the contract

### Staking ("Streets")
- Stake a Rapper to the protocol to gradually remove vices
- Earn CRED tokens per full day staked
- Unstake anytime to claim rewards and apply vice reduction

### Battles
- Two players match equal CRED bets
- Protocol computes outcome from the Rapper stats
- Winner receives the prize pool (minus protocol fee)
- Winner's Rapper accrues a win

### Credibility Token (CRED)
- ERC-20 token with module-owned mint/burn capabilities
- Used for staking rewards and battle wagers

## Project Structure

- `src/CRED.sol`: ERC-20 token implementation
- `src/RapperNFT.sol`: ERC-721 NFT implementation with rapper stats
- `src/RapperStaking.sol`: Staking contract for reducing vices and earning CRED
- `src/RapperBattle.sol`: Battle system for wagering CRED tokens
- `script/DeployRapBattle.s.sol`: Deployment script for all contracts
- `test/RapBattle.t.sol`: Comprehensive test suite

## Getting Started

This project uses [Foundry](https://book.getfoundry.sh/) for development and testing.

### Build

```shell
$ forge build
```

### Test

```shell
$ forge test
```

### Deploy

Set your private key as an environment variable:

```shell
$ export PRIVATE_KEY=your_private_key
```

Deploy to a network:

```shell
$ forge script script/DeployRapBattle.s.sol:DeployRapBattle --rpc-url <your_rpc_url> --broadcast
```

## Usage Flow

1. Users mint Rapper NFTs
2. Users can stake their Rappers to reduce vices and earn CRED
3. Users can create battles by wagering CRED tokens
4. Other users can join battles with their own Rappers
5. Battle outcomes are determined by rapper stats and some randomness
6. Winners receive the prize pool and their Rapper gains a win

## License

MIT
