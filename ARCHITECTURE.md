# CryptoVentures DAO Governance - Architecture Documentation

## System Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                  CryptoVenturesGovernance                       │
│  (Main Orchestrator - Implements Voting, TimeLock, Treasury)    │
└─────────────────────────────────────────────────────────────────┘
            │                      │                      │
            ▼                      ▼                      ▼
    ┌──────────────┐      ┌──────────────┐      ┌──────────────┐
    │  Voting.sol  │      │ TimeLock.sol │      │Treasury.sol  │
    │              │      │              │      │              │
    │• Stake       │      │• Queueing    │      │• Balances    │
    │• Delegation  │      │• ETAs        │      │• Categories  │
    │• Votes       │      │• Execution   │      │• Limits      │
    └──────────────┘      └──────────────┘      └──────────────┘
            │                      │                      │
            └──────────────────────┼──────────────────────┘
                                   │
                    ┌──────────────┼──────────────┐
                    ▼              ▼              ▼
            ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
            │AccessControl │ │  IGovernance │ │ Events Emit  │
            │              │ │              │ │              │
            │• Roles       │ │• Interfaces  │ │• ProposalEv  │
            │• Permissions │ │• Type Defs   │ │• VoteEv      │
            └──────────────┘ └──────────────┘ └──────────────┘
```

## Core Component Details

### 1. Main Governance Contract

**File**: `contracts/governance/CryptoVenturesGovernance.sol`

**Responsibilities**:
- Aggregate all governance functionality
- Manage proposal creation and lifecycle
- Vote casting and counting
- Parameter configuration
- Role-based access control
- Event emission

**Key Data Structures**:

```solidity
struct Proposal {
    uint256 id;                              // Unique identifier
    address proposer;                        // Creator address
    uint256 startBlock;                      // Voting start
    uint256 endBlock;                        // Voting end
    uint256 forVotes;                        // For vote count
    uint256 againstVotes;                    // Against vote count
    uint256 abstainVotes;                    // Abstain vote count
    uint256 amount;                          // Transfer amount
    address recipient;                       // Fund recipient
    string description;                      // Proposal text
    ProposalType proposalType;               // Category type
    bool canceled;                           // Cancellation flag
    bool executed;                           // Execution flag
    uint256 eta;                             // Execution time
    mapping(address => bool) hasVoted;       // Vote tracking
    mapping(address => uint8) votes;         // Vote details
}

enum ProposalType {
    HighConviction,     // Major investments (66% threshold)
    Experimental,       // Experiments (50% threshold)
    Operational         // Operations (50% threshold)
}

enum ProposalState {
    Pending,            // Waiting to vote
    Active,             // Voting open
    Defeated,           // Failed/quorum
    Succeeded,          // Passed voting
    Queued,             // Waiting execution
    Expired,            // Never executed
    Executed,           // Completed
    Canceled            // Guardian stopped
}
```

### 2. Voting Module

**File**: `contracts/governance/Voting.sol`

**Responsibilities**:
- Track member stakes (voting power)
- Manage vote casting
- Handle delegation
- Calculate voting power
- Enforce single-vote constraint

**Key Data Structures**:

```solidity
struct Member {
    uint256 stake;              // ETH deposited
    uint256 delegatedTo;        // Placeholder (unused)
    bool hasVoted;              // Placeholder (unused)
}

struct ProposalVote {
    uint256 forVotes;           // For vote sum
    uint256 againstVotes;       // Against vote sum
    uint256 abstainVotes;       // Abstain vote sum
    mapping(address => bool) hasVoted;     // Per-voter tracking
    mapping(address => uint8) votes;       // Vote choice
}
```

**Key Functions**:
- `getVotingPower(address)` - Query member's voting strength
- `getTotalVotingPower()` - Total voting power in system
- `hasVoted(address, uint256)` - Check if member voted
- `_delegateVotingPower(address, address)` - Internal delegation
- `_revokeDelegation(address)` - Remove delegation
- `_castVote(address, uint256, uint8)` - Internal vote casting
- `_updateStake(address, uint256)` - Modify member stake

**Voting Power Mechanics**:
- Linear voting power proportional to stake
- Vote weight = Member's ETH stake in wei
- No decay or diminishing returns
- Immediate availability upon deposit

### 3. TimeLock Module

**File**: `contracts/governance/TimeLock.sol`

**Responsibilities**:
- Queue approved proposals
- Enforce execution delays
- Track execution eligibility
- Allow emergency cancellation
- Manage per-type delays

**Key Data Structures**:

```solidity
struct QueuedProposal {
    uint256 proposalId;         // Which proposal
    uint256 eta;                // Execution time
    bool executed;              // Already executed?
    bool canceled;              // Was canceled?
}

enum ProposalType {
    HighConviction,             // 2 day delay
    Experimental,               // 1 day delay
    Operational                 // 6 hour delay
}
```

**Delay Constants**:
```solidity
MIN_TIMELOCK = 2;              // Minimum ~12 seconds
MAX_TIMELOCK = 30 days;        // Maximum delay allowed

timelockDelays[HighConviction] = 2 days;
timelockDelays[Experimental] = 1 day;
timelockDelays[Operational] = 6 hours;
```

**Key Functions**:
- `_queueProposal(uint256, ProposalType)` - Queue for execution
- `_executeProposal(uint256)` - Execute after delay
- `_cancelProposal(uint256)` - Emergency cancellation
- `_setTimelockDelay(ProposalType, uint256)` - Configure delays
- `getTimelockDelay(ProposalType)` - Query delay

**Security Properties**:
- No execution before ETA
- Immutable once queued
- Cancellable before execution
- Different delays by risk level

### 4. Treasury Module

**File**: `contracts/treasury/Treasury.sol`

**Responsibilities**:
- Manage fund categories
- Track per-category balances
- Enforce category limits
- Safe fund transfers
- Prevent over-allocation

**Key Data Structures**:

```solidity
enum FundCategory {
    HighConviction,             // Max 1000 ETH
    Experimental,               // Max 500 ETH
    Operational                 // Max 200 ETH
}

mapping(FundCategory => uint256) public balances;
mapping(FundCategory => uint256) public maxLimits;
uint256 public totalBalance;    // Sum of all categories
```

**Key Functions**:
- `getBalance(FundCategory)` - Query category balance
- `getTotalBalance()` - Total treasury size
- `getMaxLimit(FundCategory)` - Category limit
- `_withdraw(address, uint256, FundCategory)` - Transfer funds
- `_deposit(FundCategory, uint256)` - Add funds
- `_setMaxLimit(FundCategory, uint256)` - Update limit
- `_transferBetweenCategories(FundCategory, FundCategory, uint256)` - Rebalance

**Safety Measures**:
- Balance checks before withdrawal
- Limit checks before deposit
- Safe ETH transfer pattern
- Category isolation

### 5. Access Control Module

**File**: `contracts/access/AccessControl.sol`

**Responsibilities**:
- Manage role assignments
- Enforce permissions
- Support multiple roles
- Track role membership

**Role Definitions**:
```solidity
bytes32 constant PROPOSER_ROLE = keccak256("PROPOSER_ROLE");
bytes32 constant EXECUTOR_ROLE = keccak256("EXECUTOR_ROLE");
bytes32 constant GUARDIAN_ROLE = keccak256("GUARDIAN_ROLE");
bytes32 constant TIMELOCK_ROLE = keccak256("TIMELOCK_ROLE");
```

**Key Functions**:
- `grantRole(bytes32, address)` - Add role to member
- `revokeRole(bytes32, address)` - Remove role from member
- `hasRole(bytes32, address)` - Check membership
- `_grantRole(bytes32, address)` - Internal grant
- `_revokeRole(bytes32, address)` - Internal revoke

**Permission Model**:
```
┌─────────────────────────────────────────┐
│         Deployed by (Owner)             │
│    Has All Initial Roles                │
└──────────┬────────────────────────────┬─┘
           │                            │
    Grants Roles to:          Can Grant/Revoke:
           │                            │
    ┌──────▼──────┐            ┌───────▼────────┐
    │ Proposer    │            │ Guardian       │
    │ Executor    │ ◄──────────┤ (Any Role)     │
    │ Guardian    │            └────────────────┘
    └─────────────┘
