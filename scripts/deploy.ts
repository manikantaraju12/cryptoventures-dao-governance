import { ethers } from "hardhat";
import dotenv from "dotenv";

dotenv.config();

async function main() {
    console.log("Deploying CryptoVentures DAO Governance System...");

    const [deployer] = await ethers.getSigners();
    console.log("Deployer address:", deployer.address);

    // Get initial balance
    const balance = await ethers.provider.getBalance(deployer.address);
    console.log("Deployer balance:", ethers.formatEther(balance), "ETH");

    // Deployment parameters
    const VOTING_DELAY = 1; // 1 block
    const VOTING_PERIOD = 50; // 50 blocks
    const PROPOSAL_THRESHOLD = ethers.parseEther("1"); // 1 ETH minimum to propose
    const HIGH_CONVICTION_LIMIT = ethers.parseEther("1000"); // 1000 ETH max
    const EXPERIMENTAL_LIMIT = ethers.parseEther("500"); // 500 ETH max
    const OPERATIONAL_LIMIT = ethers.parseEther("200"); // 200 ETH max

    // Deploy the main governance contract
    console.log("\nDeploying CryptoVenturesGovernance contract...");
    const CryptoVenturesGovernanceFactory = await ethers.getContractFactory("CryptoVenturesGovernance");

    const governance = await CryptoVenturesGovernanceFactory.deploy(
        VOTING_DELAY,
        VOTING_PERIOD,
        PROPOSAL_THRESHOLD,
        HIGH_CONVICTION_LIMIT,
        EXPERIMENTAL_LIMIT,
        OPERATIONAL_LIMIT
    );

    const governanceAddress = await governance.getAddress();
    console.log("CryptoVenturesGovernance deployed to:", governanceAddress);

    // Verify deployment
    console.log("\nVerifying contract state...");
    const votingDelay = await governance.votingDelay();
    const votingPeriod = await governance.votingPeriod();
    const proposalThreshold = await governance.proposalThreshold();

    console.log("Voting Delay (blocks):", votingDelay.toString());
    console.log("Voting Period (blocks):", votingPeriod.toString());
    console.log("Proposal Threshold (ETH):", ethers.formatEther(proposalThreshold));

    // Check treasury configuration
    const hcLimit = await governance.maxLimits(0);
    const expLimit = await governance.maxLimits(1);
    const opLimit = await governance.maxLimits(2);

    console.log("\nTreasury Configuration:");
    console.log("High Conviction Limit (ETH):", ethers.formatEther(hcLimit));
    console.log("Experimental Limit (ETH):", ethers.formatEther(expLimit));
    console.log("Operational Limit (ETH):", ethers.formatEther(opLimit));

    // Check role assignments
    const PROPOSER_ROLE = await governance.PROPOSER_ROLE();
    const EXECUTOR_ROLE = await governance.EXECUTOR_ROLE();
    const GUARDIAN_ROLE = await governance.GUARDIAN_ROLE();

    console.log("\nRole Assignments:");
    console.log("Deployer has PROPOSER_ROLE:", await governance.hasRole(PROPOSER_ROLE, deployer.address));
    console.log("Deployer has EXECUTOR_ROLE:", await governance.hasRole(EXECUTOR_ROLE, deployer.address));
    console.log("Deployer has GUARDIAN_ROLE:", await governance.hasRole(GUARDIAN_ROLE, deployer.address));

    console.log("\n✅ Deployment successful!");
    console.log(`Contract Address: ${governanceAddress}`);

    return governanceAddress;
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });
