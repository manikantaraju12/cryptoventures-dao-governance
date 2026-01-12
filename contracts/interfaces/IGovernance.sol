// SPDX-License-Identifier: MIT
pragma solidity 0.8.23;

/// @title IGovernanceToken
/// @notice Interface for governance token with stake tracking
interface IGovernanceToken {
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
}

/// @title IProposal
/// @notice Interface for proposal management
interface IProposal {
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

    function getProposalState(uint256 proposalId) external view returns (ProposalState);
    function getProposalVotes(uint256 proposalId) external view returns (uint256 forVotes, uint256 againstVotes, uint256 abstainVotes);
}

/// @title ITimeLock
/// @notice Interface for timelock functionality
interface ITimeLock {
    function queueProposal(uint256 proposalId) external;
    function executeProposal(uint256 proposalId) external;
    function cancelProposal(uint256 proposalId) external;
}

/// @title ITreasury
/// @notice Interface for treasury management
interface ITreasury {
    enum FundCategory {
        HighConviction,
        Experimental,
        Operational
    }

    function getBalance(FundCategory category) external view returns (uint256);
    function getTotalBalance() external view returns (uint256);
}