```

## Proposal Lifecycle Flow

### Complete State Transition Diagram

```
                        ┌─────────────────────────┐
                        │      Creation           │
                        │  (User calls            │
                        │   createProposal)       │
                        └────────┬────────────────┘
                                 │
                                 ▼
                        ┌─────────────────────────┐
                        │   Pending               │
                        │  (Voting delay blocks)  │
                        └────────┬────────────────┘
                                 │
                    (votingDelay blocks pass)
                                 │
                                 ▼
                        ┌─────────────────────────┐
                        │   Active                │
                        │ (Members voting)        │
                        │ (votingPeriod blocks)   │
                        └────────┬────────────────┘
                                 │
                    (votingPeriod blocks end)
                                 │
                  ┌──────────────┴──────────────┐
                  │                             │
              Meets Approval          Fails Approval
              & Quorum                & Quorum
                  │                             │
                  ▼                             ▼
        ┌──────────────────┐        ┌──────────────────┐
        │   Succeeded      │        │    Defeated      │
        │ (Ready to queue) │        │ (Voting failed)  │
        └────────┬─────────┘        └──────────────────┘
                 │
        User calls queueProposal
                 │
                 ▼
        ┌──────────────────┐
        │    Queued        │
        │ (Timelock delay) │
        └────────┬─────────┘
                 │
     (timelock delay passes)
                 │
                 ▼
        ┌──────────────────┐
        │   Executable     │
        │ (Ready to exec)  │
        └────────┬─────────┘
                 │
        User calls executeProposal
                 │
                 ▼
        ┌──────────────────┐
        │    Executed      │
        │ (Funds sent)     │
        └──────────────────┘

Cancellation possible at any time:
    ┌─────────────────────────────┐
    │  Guardian calls             │
    │  cancelProposal()           │
    └──────────┬──────────────────┘
               │
               ▼
    ┌──────────────────┐
    │    Canceled      │
    │ (Emergency stop) │
    └──────────────────┘
```

### State Transition Logic

**From Pending to Active**:
```
Condition: block.number >= proposal.startBlock
           && block.number <= proposal.endBlock
Action: None (automatic upon block advancement)
```

**From Active to Result**:
```
Condition: block.number > proposal.endBlock
           (voting period ended)
Calculation:
  totalVotes = forVotes + againstVotes + abstainVotes
  requiredQuorum = (totalStake * quorumPercentage) / 100
  requiredApproval = (forVotes * 100) / totalVotes
  
Result:
  IF totalVotes >= requiredQuorum AND 
     requiredApproval >= approvalThreshold
    THEN State = Succeeded
  ELSE State = Defeated
```

**From Succeeded to Queued**:
```
Condition: User calls queueProposal()
           && proposal.state == Succeeded
           && caller has PROPOSER_ROLE
Action:
  1. Calculate ETA = block.timestamp + timelockDelay[type]
  2. Store in QueuedProposal
  3. Mark isQueued[proposalId] = true
  4. Emit ProposalQueued event
```

**From Queued to Executed**:
```
Condition: User calls executeProposal()
           && isQueued[proposalId] == true
           && !queuedProposal.executed == true
           && !queuedProposal.canceled == true
           && block.timestamp >= queuedProposal.eta
           && caller has EXECUTOR_ROLE
Action:
  1. Mark queuedProposal.executed = true
  2. Withdraw from treasury[category]
  3. Transfer funds to recipient
  4. Mark proposal.executed = true
  5. Emit ProposalExecuted event
```

## Data Flow Diagrams

### Deposit and Voting Flow

```
User with ETH
      │
      ├─→ depositETH()
      │   (transfer ETH to contract)
      │
      ▼
┌─────────────────┐
│   Member        │
│  (stake updated)│ ──→ Voting Power = Stake
└─────────────────┘
      │
      └─→ (can now vote, delegate, propose)
```

### Voting Flow

```
Active Proposal
      │
      ├─→ castVote(proposalId, support)
      │
      ▼
┌────────────────────────────────┐
│  Retrieve voter stake          │
│  Mark hasVoted[voter] = true   │
│  Update vote count:            │
│    if (support == 1) forVotes++│
│    if (support == 2) againstVotes++
│    if (support == 3) abstainVotes++
└────────────────────────────────┘
      │
      ▼
  Emit VoteCast(voter, proposalId, support, weight)
```

### Delegation Flow

```
Member A
      │
      ├─→ delegateVoting(Member B address)
      │
      ▼
┌─────────────────────────────┐
│  Store delegation mapping:  │
│  delegatedTo[A] = B         │
│  delegations[A][B] = true   │
└─────────────────────────────┘
      │
      ▼
  Member B now represents Member A
  (Representational only in current design)
```

### Execution Flow

```
Succeeded Proposal
      │
      ├─→ queueProposal(proposalId)
      │
      ▼
┌──────────────────────────────────┐
│  Queue for execution             │
│  ETA = now + timelockDelay       │
│  Wait for ETA to pass            │
└──────────────────────────────────┘
      │
      ├─→ executeProposal(proposalId)
      │   (when block.timestamp >= ETA)
      │
      ▼
┌──────────────────────────────────┐
│  Withdraw funds from Treasury    │
│  Transfer to recipient address   │
│  Mark proposal.executed = true   │
│  Emit ProposalExecuted event     │
└──────────────────────────────────┘
      │
      ▼
  Proposal Complete
