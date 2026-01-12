// SPDX-License-Identifier: MIT
pragma solidity 0.8.23;

/// @title Voting
/// @notice Manages voting with weighted voting power and delegation
contract Voting {
    struct Member {
        uint256 stake;
        uint256 delegatedTo;
        bool hasVoted;
    }

    struct ProposalVote {
        uint256 forVotes;
        uint256 againstVotes;
        uint256 abstainVotes;
        mapping(address => bool) hasVoted;
        mapping(address => uint8) votes; // 1=for, 2=against, 3=abstain
    }

    mapping(address => Member) public members;
    mapping(address => mapping(uint256 => bool)) public delegations;
    mapping(uint256 => ProposalVote) public proposalVotes;
    mapping(address => address) public delegatedTo;

    uint256 public totalStake;
    uint256 public constant PRECISION = 1e18;

    event StakeChanged(address indexed member, uint256 newStake);
    event VoteCast(address indexed voter, uint256 indexed proposalId, uint8 vote, uint256 weight);
    event DelegationChanged(address indexed delegator, address indexed delegate);
    event DelegationRevoked(address indexed delegator);

    /// @notice Get voting power of a member
    /// @param member The member address
    /// @return The voting power
    function getVotingPower(address member) public view returns (uint256) {
        return members[member].stake;
    }

    /// @notice Get total voting power in system
    /// @return The total voting power
    function getTotalVotingPower() public view returns (uint256) {
        return totalStake;
    }

    /// @notice Check if member has voted on proposal
    /// @param member The member address
    /// @param proposalId The proposal ID
    /// @return Whether the member has voted
    function hasVoted(address member, uint256 proposalId) public view returns (bool) {
        return proposalVotes[proposalId].hasVoted[member];
    }

    /// @notice Get member's vote on a proposal
    /// @param member The member address
    /// @param proposalId The proposal ID
    /// @return The vote (1=for, 2=against, 3=abstain, 0=no vote)
    function getMemberVote(address member, uint256 proposalId) external view returns (uint8) {
        return proposalVotes[proposalId].votes[member];
    }

    /// @notice Get votes on a proposal
    /// @param proposalId The proposal ID
    /// @return forVotes Votes in favor
    /// @return againstVotes Votes against
    /// @return abstainVotes Abstain votes
    function getProposalVotes(uint256 proposalId)
        external
        view
        returns (
            uint256 forVotes,
            uint256 againstVotes,
            uint256 abstainVotes
        )
    {
        return (
            proposalVotes[proposalId].forVotes,
            proposalVotes[proposalId].againstVotes,
            proposalVotes[proposalId].abstainVotes
        );
    }

    /// @notice Delegate voting power to another member
    /// @param delegate The delegate address
    function _delegateVotingPower(address delegator, address delegate) internal {
        require(delegator != address(0), "Voting: invalid delegator");
        require(delegate != address(0), "Voting: invalid delegate");
        require(delegator != delegate, "Voting: cannot delegate to self");
        require(members[delegator].stake > 0, "Voting: delegator has no stake");

        delegatedTo[delegator] = delegate;
        delegations[delegator][uint256(uint160(delegate))] = true;

        emit DelegationChanged(delegator, delegate);
    }

    /// @notice Revoke delegation
    function _revokeDelegation(address delegator) internal {
        address previousDelegate = delegatedTo[delegator];
        if (previousDelegate != address(0)) {
            delegatedTo[delegator] = address(0);
            delegations[delegator][uint256(uint160(previousDelegate))] = false;
            emit DelegationRevoked(delegator);
        }
    }

    /// @notice Internal function to cast a vote
    /// @param voter The voter address
    /// @param proposalId The proposal ID
    /// @param support The vote (1=for, 2=against, 3=abstain)
    function _castVote(
        address voter,
        uint256 proposalId,
        uint8 support
    ) internal {
        require(voter != address(0), "Voting: invalid voter");
        require(support >= 1 && support <= 3, "Voting: invalid vote");
        require(!proposalVotes[proposalId].hasVoted[voter], "Voting: already voted");
        require(members[voter].stake > 0, "Voting: no voting power");

        uint256 votingPower = members[voter].stake;
        proposalVotes[proposalId].hasVoted[voter] = true;
        proposalVotes[proposalId].votes[voter] = support;

        if (support == 1) {
            proposalVotes[proposalId].forVotes += votingPower;
        } else if (support == 2) {
            proposalVotes[proposalId].againstVotes += votingPower;
        } else {
            proposalVotes[proposalId].abstainVotes += votingPower;
        }

        emit VoteCast(voter, proposalId, support, votingPower);
    }

    /// @notice Internal function to update member stake
    /// @param member The member address
    /// @param newStake The new stake amount
    function _updateStake(address member, uint256 newStake) internal {
        require(member != address(0), "Voting: invalid member");

        uint256 oldStake = members[member].stake;
        members[member].stake = newStake;

        if (newStake > oldStake) {
            totalStake += (newStake - oldStake);
        } else if (newStake < oldStake) {
            totalStake -= (oldStake - newStake);
        }

        emit StakeChanged(member, newStake);
    }

    /// @notice Get effective voting power including delegated power
    /// @param member The member address
    /// @return The effective voting power
    function _getEffectiveVotingPower(address member) internal view returns (uint256) {
        uint256 power = members[member].stake;

        // Add delegated voting power from others
        // This would require iterating through delegations which is expensive
        // In practice, delegates should check votes array

        return power;
    }
}
