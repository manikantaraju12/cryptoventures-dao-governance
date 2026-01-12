// SPDX-License-Identifier: MIT
pragma solidity 0.8.23;

/// @title TimeLock
/// @notice Implements time-locked execution for proposals
contract TimeLock {
    enum ProposalType {
        HighConviction,
        Experimental,
        Operational
    }

    struct QueuedProposal {
        uint256 proposalId;
        uint256 eta; // estimated time of arrival (execution time)
        bool executed;
        bool canceled;
    }

    mapping(uint256 => QueuedProposal) public queuedProposals;
    mapping(uint256 => bool) public isQueued;

    uint256 public constant MIN_TIMELOCK = 2;
    uint256 public constant MAX_TIMELOCK = 30 days;

    mapping(ProposalType => uint256) public timelockDelays;

    event ProposalQueued(uint256 indexed proposalId, uint256 eta);
    event ProposalExecuted(uint256 indexed proposalId, uint256 eta);
    event ProposalCanceled(uint256 indexed proposalId);

    constructor() {
        timelockDelays[ProposalType.HighConviction] = 2 days;
        timelockDelays[ProposalType.Experimental] = 1 days;
        timelockDelays[ProposalType.Operational] = 6 hours;
    }

    /// @notice Queue a proposal for execution
    /// @param proposalId The proposal ID
    /// @param proposalType The proposal type
    function _queueProposal(uint256 proposalId, ProposalType proposalType) internal {
        require(!isQueued[proposalId], "TimeLock: proposal already queued");

        uint256 delay = timelockDelays[proposalType];
        uint256 eta = block.timestamp + delay;

        queuedProposals[proposalId] = QueuedProposal({
            proposalId: proposalId,
            eta: eta,
            executed: false,
            canceled: false
        });

        isQueued[proposalId] = true;

        emit ProposalQueued(proposalId, eta);
    }

    /// @notice Execute a queued proposal
    /// @param proposalId The proposal ID
    /// @return Whether execution was successful
    function _executeProposal(uint256 proposalId) internal returns (bool) {
        require(isQueued[proposalId], "TimeLock: proposal not queued");

        QueuedProposal storage proposal = queuedProposals[proposalId];
        require(!proposal.executed, "TimeLock: proposal already executed");
        require(!proposal.canceled, "TimeLock: proposal was canceled");
        require(block.timestamp >= proposal.eta, "TimeLock: timelock not satisfied");

        proposal.executed = true;
        emit ProposalExecuted(proposalId, proposal.eta);

        return true;
    }

    /// @notice Cancel a queued proposal
    /// @param proposalId The proposal ID
    function _cancelProposal(uint256 proposalId) internal {
        require(isQueued[proposalId], "TimeLock: proposal not queued");

        QueuedProposal storage proposal = queuedProposals[proposalId];
        require(!proposal.executed, "TimeLock: cannot cancel executed proposal");

        proposal.canceled = true;
        emit ProposalCanceled(proposalId);
    }

    /// @notice Get queued proposal info
    /// @param proposalId The proposal ID
    /// @return The queued proposal details
    function getQueuedProposal(uint256 proposalId)
        external
        view
        returns (QueuedProposal memory)
    {
        return queuedProposals[proposalId];
    }

    /// @notice Get timelock delay for a proposal type
    /// @param proposalType The proposal type
    /// @return The timelock delay in seconds
    function getTimelockDelay(ProposalType proposalType) external view returns (uint256) {
        return timelockDelays[proposalType];
    }

    /// @notice Set timelock delay for a proposal type
    /// @param proposalType The proposal type
    /// @param delay The new delay in seconds
    function _setTimelockDelay(ProposalType proposalType, uint256 delay) internal {
        require(delay >= MIN_TIMELOCK, "TimeLock: delay too short");
        require(delay <= MAX_TIMELOCK, "TimeLock: delay too long");
        timelockDelays[proposalType] = delay;
    }
}