```

## Voting Power Calculation

### Current Implementation (Linear)

```
votingPower = memberStake
```

Where `memberStake` is the exact ETH amount deposited.

**Characteristics**:
- Simple and transparent
- No delegation power multiplication
- Immediate availability
- Prevents massive whale dominance through approval requirements

### Alternative: Quadratic Voting (Not Implemented)

```
votingPower = sqrt(memberStake)
```

**Would Provide**:
- Stronger whale prevention
- Square root scaling reduces whale influence
- More fair small investor representation

### Current Whale Prevention Mechanisms

1. **Quorum Requirements**:
   - HC: 40% participation required
   - Exp: 20% participation required  
   - Op: 10% participation required

2. **Approval Thresholds**:
   - HC: 66% approval (super-majority)
   - Exp/Op: 50% approval (simple majority)

3. **Vote Distribution**:
   ```
   Required = 66% of quorum
   
   If whale has 51%:
     - 40% quorum × 66% = 26.4% absolute support needed
     - Whale with 51% can force approval if 26.4% votes for
     - But needs 40% total participation
     - If total 50% vote and whale votes for: 25.5% of total
     - This is < 40% quorum, so defeated
   ```

4. **Time-Locked Delays**:
   - Allow community to respond to whale proposals
   - Can gather counter-proposals
   - Guardian can veto malicious proposals

## Role-Based Access Matrix

| Action | Proposer | Executor | Guardian | Owner |
|--------|----------|----------|----------|-------|
| Create Proposal | ✓ | - | - | ✓ |
| Vote | All | All | All | All |
| Queue Proposal | ✓ | - | - | ✓ |
| Execute Proposal | - | ✓ | - | ✓ |
| Cancel Proposal | - | - | ✓ | ✓ |
| Delegate Voting | All | All | All | All |
| Set Parameters | - | - | ✓ | ✓ |
| Grant Roles | - | - | ✓ | ✓ |
| Revoke Roles | - | - | ✓ | ✓ |

## Treasury Fund Flow

```
                     ┌──────────────────┐
                     │  Total Treasury  │
                     │  (Total Balance) │
                     └────────┬─────────┘
                              │
                ┌─────────────┼─────────────┐
                │             │             │
                ▼             ▼             ▼
        ┌────────────┐  ┌────────────┐  ┌────────────┐
        │     HC     │  │    EXP     │  │     OP     │
        │  Category  │  │  Category  │  │  Category  │
        │            │  │            │  │            │
        │ Max: 1000  │  │ Max: 500   │  │ Max: 200   │
        │ Balance: ? │  │ Balance: ? │  │ Balance: ? │
        └──────┬─────┘  └──────┬─────┘  └──────┬─────┘
               │               │               │
        HC Proposals    Exp Proposals    Op Proposals
        (66% voting)    (50% voting)    (50% voting)
```

## Parameter Configuration

### Voting Parameters

```solidity
votingDelay = 1 block
votingPeriod = 50 blocks
proposalThreshold = 1 ETH

// Configurable by Guardian via:
setVotingParameters(delay, period)
setProposalThreshold(threshold)
```

### Proposal Type Parameters

```solidity
// High-Conviction
quorumPercentages[HC] = 40%
approvalThresholds[HC] = 66%
timelockDelays[HC] = 2 days

// Experimental
quorumPercentages[EXP] = 20%
approvalThresholds[EXP] = 50%
timelockDelays[EXP] = 1 day

// Operational
quorumPercentages[OP] = 10%
approvalThresholds[OP] = 50%
timelockDelays[OP] = 6 hours

// Configurable by Guardian via:
setQuorumPercentage(type, percentage)
setApprovalThreshold(type, percentage)
setTimelockDelay(type, delay)
```

### Treasury Parameters

```solidity
maxLimits[HC] = 1000 ETH
maxLimits[EXP] = 500 ETH
maxLimits[OP] = 200 ETH

// Configurable at deployment time
// (Can be extended with setter functions)
```

## Event Emission Strategy

### Purpose
- Enable off-chain indexing and filtering
- Support real-time UI updates
- Provide audit trail
- Allow external monitoring

### Events Structure

```solidity
event ProposalCreated(
    uint256 indexed proposalId,      // Filterable
    address indexed proposer,         // Filterable
    address indexed recipient,        // Filterable
    uint256 amount,                   // Non-indexed
    string description,               // Non-indexed
    ProposalType proposalType,       // Non-indexed
    uint256 startBlock,              // Non-indexed
    uint256 endBlock                 // Non-indexed
);

