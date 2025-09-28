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

### Prerequisites

Before you begin, ensure you have the following installed:

- **Git**: For cloning the repository
- **Foundry**: Ethereum development toolkit
  - Install via: `curl -L https://foundry.paradigm.xyz | bash` then `foundryup`
  - Or visit [Foundry Installation Guide](https://book.getfoundry.sh/getting-started/installation)

### Installation

1. **Clone the repository:**
   ```shell
   git clone <your-repo-url>
   cd One-Shot-Reloaded-Solidity
   ```

2. **Install dependencies:**
   ```shell
   forge install
   ```
   This will install all required dependencies including:
   - OpenZeppelin Contracts (for ERC-20, ERC-721, and security features)
   - Forge Standard Library (for testing utilities)

3. **Verify installation:**
   ```shell
   forge build
   ```
   If successful, you should see compilation output with no errors.

### Development Commands

#### Build the project
```shell
forge build
```

#### Run tests
```shell
# Run all tests
forge test

# Run tests with verbosity (shows console.log output)
forge test -vv

# Run specific test file
forge test --match-path test/RapBattle.t.sol

# Run tests with gas reporting
forge test --gas-report
```

#### Code formatting
```shell
# Format all Solidity files
forge fmt
```

### Deployment

#### Local Development
```shell
# Start local Anvil node
anvil

# In another terminal, deploy to local network
forge script script/DeployRapBattle.s.sol:DeployRapBattle --rpc-url http://localhost:8545 --broadcast --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

#### Testnet/Mainnet Deployment
1. **Set up environment variables:**
   ```shell
   # Create .env file (never commit this!)
   echo "PRIVATE_KEY=your_private_key_here" > .env
   echo "RPC_URL=your_rpc_url_here" >> .env

   # Load environment variables
   source .env
   ```

2. **Deploy to network:**
   ```shell
   forge script script/DeployRapBattle.s.sol:DeployRapBattle --rpc-url $RPC_URL --broadcast --private-key $PRIVATE_KEY --verify
   ```

### Project Structure Overview
- `src/`: Smart contract source files
- `test/`: Test files
- `script/`: Deployment and utility scripts
- `lib/`: Dependencies (managed by Foundry)
- `out/`: Compiled contract artifacts
- `cache/`: Build cache files

## Usage Flow

1. Users mint Rapper NFTs
2. Users can stake their Rappers to reduce vices and earn CRED
3. Users can create battles by wagering CRED tokens
4. Other users can join battles with their own Rappers
5. Battle outcomes are determined by rapper stats and some randomness
6. Winners receive the prize pool and their Rapper gains a win

## License

MIT
