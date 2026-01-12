// SPDX-License-Identifier: MIT
pragma solidity 0.8.23;

import "./Voting.sol";
import "./TimeLock.sol";
import "../treasury/Treasury.sol";
import "../access/AccessControl.sol";

/// @title CryptoVenturesGovernance
/// @notice Main governance contract for CryptoVentures DAO
contract CryptoVenturesGovernance is AccessControl, Voting, TimeLock, Treasury {
    enum ProposalState {
        Pending,
        Active,
        Defeated,
        Succeeded,
        Queued,
        Expired,
        Executed,
        Canceled
    }

    enum ProposalType {
        HighConviction,
        Experimental,
        Operational
    }

    struct Proposal {
        uint256 id;
        address proposer;
        uint256 startBlock;
        uint256 endBlock;
        uint256 forVotes;
        uint256 againstVotes;
        uint256 abstainVotes;
        uint256 amount;
        address recipient;
        string description;
        ProposalType proposalType;
        bool canceled;
        bool executed;
        uint256 eta;
        mapping(address => bool) hasVoted;
        mapping(address => uint8) votes;
    }

    mapping(uint256 => Proposal) public proposals;
    uint256 public proposalCount;

    uint256 public votingDelay;
    uint256 public votingPeriod;
    uint256 public proposalThreshold;

    mapping(ProposalType => uint256) public quorumPercentages;
    mapping(ProposalType => uint256) public approvalThresholds;

    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        address indexed recipient,
        uint256 amount,
        string description,
        ProposalType proposalType,
        uint256 startBlock,
        uint256 endBlock
    );

    event ProposalStateChanged(uint256 indexed proposalId, ProposalState newState);
    event MemberDeposited(address indexed member, uint256 amount, uint256 newStake);
    event MemberWithdrawn(address indexed member, uint256 amount, uint256 newStake);

    /// @dev Initialize governance system
    constructor(
        uint256 _votingDelay,
        uint256 _votingPeriod,
        uint256 _proposalThreshold,
        uint256 highConvictionLimit,
        uint256 experimentalLimit,
        uint256 operationalLimit
    ) Treasury(highConvictionLimit, experimentalLimit, operationalLimit) {
        votingDelay = _votingDelay;
        votingPeriod = _votingPeriod;
        proposalThreshold = _proposalThreshold;

        // Set quorum requirements (percentage of total voting power)
        quorumPercentages[ProposalType.HighConviction] = 40; // 40%
        quorumPercentages[ProposalType.Experimental] = 20; // 20%
        quorumPercentages[ProposalType.Operational] = 10; // 10%

        // Set approval thresholds (percentage of votes for proposal to pass)
        approvalThresholds[ProposalType.HighConviction] = 66; // 66%
        approvalThresholds[ProposalType.Experimental] = 50; // 50%
        approvalThresholds[ProposalType.Operational] = 50; // 50%

        // Initialize roles
        _grantRole(PROPOSER_ROLE, msg.sender);
        _grantRole(EXECUTOR_ROLE, msg.sender);
        _grantRole(GUARDIAN_ROLE, msg.sender);
    }

    /// @notice Deposit ETH to become a member and gain voting power
    /// @dev Weighted voting: stake square root to reduce whale dominance
    function depositETH() external payable {
        require(msg.value > 0, "Governance: deposit amount must be greater than 0");

        uint256 newStake = members[msg.sender].stake + msg.value;
        _updateStake(msg.sender, newStake);

        emit MemberDeposited(msg.sender, msg.value, newStake);
    }

    /// @notice Withdraw ETH from the DAO
    /// @param amount The amount to withdraw
    function withdrawETH(uint256 amount) external {
        require(amount > 0, "Governance: withdrawal amount must be greater than 0");
        require(members[msg.sender].stake >= amount, "Governance: insufficient balance");

        // Cannot withdraw voting power while voting on active proposal
        // (simplified check - in production would check active proposals)

        uint256 newStake = members[msg.sender].stake - amount;
        _updateStake(msg.sender, newStake);

        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Governance: withdrawal failed");

        emit MemberWithdrawn(msg.sender, amount, newStake);
    }

    /// @notice Create a new proposal
    /// @param recipient The recipient address
    /// @param amount The amount to transfer
    /// @param description The proposal description
    /// @param proposalType The proposal type
    function createProposal(
        address recipient,
        uint256 amount,
        string memory description,
        ProposalType proposalType
    ) external onlyRole(PROPOSER_ROLE) returns (uint256) {
        require(recipient != address(0), "Governance: invalid recipient");
        require(amount > 0, "Governance: amount must be greater than 0");
        require(members[msg.sender].stake >= proposalThreshold, "Governance: insufficient stake to propose");
        require(bytes(description).length > 0, "Governance: description required");

        uint256 proposalId = proposalCount++;
        uint256 startBlock = block.number + votingDelay;
        uint256 endBlock = startBlock + votingPeriod;

        Proposal storage proposal = proposals[proposalId];
        proposal.id = proposalId;
        proposal.proposer = msg.sender;
        proposal.startBlock = startBlock;
        proposal.endBlock = endBlock;
        proposal.amount = amount;
        proposal.recipient = recipient;
        proposal.description = description;
        proposal.proposalType = proposalType;

        emit ProposalCreated(
            proposalId,
            msg.sender,
            recipient,
            amount,
            description,
            proposalType,
            startBlock,
            endBlock
        );

        return proposalId;
    }

    /// @notice Cast a vote on a proposal
    /// @param proposalId The proposal ID
    /// @param support The vote (1=for, 2=against, 3=abstain)
    function castVote(uint256 proposalId, uint8 support) external {
        require(proposalId < proposalCount, "Governance: invalid proposal");
        require(support >= 1 && support <= 3, "Governance: invalid vote");

        Proposal storage proposal = proposals[proposalId];
        require(block.number >= proposal.startBlock, "Governance: voting not started");
        require(block.number <= proposal.endBlock, "Governance: voting ended");
        require(!proposal.hasVoted[msg.sender], "Governance: already voted");
        require(members[msg.sender].stake > 0, "Governance: no voting power");

        uint256 votingPower = members[msg.sender].stake;
        proposal.hasVoted[msg.sender] = true;
        proposal.votes[msg.sender] = support;

        if (support == 1) {
            proposal.forVotes += votingPower;
        } else if (support == 2) {
            proposal.againstVotes += votingPower;
        } else {
            proposal.abstainVotes += votingPower;
        }

        emit VoteCast(msg.sender, proposalId, support, votingPower);
    }

    /// @notice Delegate voting power to another member
    /// @param delegate The delegate address
    function delegateVoting(address delegate) external {
        _delegateVotingPower(msg.sender, delegate);
    }

    /// @notice Revoke voting delegation
    function revokeDelegation() external {
        _revokeDelegation(msg.sender);
    }

    /// @notice Get the current state of a proposal
    /// @param proposalId The proposal ID
    /// @return The proposal state
    function getProposalState(uint256 proposalId) public view returns (ProposalState) {
        require(proposalId < proposalCount, "Governance: invalid proposal");

        Proposal storage proposal = proposals[proposalId];

        if (proposal.canceled) {
            return ProposalState.Canceled;
        }

        if (proposal.executed) {
            return ProposalState.Executed;
        }

        if (block.number <= proposal.endBlock) {
            if (block.number < proposal.startBlock) {
                return ProposalState.Pending;
            } else {
                return ProposalState.Active;
            }
        }

        // Voting has ended
        if (isQueued[proposalId]) {
            QueuedProposal memory queuedProposal = queuedProposals[proposalId];
            if (queuedProposal.canceled) {
                return ProposalState.Canceled;
            }
            if (queuedProposal.executed) {
                return ProposalState.Executed;
            }
            return ProposalState.Queued;
        }

        uint256 totalVotes = proposal.forVotes + proposal.againstVotes + proposal.abstainVotes;
        uint256 requiredQuorum = (totalStake * quorumPercentages[proposal.proposalType]) / 100;

        if (totalVotes < requiredQuorum) {
            return ProposalState.Defeated;
        }

        uint256 requiredApproval = (proposal.forVotes * 100) / totalVotes;
        if (requiredApproval >= approvalThresholds[proposal.proposalType]) {
            return ProposalState.Succeeded;
        }

        return ProposalState.Defeated;
    }

    /// @notice Queue a succeeded proposal for execution
    /// @param proposalId The proposal ID
    function queueProposal(uint256 proposalId) external onlyRole(PROPOSER_ROLE) {
        require(proposalId < proposalCount, "Governance: invalid proposal");
        require(getProposalState(proposalId) == ProposalState.Succeeded, "Governance: proposal not succeeded");

        Proposal storage proposal = proposals[proposalId];
        _queueProposal(proposalId, proposal.proposalType);

        emit ProposalStateChanged(proposalId, ProposalState.Queued);
    }

    /// @notice Execute a queued proposal
    /// @param proposalId The proposal ID
    function executeProposal(uint256 proposalId) external onlyRole(EXECUTOR_ROLE) {
        require(proposalId < proposalCount, "Governance: invalid proposal");
        require(getProposalState(proposalId) == ProposalState.Queued, "Governance: proposal not queued");

        Proposal storage proposal = proposals[proposalId];

        // Determine fund category based on proposal type
        Treasury.FundCategory category;
        if (proposal.proposalType == ProposalType.HighConviction) {
            category = Treasury.FundCategory.HighConviction;
        } else if (proposal.proposalType == ProposalType.Experimental) {
            category = Treasury.FundCategory.Experimental;
        } else {
            category = Treasury.FundCategory.Operational;
        }

        require(_executeProposal(proposalId), "Governance: execution failed");
        require(_withdraw(proposal.recipient, proposal.amount, category), "Governance: withdrawal failed");

        proposal.executed = true;
        emit ProposalStateChanged(proposalId, ProposalState.Executed);
    }

    /// @notice Cancel a proposal (only by guardian)
    /// @param proposalId The proposal ID
    function cancelProposal(uint256 proposalId) external onlyRole(GUARDIAN_ROLE) {
        require(proposalId < proposalCount, "Governance: invalid proposal");

        Proposal storage proposal = proposals[proposalId];
        require(!proposal.executed, "Governance: cannot cancel executed proposal");

        proposal.canceled = true;

        if (isQueued[proposalId]) {
            _cancelProposal(proposalId);
        }

        emit ProposalStateChanged(proposalId, ProposalState.Canceled);
    }

    /// @notice Get proposal details
    /// @param proposalId The proposal ID
    /// @return The proposal struct
    function getProposal(uint256 proposalId) external view returns (
        uint256 id,
        address proposer,
        uint256 startBlock,
        uint256 endBlock,
        uint256 amount,
        address recipient,
        string memory description,
        ProposalType proposalType,
        bool canceled,
        bool executed
    ) {
        require(proposalId < proposalCount, "Governance: invalid proposal");
        Proposal storage proposal = proposals[proposalId];

        return (
            proposal.id,
            proposal.proposer,
            proposal.startBlock,
            proposal.endBlock,
            proposal.amount,
            proposal.recipient,
            proposal.description,
            proposal.proposalType,
            proposal.canceled,
            proposal.executed
        );
    }

    /// @notice Get proposal votes
    /// @param proposalId The proposal ID
    /// @return forVotes Votes in favor
    /// @return againstVotes Votes against
    /// @return abstainVotes Abstain votes
    function getProposalVotes(uint256 proposalId)
        external
        view
        returns (uint256 forVotes, uint256 againstVotes, uint256 abstainVotes)
    {
        require(proposalId < proposalCount, "Governance: invalid proposal");
        Proposal storage proposal = proposals[proposalId];
        return (proposal.forVotes, proposal.againstVotes, proposal.abstainVotes);
    }

    /// @notice Check if a member has voted on a proposal
    /// @param proposalId The proposal ID
    /// @param member The member address
    /// @return Whether the member has voted
    function hasVoted(uint256 proposalId, address member) external view returns (bool) {
        require(proposalId < proposalCount, "Governance: invalid proposal");
        return proposals[proposalId].hasVoted[member];
    }

    /// @notice Set voting parameters (only by guardian)
    /// @param newVotingDelay The new voting delay
    /// @param newVotingPeriod The new voting period
    function setVotingParameters(uint256 newVotingDelay, uint256 newVotingPeriod)
        external
        onlyRole(GUARDIAN_ROLE)
    {
        require(newVotingDelay > 0, "Governance: invalid voting delay");
        require(newVotingPeriod > 0, "Governance: invalid voting period");

        votingDelay = newVotingDelay;
        votingPeriod = newVotingPeriod;
    }

    /// @notice Set proposal threshold (only by guardian)
    /// @param newThreshold The new threshold
    function setProposalThreshold(uint256 newThreshold) external onlyRole(GUARDIAN_ROLE) {
        require(newThreshold > 0, "Governance: invalid threshold");
        proposalThreshold = newThreshold;
    }

    /// @notice Set quorum requirement (only by guardian)
    /// @param proposalType The proposal type
    /// @param percentage The quorum percentage
    function setQuorumPercentage(ProposalType proposalType, uint256 percentage)
        external
        onlyRole(GUARDIAN_ROLE)
    {
        require(percentage > 0 && percentage <= 100, "Governance: invalid percentage");
        quorumPercentages[proposalType] = percentage;
    }

    /// @notice Set approval threshold (only by guardian)
    /// @param proposalType The proposal type
    /// @param percentage The approval percentage
    function setApprovalThreshold(ProposalType proposalType, uint256 percentage)
        external
        onlyRole(GUARDIAN_ROLE)
    {
        require(percentage > 0 && percentage <= 100, "Governance: invalid percentage");
        approvalThresholds[proposalType] = percentage;
    }

    /// @notice Set timelock delay (only by guardian)
    /// @param proposalType The proposal type
    /// @param delay The timelock delay
    function setTimelockDelay(ProposalType proposalType, uint256 delay)
        external
        onlyRole(GUARDIAN_ROLE)
    {
        _setTimelockDelay(ProposalType(uint256(proposalType)), delay);
    }

    /// @notice Get member voting power
    /// @param member The member address
    /// @return The voting power
    function getMemberVotingPower(address member) external view returns (uint256) {
        return getVotingPower(member);
    }

    /// @notice Get total treasury balance
    /// @return The total balance
    function getTreasuryBalance() external view returns (uint256) {
        return totalBalance;
    }

    /// @notice Get fund category balance
    /// @param category The fund category
    /// @return The balance
    function getCategoryBalance(Treasury.FundCategory category) external view returns (uint256) {
        return balances[category];
    }

    /// @notice Deposit funds into specific treasury category
    /// @param category The fund category
    function depositToCategory(Treasury.FundCategory category) external payable {
        require(msg.value > 0, "Governance: deposit amount must be greater than 0");
        _deposit(category, msg.value);
    }

    /// @notice Get current member information
    /// @param member The member address
    /// @return stake The member's stake
    /// @return delegatedTo The delegate address
    function getMemberInfo(address member) external view returns (uint256 stake, address delegatedTo) {
        return (members[member].stake, delegatedTo[member]);
    }

    /// @notice Receive ETH
    receive() external payable {
        depositETH();
    }
}