event VoteCast(
    address indexed voter,            // Filterable
    uint256 indexed proposalId,      // Filterable
    uint8 support,                   // Non-indexed
    uint256 weight                   // Non-indexed
);

event DelegationChanged(
    address indexed delegator,        // Filterable
    address indexed delegate          // Filterable
);

event ProposalQueued(
    uint256 indexed proposalId,      // Filterable
    uint256 eta                      // Non-indexed
);

event ProposalCanceled(
    uint256 indexed proposalId       // Filterable
);

event MemberDeposited(
    address indexed member,           // Filterable
    uint256 amount,                  // Non-indexed
    uint256 newStake                 // Non-indexed
);
```

## Error Handling Strategy

### Input Validation Errors
```solidity
"Governance: invalid recipient"
"Governance: amount must be greater than 0"
"Governance: invalid vote"
```

### Permission Errors
```solidity
"AccessControl: insufficient permissions"
```

### State Errors
```solidity
"Governance: already voted"
"Governance: voting not started"
"Governance: voting ended"
"Governance: proposal not queued"
"TimeLock: timelock not satisfied"
"Treasury: insufficient balance"
```

## Scalability Considerations

### Current Capacity (Gas & Storage)
- Members: 100-500 (reasonable)
- Proposals: Unlimited (storage grows)
- Votes: Linear with members per proposal
- Delegations: 1 per member

### Bottlenecks for Large Scale
1. **Vote Counting**: O(1) since votes stored separately
2. **Delegation Chains**: Not supported (flat model)
3. **Proposal Enumeration**: O(n) to iterate all proposals
4. **State Queries**: O(1) for individual proposal state

### Optimization Opportunities
1. **Batch Voting**: Process multiple votes in one transaction
2. **Off-Chain Voting**: Use snapshots for voting, verify on-chain
3. **Delegation Aggregation**: Calculate effective voting power off-chain
4. **Proposal Pagination**: Limit returned proposals per query
5. **Checkpoints**: Store voting power snapshots at block intervals

## Security Model

### Threat Model

**External Attacks**:
- Front-running votes ← Mitigated by immutable votes
- Double voting ← Mitigated by per-voter tracking
- Reentrancy ← Mitigated by checks-effects pattern

**Governance Attacks**:
- Whale dominance ← Mitigated by quorum + threshold
- Spam proposals ← Mitigated by stake requirement
- Flash loan voting ← Mitigated by block-based voting
- Proposal censorship ← Mitigated by Guardian only

**Execution Risks**:
- Immediate execution ← Mitigated by timelock
- Unauthorized execution ← Mitigated by EXECUTOR_ROLE
- Failed transfers ← Mitigated by safe call pattern
- Fund loss ← Mitigated by insufficient balance checks

### Defense Mechanisms

1. **Separation of Powers**:
   - Proposer ≠ Executor
   - Guardian separate from both
   - No single role can push through decision

2. **Time-Based Delays**:
   - Voting period enforced
   - Timelock before execution
   - Allows community response time

3. **Quorum Requirements**:
   - Minimum participation enforced
   - Different by proposal type
   - Prevents low-participation attacks

4. **Approval Thresholds**:
   - High-Conviction needs 66% (super-majority)
   - Prevents bare-majority tyranny
   - Proportional to risk level

5. **Emergency Functions**:
   - Guardian can cancel proposals
   - Allows halt of malicious execution
   - Does not require vote

## Extension Points

### Adding New Proposal Types

```solidity
enum ProposalType {
    HighConviction,
    Experimental,
    Operational,
    EmergencyFund        // New type
}

// Set parameters
quorumPercentages[EmergencyFund] = 25%;
approvalThresholds[EmergencyFund] = 75%;
timelockDelays[EmergencyFund] = 1 hour;
```

### Adding New Treasury Categories

```solidity
enum FundCategory {
    HighConviction,
    Experimental,
    Operational,
    Reserve             // New category
}

maxLimits[Reserve] = 500 ETH;
```

### Custom Voting Rules

Extend Voting.sol to implement:
- Quadratic voting
- Vote escrow (ve) tokens
- Conviction voting
- Liquid democracy

### Custom Execution Logic

Extend executeProposal to support:
- Multi-recipient transfers
- Function calls (through timelock)
- Token distributions
- Contract upgrades

---

**This architecture balances security, transparency, and governance effectiveness while remaining extensible for future enhancements.**
