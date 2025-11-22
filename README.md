# ProcureDAO

A decentralized procurement governance smart contract built on the Stacks blockchain, enabling transparent supplier evaluation, competitive bidding, and multi-signature contract award decisions.

## Overview

ProcureDAO is a Clarity smart contract that revolutionizes procurement processes through blockchain-based transparency and decentralized governance. The system manages the complete procurement lifecycle from request creation to contract award, incorporating reputation-based supplier qualification, transparent bidding mechanisms, and multi-signature approval workflows.

## Features

### Transparent Bidding System
- Open procurement request creation with budget and deadline parameters
- Competitive bidding process with proposal submissions
- Reputation-gated participation ensuring qualified suppliers
- Public bid tracking and evaluation scores

### Supplier Reputation Management
- On-chain reputation scoring (0-100 scale)
- Historical performance tracking (completed contracts and total value delivered)
- Configurable minimum reputation requirements for bid eligibility
- Reputation updates by authorized governance members

### Multi-Signature Governance
- Configurable approval thresholds for contract awards
- Authorized approver management system
- Transparent approval tracking with timestamps
- Decentralized decision-making for high-value procurements

### Comprehensive Bid Evaluation
- Dual scoring system: technical (60%) and financial (40%) weighting
- Evaluation restricted to procurement creators and authorized approvers
- Transparent scoring with on-chain audit trail
- Support for objective contract award decisions

### Procurement Lifecycle Management
- Five distinct status states: Open, Bidding, Evaluation, Awarded, Cancelled
- Deadline enforcement for bid submissions
- Status transition controls with authorization checks
- Procurement cancellation safeguards

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Version**: 1.0.0

### Contract Architecture

#### Data Structures

**Procurements**
```clarity
{
    title: (string-ascii 100),
    description: (string-ascii 500),
    budget: uint,
    creator: principal,
    status: uint,
    created-at: uint,
    deadline: uint,
    winning-bid: (optional uint),
    required-approvals: uint
}
```

**Bids**
```clarity
{
    amount: uint,
    proposal: (string-ascii 500),
    submitted-at: uint,
    technical-score: uint,
    financial-score: uint
}
```

**Supplier Reputation**
```clarity
{
    score: uint,
    completed-contracts: uint,
    total-value-delivered: uint,
    last-updated: uint
}
```

#### Status Constants
- `STATUS-OPEN` (1): Procurement accepting bids
- `STATUS-BIDDING` (2): Active bidding phase
- `STATUS-EVALUATION` (3): Bids under evaluation
- `STATUS-AWARDED` (4): Contract awarded
- `STATUS-CANCELLED` (5): Procurement cancelled

#### Configuration Parameters
- **Approval Threshold**: Default 2 approvals required
- **Minimum Reputation**: Default 50 (configurable)
- **Score Weighting**: Technical 60%, Financial 40%

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| 101 | ERR-PROCUREMENT-NOT-FOUND | Procurement ID does not exist |
| 102 | ERR-INVALID-STATUS | Invalid status transition |
| 103 | ERR-BID-ALREADY-EXISTS | Supplier has already submitted bid |
| 104 | ERR-BID-NOT-FOUND | Bid does not exist |
| 105 | ERR-PROCUREMENT-CLOSED | Procurement not accepting bids |
| 106 | ERR-INVALID-AMOUNT | Invalid amount parameter |
| 107 | ERR-ALREADY-APPROVED | Approver has already approved |
| 108 | ERR-NOT-ENOUGH-APPROVALS | Insufficient approvals for action |
| 109 | ERR-SUPPLIER-NOT-FOUND | Supplier not registered |
| 110 | ERR-INVALID-REPUTATION | Invalid reputation score |
| 111 | ERR-BELOW-MIN-REPUTATION | Supplier reputation below threshold |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProcureDAO
```

2. Navigate to the contract directory:
```bash
cd ProcureDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Supplier Registration

Suppliers must register before participating in procurement:

```clarity
(contract-call? .ProcureDAO register-supplier)
```

This initializes the supplier with a default reputation score of 100.

### Creating a Procurement Request

Organization creates a new procurement opportunity:

```clarity
(contract-call? .ProcureDAO create-procurement
    "Cloud Infrastructure Services"
    "Seeking cloud hosting provider for 12-month contract with 99.9% uptime SLA"
    u1000000  ;; Budget in microstacks
    u52560    ;; Deadline in blocks (approximately 1 year)
)
```

Returns the procurement ID for reference.

### Submitting a Bid

Registered suppliers submit competitive bids:

```clarity
(contract-call? .ProcureDAO submit-bid
    u1  ;; procurement-id
    u850000  ;; Bid amount
    "Comprehensive cloud solution with redundant infrastructure, 24/7 support, and disaster recovery"
)
```

Requirements:
- Supplier must be registered
- Reputation score >= minimum threshold (default 50)
- Procurement status must be OPEN
- Current block height < deadline
- Bid amount must be <= budget

### Evaluating Bids

Authorized evaluators score bids on technical and financial criteria:

```clarity
(contract-call? .ProcureDAO evaluate-bid
    u1  ;; procurement-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; bidder
    u85  ;; Technical score (0-100)
    u90  ;; Financial score (0-100)
)
```

Total score calculated as: (technical * 0.6) + (financial * 0.4)

### Multi-Signature Approval

Authorized approvers vote on contract awards:

```clarity
;; First, update procurement status to evaluation
(contract-call? .ProcureDAO update-procurement-status u1 u3)

;; Approvers vote
(contract-call? .ProcureDAO approve-award
    u1  ;; procurement-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; winning-bidder
)
```

### Awarding Contract

After sufficient approvals, creator finalizes the award:

```clarity
(contract-call? .ProcureDAO award-contract
    u1  ;; procurement-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; winning-bidder
)
```

### Updating Supplier Reputation

Authorized approvers update supplier reputation after contract completion:

```clarity
(contract-call? .ProcureDAO update-supplier-reputation
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; supplier
    u95  ;; New reputation score
    u850000  ;; Contract value delivered
    true  ;; Contract completed successfully
)
```

### Reading Contract State

Query procurement details:

```clarity
(contract-call? .ProcureDAO get-procurement u1)
```

Check supplier reputation:

```clarity
(contract-call? .ProcureDAO get-supplier-reputation 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

View bid information:

```clarity
(contract-call? .ProcureDAO get-bid u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Get bid count for procurement:

```clarity
(contract-call? .ProcureDAO get-procurement-bid-count u1)
```

## Contract Functions Documentation

### Public Functions

#### Supplier Management

**register-supplier**
```clarity
(define-public (register-supplier))
```
Registers a new supplier with initial reputation score of 100.
- **Authorization**: Any principal
- **Returns**: `(ok true)` on success, `(ok false)` if already registered

#### Governance Configuration

**set-authorized-approver**
```clarity
(define-public (set-authorized-approver (approver principal) (authorized bool)))
```
Adds or removes an authorized approver.
- **Authorization**: Contract owner only
- **Parameters**:
  - `approver`: Principal to authorize/deauthorize
  - `authorized`: true to authorize, false to revoke
- **Returns**: `(ok true)`

**set-approval-threshold**
```clarity
(define-public (set-approval-threshold (new-threshold uint)))
```
Updates the required number of approvals for contract awards.
- **Authorization**: Contract owner only
- **Parameters**: `new-threshold`: New approval count requirement
- **Returns**: `(ok true)`

**set-min-reputation**
```clarity
(define-public (set-min-reputation (new-min uint)))
```
Sets minimum reputation score required to submit bids.
- **Authorization**: Contract owner only
- **Parameters**: `new-min`: New minimum score (0-100)
- **Returns**: `(ok true)`

#### Procurement Lifecycle

**create-procurement**
```clarity
(define-public (create-procurement
    (title (string-ascii 100))
    (description (string-ascii 500))
    (budget uint)
    (deadline uint)))
```
Creates a new procurement request.
- **Authorization**: Any principal
- **Parameters**:
  - `title`: Procurement title (max 100 chars)
  - `description`: Detailed description (max 500 chars)
  - `budget`: Maximum budget in microstacks
  - `deadline`: Block height deadline
- **Returns**: Procurement ID

**submit-bid**
```clarity
(define-public (submit-bid
    (procurement-id uint)
    (amount uint)
    (proposal (string-ascii 500))))
```
Submits a bid for an open procurement.
- **Authorization**: Registered suppliers with sufficient reputation
- **Validation**:
  - Procurement must be OPEN
  - Current block < deadline
  - Amount > 0 and <= budget
  - No existing bid from supplier
  - Supplier reputation >= minimum
- **Returns**: `(ok true)`

**evaluate-bid**
```clarity
(define-public (evaluate-bid
    (procurement-id uint)
    (bidder principal)
    (technical-score uint)
    (financial-score uint)))
```
Evaluates a submitted bid with technical and financial scores.
- **Authorization**: Procurement creator or authorized approvers
- **Parameters**: Scores must be 0-100
- **Returns**: `(ok true)`

**approve-award**
```clarity
(define-public (approve-award (procurement-id uint) (winning-bidder principal)))
```
Records an approver's vote for contract award.
- **Authorization**: Authorized approvers only
- **Validation**:
  - Procurement status must be EVALUATION
  - Approver has not already voted
- **Returns**: `(ok true)`

**award-contract**
```clarity
(define-public (award-contract (procurement-id uint) (winning-bidder principal)))
```
Finalizes contract award to winning bidder.
- **Authorization**: Procurement creator only
- **Validation**: Status must be EVALUATION
- **Returns**: `(ok true)`

**update-procurement-status**
```clarity
(define-public (update-procurement-status (procurement-id uint) (new-status uint)))
```
Changes procurement status.
- **Authorization**: Procurement creator or contract owner
- **Parameters**: `new-status`: Status code 1-5
- **Returns**: `(ok true)`

**cancel-procurement**
```clarity
(define-public (cancel-procurement (procurement-id uint)))
```
Cancels a procurement request.
- **Authorization**: Procurement creator or contract owner
- **Validation**: Cannot cancel if already awarded
- **Returns**: `(ok true)`

**update-supplier-reputation**
```clarity
(define-public (update-supplier-reputation
    (supplier principal)
    (new-score uint)
    (contract-value uint)
    (contract-completed bool)))
```
Updates supplier reputation and statistics.
- **Authorization**: Authorized approvers only
- **Parameters**:
  - `supplier`: Supplier principal
  - `new-score`: Updated reputation (0-100)
  - `contract-value`: Value of completed work
  - `contract-completed`: Whether contract was completed
- **Returns**: `(ok true)`

### Read-Only Functions

**get-contract-owner**
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner principal.

**get-required-approvals**
```clarity
(define-read-only (get-required-approvals))
```
Returns the configured required approvals count.

**get-approval-threshold**
```clarity
(define-read-only (get-approval-threshold))
```
Returns the current approval threshold.

**get-min-reputation-required**
```clarity
(define-read-only (get-min-reputation-required))
```
Returns the minimum reputation score required to bid.

**get-procurement**
```clarity
(define-read-only (get-procurement (procurement-id uint)))
```
Returns full procurement details or none if not found.

**get-bid**
```clarity
(define-read-only (get-bid (procurement-id uint) (bidder principal)))
```
Returns bid details for specific procurement and bidder.

**get-supplier-reputation**
```clarity
(define-read-only (get-supplier-reputation (supplier principal)))
```
Returns supplier reputation data.

**get-procurement-bid-count**
```clarity
(define-read-only (get-procurement-bid-count (procurement-id uint)))
```
Returns the number of bids submitted for a procurement.

**is-approver-authorized**
```clarity
(define-read-only (is-approver-authorized (approver principal)))
```
Checks if a principal is an authorized approver.

**get-approval-status**
```clarity
(define-read-only (get-approval-status (procurement-id uint) (approver principal)))
```
Returns approval record for specific procurement and approver.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract and interact:
```clarity
;; Contract is automatically deployed in console
;; Register as supplier
(contract-call? .ProcureDAO register-supplier)

;; Set yourself as authorized approver
(contract-call? .ProcureDAO set-authorized-approver tx-sender true)
```

### Testnet Deployment

1. Configure deployer wallet in `settings/Testnet.toml`:
```toml
[accounts.deployer]
mnemonic = "your mnemonic here"
```

2. Deploy to testnet:
```bash
clarinet deployments apply --network testnet
```

3. Verify deployment:
```bash
stacks-cli status <contract-address>
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration

2. Audit contract thoroughly before deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply --network mainnet
```

4. Initialize governance:
```bash
# Set authorized approvers
# Configure approval thresholds
# Set minimum reputation requirements
```

### Post-Deployment Configuration

1. **Set Authorized Approvers**: Add trusted governance members
2. **Configure Thresholds**: Set appropriate approval requirements
3. **Establish Reputation Policy**: Define minimum reputation scores
4. **Register Initial Suppliers**: Onboard qualified suppliers
5. **Create Test Procurement**: Validate end-to-end workflow

## Security Notes

### Access Control

- **Contract Owner**: Exclusive rights to governance configuration
- **Authorized Approvers**: Can evaluate bids and approve awards
- **Procurement Creators**: Control their procurement lifecycle
- **Suppliers**: Must register and maintain minimum reputation

### Best Practices

1. **Multi-Signature Governance**: Always require multiple approvals for high-value contracts
2. **Reputation Verification**: Regularly audit and update supplier reputation scores
3. **Deadline Enforcement**: Set realistic deadlines with buffer time
4. **Budget Controls**: Validate budgets align with organizational limits
5. **Status Management**: Follow proper status transition workflows
6. **Authorization Checks**: All privileged operations include authorization validation

### Known Limitations

1. **Approval Counting**: The `count-approvals` function returns placeholder value; implement iteration logic for production
2. **No Fund Escrow**: Contract does not hold funds; implement payment mechanism separately
3. **No Bid Withdrawal**: Once submitted, bids cannot be withdrawn
4. **Limited Scoring History**: Only current evaluation scores stored
5. **No Dispute Resolution**: Implement external mechanism for dispute handling

### Audit Recommendations

Before production deployment:

1. **External Security Audit**: Engage qualified Clarity smart contract auditors
2. **Formal Verification**: Apply formal methods to critical functions
3. **Stress Testing**: Test with high volume of concurrent procurements and bids
4. **Edge Case Testing**: Validate all error conditions and state transitions
5. **Gas Optimization**: Review and optimize for transaction cost efficiency
6. **Economic Analysis**: Model incentive structures and potential attack vectors

### Vulnerability Considerations

- **Front-Running**: Bid submissions may be visible before confirmation
- **Block Height Manipulation**: Deadline enforcement depends on block height
- **Reputation Gaming**: Implement checks against artificial reputation inflation
- **Approval Coordination**: Ensure approvers act independently
- **Data Privacy**: All data is public on-chain; avoid sensitive information

## License

This project is provided as-is for educational and development purposes. Ensure proper licensing and legal review before production use.

## Support and Contribution

For issues, questions, or contributions:
- Review existing documentation
- Test thoroughly in devnet before testnet deployment
- Follow Clarity best practices and coding standards
- Ensure all functions include proper error handling

## Version History

**v1.0.0** - Initial release
- Complete procurement lifecycle management
- Supplier reputation system
- Multi-signature approval workflow
- Transparent bidding mechanism
- Comprehensive access control
