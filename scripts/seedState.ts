import { ethers } from "hardhat";
import dotenv from "dotenv";

dotenv.config();

async function main() {
    console.log("Seeding CryptoVentures DAO with test state...");

    const [deployer, member1, member2, member3, recipient] = await ethers.getSigners();

    // Get the deployed contract
    const governanceAddress = process.env.GOVERNANCE_ADDRESS;
    if (!governanceAddress) {
        throw new Error("GOVERNANCE_ADDRESS environment variable not set");
    }

    const governance = await ethers.getContractAt("CryptoVenturesGovernance", governanceAddress);

    console.log("Using governance contract at:", governanceAddress);

    // Step 1: Create members with varying stakes
    console.log("\n1. Creating members with deposits...");

    const deposit1 = ethers.parseEther("50");
    const deposit2 = ethers.parseEther("30");
    const deposit3 = ethers.parseEther("20");

    let tx = await governance.connect(member1).depositETH({ value: deposit1 });
    await tx.wait();
    console.log("   Member 1 deposited:", ethers.formatEther(deposit1), "ETH");

    tx = await governance.connect(member2).depositETH({ value: deposit2 });
    await tx.wait();
    console.log("   Member 2 deposited:", ethers.formatEther(deposit2), "ETH");

    tx = await governance.connect(member3).depositETH({ value: deposit3 });
    await tx.wait();
    console.log("   Member 3 deposited:", ethers.formatEther(deposit3), "ETH");

    // Step 2: Fund treasury with different categories
    console.log("\n2. Funding treasury with different categories...");

    const hcFund = ethers.parseEther("500");
    const expFund = ethers.parseEther("250");
    const opFund = ethers.parseEther("100");

    tx = await governance.connect(deployer).depositToCategory(0, { value: hcFund });
    await tx.wait();
    console.log("   High Conviction fund: ", ethers.formatEther(hcFund), "ETH");

    tx = await governance.connect(deployer).depositToCategory(1, { value: expFund });
    await tx.wait();
    console.log("   Experimental fund:    ", ethers.formatEther(expFund), "ETH");

    tx = await governance.connect(deployer).depositToCategory(2, { value: opFund });
    await tx.wait();
    console.log("   Operational fund:     ", ethers.formatEther(opFund), "ETH");

    // Step 3: Create sample proposals
    console.log("\n3. Creating sample proposals...");

    // High Conviction Proposal
    tx = await governance.connect(member1).createProposal(
        recipient.address,
        ethers.parseEther("5"),
        "Strategic investment in emerging DeFi protocol",
        0 // HighConviction
    );
    let receipt = await tx.wait();
    console.log("   ✓ Proposal 0 (High Conviction) created");

    // Experimental Proposal
    tx = await governance.connect(member1).createProposal(
        recipient.address,
        ethers.parseEther("2"),
        "Experimental investment in Layer 2 scaling solution",
        1 // Experimental
    );
    receipt = await tx.wait();
    console.log("   ✓ Proposal 1 (Experimental) created");

    // Operational Proposal
    tx = await governance.connect(member2).createProposal(
        recipient.address,
        ethers.parseEther("1"),
        "Fund community management team",
        2 // Operational
    );
    receipt = await tx.wait();
    console.log("   ✓ Proposal 2 (Operational) created");

    // Step 4: Set up delegation for voting
    console.log("\n4. Setting up delegation...");

    tx = await governance.connect(member3).delegateVoting(member1.address);
    await tx.wait();
    console.log("   ✓ Member 3 delegated voting to Member 1");

    // Step 5: Check member info
    console.log("\n5. Member Information:");

    const [stake1, delegate1] = await governance.getMemberInfo(member1.address);
    console.log("   Member 1:");
    console.log("     Stake:", ethers.formatEther(stake1), "ETH");
    console.log("     Delegated To:", delegate1 === ethers.ZeroAddress ? "None" : delegate1);

    const [stake2, delegate2] = await governance.getMemberInfo(member2.address);
    console.log("   Member 2:");
    console.log("     Stake:", ethers.formatEther(stake2), "ETH");
    console.log("     Delegated To:", delegate2 === ethers.ZeroAddress ? "None" : delegate2);

    const [stake3, delegate3] = await governance.getMemberInfo(member3.address);
    console.log("   Member 3:");
    console.log("     Stake:", ethers.formatEther(stake3), "ETH");
    console.log("     Delegated To:", delegate3 === ethers.ZeroAddress ? "None" : delegate3);

    // Step 6: Check proposal details
    console.log("\n6. Proposal Details:");

    for (let i = 0; i < 3; i++) {
        const proposal = await governance.getProposal(i);
        console.log(`   Proposal ${i}:`);
        console.log(`     Description: ${proposal.description}`);
        console.log(`     Amount: ${ethers.formatEther(proposal.amount)} ETH`);
        console.log(`     Type: ${["High Conviction", "Experimental", "Operational"][proposal.proposalType]}`);
        console.log(`     Recipient: ${proposal.recipient}`);

        const state = await governance.getProposalState(i);
        const stateNames = ["Pending", "Active", "Defeated", "Succeeded", "Queued", "Expired", "Executed", "Canceled"];
        console.log(`     Current State: ${stateNames[state]}`);
    }

    // Step 7: Treasury status
    console.log("\n7. Treasury Status:");

    const hcBalance = await governance.getCategoryBalance(0);
    const expBalance = await governance.getCategoryBalance(1);
    const opBalance = await governance.getCategoryBalance(2);
    const totalBalance = await governance.getTreasuryBalance();

    console.log("   High Conviction Balance:", ethers.formatEther(hcBalance), "ETH");
    console.log("   Experimental Balance:   ", ethers.formatEther(expBalance), "ETH");
    console.log("   Operational Balance:    ", ethers.formatEther(opBalance), "ETH");
    console.log("   Total Treasury:         ", ethers.formatEther(totalBalance), "ETH");

    // Step 8: Print voting parameter summary
    console.log("\n8. Governance Parameters:");

    const votingDelay = await governance.votingDelay();
    const votingPeriod = await governance.votingPeriod();
    const proposalThreshold = await governance.proposalThreshold();

    console.log("   Voting Delay:        ", votingDelay.toString(), "blocks");
    console.log("   Voting Period:       ", votingPeriod.toString(), "blocks");
    console.log("   Proposal Threshold:  ", ethers.formatEther(proposalThreshold), "ETH");

    console.log("\n✅ Test state seeding complete!");
    console.log("\nKey Addresses:");
    console.log("  Governance:", governanceAddress);
    console.log("  Member 1:  ", member1.address);
    console.log("  Member 2:  ", member2.address);
    console.log("  Member 3:  ", member3.address);
    console.log("  Recipient: ", recipient.address);
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });
