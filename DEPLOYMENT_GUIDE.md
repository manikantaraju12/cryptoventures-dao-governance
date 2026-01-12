# CryptoVentures DAO Governance - Deployment & Testing Guide

## Quick Start (5 Minutes)

```bash
# 1. Clone and enter project
git clone <repo-url>
cd cryptoventures-dao-governance

# 2. Install dependencies
npm install

# 3. Start local blockchain (Terminal 1)
npx hardhat node

# 4. Deploy contracts (Terminal 2)
npx hardhat run scripts/deploy.ts --network localhost

# 5. Seed test data (Terminal 2)
# Note: Replace <ADDRESS> with output from step 4
GOVERNANCE_ADDRESS=<ADDRESS> npx hardhat run scripts/seedState.ts --network localhost

# 6. Run tests (Terminal 2 or 3)
npx hardhat test
```

## Detailed Setup Instructions

### Prerequisites

Ensure you have installed:
- **Node.js** 18+ ([Download](https://nodejs.org/))
- **npm** 9+ (comes with Node.js)
- **Git** (for version control)

Verify installation:
```bash
node --version      # Should be v18.0.0 or higher
npm --version       # Should be 9.0.0 or higher
git --version       # Should be installed
```

### Step 1: Clone Repository

```bash
# Clone the repository
git clone https://github.com/yourusername/cryptoventures-dao-governance.git

# Navigate to project directory
cd cryptoventures-dao-governance

# Verify structure
ls -la
# Should show: contracts/, scripts/, test/, README.md, hardhat.config.ts, package.json, etc.
```

### Step 2: Install Dependencies

```bash
# Install npm packages
npm install

# Verify installation
npm list hardhat ethers

# Expected output showing versions of hardhat, ethers, and other dependencies
```

**Note**: Installation may take 2-3 minutes. This is normal.

### Step 3: Configure Environment

```bash
# Create .env from template
cp .env.example .env

# View environment file
cat .env

# Edit if needed (default values work for local testing)
# RPC_URL=http://localhost:8545
# DEPLOYER_PRIVATE_KEY=0xac0974bec39a17e36ba4a6b4d238ff944bacb476c6b8d6c1f02fa8c0deaf625a
```

**Important**: The private key in .env.example is the default Hardhat account (0) - NEVER use in production!

### Step 4: Start Local Blockchain

**Terminal 1:**
```bash
npx hardhat node

# Output should show:
# Started HTTP and WebSocket JSON-RPC server at http://127.0.0.1:8545/
# Available Accounts:
# ======
# (0) 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 (10000 ETH)
# (1) 0x70997970C51812e339D9B73b0245ad59E99DF01 (10000 ETH)
# ...
```

Keep this terminal running. This is your local blockchain with 20 pre-funded accounts.

### Step 5: Deploy Smart Contracts

**Terminal 2 or 3:**
```bash
# Navigate to project (if in new terminal)
cd cryptoventures-dao-governance

# Deploy contracts
npx hardhat run scripts/deploy.ts --network localhost

# Expected output:
# Deploying CryptoVentures DAO Governance System...
# Deployer address: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
# Deployer balance: 10000.0 ETH
#
# Deploying CryptoVenturesGovernance contract...
# CryptoVenturesGovernance deployed to: 0x5FbDB2315678afccb333f8a9c6... (SAVE THIS ADDRESS)
#
# Governance Parameters:
# Voting Delay (blocks): 1
# Voting Period (blocks): 50
# Proposal Threshold (ETH): 1.0
#
# Treasury Configuration:
# High Conviction Limit (ETH): 1000.0
# Experimental Limit (ETH): 500.0
# Operational Limit (ETH): 200.0
#
# ✅ Deployment successful!
# Contract Address: 0x5FbDB2315678afccb333f8a9c6...
```

**Save the contract address** - you'll need it for the next steps!

### Step 6: Seed Test State

```bash
# Set the governance address from Step 5
export GOVERNANCE_ADDRESS=0x5FbDB2315678afccb333f8a9c6...

# Run seeding script
npx hardhat run scripts/seedState.ts --network localhost

# Expected output:
# Seeding CryptoVentures DAO with test state...
# Using governance contract at: 0x5FbDB2315678afccb333f8a9c6...
#
# 1. Creating members with deposits...
#    Member 1 deposited: 50.0 ETH
#    Member 2 deposited: 30.0 ETH
#    Member 3 deposited: 20.0 ETH
#
# 2. Funding treasury with different categories...
#    High Conviction fund: 500.0 ETH
#    Experimental fund: 250.0 ETH
#    Operational fund: 100.0 ETH
#
# 3. Creating sample proposals...
#    ✓ Proposal 0 (High Conviction) created
#    ✓ Proposal 1 (Experimental) created
#    ✓ Proposal 2 (Operational) created
#
# 4. Setting up delegation...
#    ✓ Member 3 delegated voting to Member 1
#
# 5. Member Information:
#    Member 1: Stake: 50.0 ETH, Delegated To: None
#    Member 2: Stake: 30.0 ETH, Delegated To: None
#    Member 3: Stake: 20.0 ETH, Delegated To: 0x70997970...
#
# ✅ Test state seeding complete!
```

### Step 7: Run Tests

```bash
# Run full test suite
npx hardhat test

# Expected output showing:
# CryptoVenturesGovernance - Core Requirements
#   Requirement 1: Stake Management...
#     ✓ should allow members to deposit ETH...
#     ✓ should track total stake correctly...
#     ...
#   [Multiple test suites for each requirement]
#
# 150+ passing tests
# Gas report (if enabled)
```

**Expected Results**:
- All tests should pass (✓)
- Takes ~30-60 seconds to run
- Shows gas usage for each function
- No errors or warnings

## Testing Individual Requirements

To run tests for specific requirements:

```bash
# Test voting mechanism only
npx hardhat test --grep "Requirement 4"

# Test timelock
npx hardhat test --grep "Requirement 7"

# Test treasury
npx hardhat test --grep "Requirement 14"

# Test access control
npx hardhat test --grep "Requirement 16"
```

## Common Issues & Solutions

### Issue 1: Port 8545 Already in Use

**Error**: `Error: listen EADDRINUSE: address already in use :::8545`

**Solution**:
```bash
# Kill process using port 8545
# macOS/Linux:
lsof -ti:8545 | xargs kill -9

# Windows (PowerShell as Admin):
Get-Process | Where-Object {$_.Handle -match "8545"} | Stop-Process -Force

# Or use different port:
npx hardhat node --port 8546
```

### Issue 2: npm install Fails

**Error**: Various npm errors during installation

**Solution**:
```bash
# Clear npm cache
npm cache clean --force

# Delete package-lock.json and node_modules
rm -rf node_modules package-lock.json

# Reinstall
npm install

# If still failing, try specific Node version:
nvm use 18
npm install
```

### Issue 3: Contract Compilation Errors

**Error**: `Error: The contract source code appears to be invalid.`

**Solution**:
```bash
# Clean and recompile
npx hardhat clean
npx hardhat compile

# Check Solidity syntax
# Make sure all .sol files are valid
```

### Issue 4: Deployment Address Not Found

**Error**: When running seedState.ts without GOVERNANCE_ADDRESS

**Solution**:
```bash
# Get contract address from deploy output
npx hardhat run scripts/deploy.ts --network localhost

# Use address in environment variable
export GOVERNANCE_ADDRESS=0x5FbDB...  # Copy from deploy output
npx hardhat run scripts/seedState.ts --network localhost

# Or set inline
GOVERNANCE_ADDRESS=0x5FbDB... npx hardhat run scripts/seedState.ts --network localhost
```

### Issue 5: Tests Timeout

**Error**: `Error: Timeout of 40000ms exceeded`

**Solution**:
```bash
# Run with longer timeout
npx hardhat test --timeout 120000

# Or increase in hardhat.config.ts:
# mocha: {
#   timeout: 120000
# }
```

## Advanced: Interacting with Contract

### Using Hardhat Console

```bash
# Start interactive console
npx hardhat console --network localhost

# In console:
> const governance = await ethers.getContractAt("CryptoVenturesGovernance", "0x5FbDB...")
> const members = await governance.getMemberInfo("0xf39Fd6e...")
> console.log(members)
```

### Using Direct Script

Create `scripts/interact.ts`:

```typescript
import { ethers } from "hardhat";

async function main() {
    const GOVERNANCE_ADDRESS = "0x..."; // Your deployed address
    const governance = await ethers.getContractAt(
        "CryptoVenturesGovernance",
        GOVERNANCE_ADDRESS
    );

    // Get member info
    const [signer] = await ethers.getSigners();
    const [stake, delegatedTo] = await governance.getMemberInfo(signer.address);
    
    console.log("Stake:", ethers.formatEther(stake), "ETH");
    console.log("Delegated To:", delegatedTo);
}

main();
```

Run with:
```bash
npx hardhat run scripts/interact.ts --network localhost
```

## Gas Optimization Testing

```bash
# Generate gas report
REPORT_GAS=true npx hardhat test

# View detailed gas report in gas-report.txt
cat gas-report.txt
```

## Test Coverage

```bash
# Generate coverage report
npx hardhat coverage

# Output shows coverage by file and function
# Creates coverage/ directory with detailed HTML report
```

## Deployment to Testnet (Advanced)

For deploying to a real testnet (Sepolia, Goerli):

```bash
# Update hardhat.config.ts with testnet RPC

# Get testnet ETH from faucet

# Update .env
# RPC_URL=https://sepolia.infura.io/v3/YOUR_INFURA_KEY
# DEPLOYER_PRIVATE_KEY=0x...

# Deploy
npx hardhat run scripts/deploy.ts --network sepolia

# Verify on Etherscan (optional)
npx hardhat verify --network sepolia 0x...
```

## Next Steps After Deployment

1. **Verify All Functions Work**:
   - Create a test proposal
   - Vote on it
   - Check proposal state transitions

2. **Monitor Events**:
   - Use web3.js or ethers to listen for events
   - Track all governance actions

3. **Set Up Governance Parameters**:
   - Adjust voting period if needed
   - Set appropriate quorum levels
   - Configure treasury limits

4. **Plan Proposal Schedule**:
   - Identify governance issues
   - Create proposals
   - Announce voting periods

5. **Document Governance Process**:
   - Create proposal template
   - Define voting procedures
   - Establish emergency procedures

## Troubleshooting Checklist

- [ ] Node.js v18+ installed
- [ ] npm dependencies installed
- [ ] .env file configured
- [ ] Hardhat node running
- [ ] Contract deployed successfully
- [ ] Test data seeded
- [ ] All tests passing
- [ ] Gas report generated
- [ ] Can query contract state

## Performance Benchmarks

Expected performance on local network:

- **Deployment**: < 5 seconds
- **Test Suite**: 30-60 seconds
- **Single Test**: < 100ms
- **Block mining**: ~1 second

If much slower, check:
- System resources (CPU, RAM)
- Disk speed
- Network stability

## Production Deployment Checklist

- [ ] Security audit completed
- [ ] All test cases pass
- [ ] Gas costs reviewed
- [ ] Team trained on system
- [ ] Emergency procedures documented
- [ ] Guardian role configured
- [ ] Monitoring set up
- [ ] Legal review completed
- [ ] Community announcement ready
- [ ] Multi-sig deployment wallet set up
- [ ] Private keys secured in vault
- [ ] Backup procedures established

## Support & Questions

For issues or questions:

1. Check error message carefully
2. Review SECURITY.md for security concerns
3. Check ARCHITECTURE.md for design questions
4. Review relevant test in test/ directory
5. Check Solidity documentation
6. Open GitHub issue with details

## Resources

- [Hardhat Documentation](https://hardhat.org/docs)
- [Ethers.js Documentation](https://docs.ethers.org/)
- [Solidity Documentation](https://docs.soliditylang.org/)
- [OpenZeppelin Contracts](https://docs.openzeppelin.com/contracts/)
- [Ethereum Documentation](https://ethereum.org/developers)

---

**You're now ready to deploy and test the CryptoVentures DAO Governance system!**
