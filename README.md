# PanelDAO

Decentralized panel selection contract ensuring equitable and impartial legal proceedings through cryptographic randomization and transparent evaluator qualification verification.

## Overview

PanelDAO is a Clarity smart contract built on the Stacks blockchain that provides a trustless, transparent system for selecting evaluation panels for legal proceedings. The contract eliminates bias and corruption in panel selection through cryptographic randomization while maintaining strict qualification verification and evaluator reputation tracking.

## Features

- **Evaluator Registration System**: Qualified evaluators can register with verified credentials and specializations
- **Qualification-Based Selection**: Four-tier qualification system (Basic, Intermediate, Advanced, Expert)
- **Case Management**: Create and track cases with specific qualification requirements
- **Randomized Panel Assignment**: Deterministic randomization using block height for impartial panel selection
- **Availability Management**: Evaluators can control their availability status
- **Reputation Tracking**: Built-in reputation scoring system for evaluators
- **Transparent Audit Trail**: All assignments and case history recorded on-chain
- **Access Control**: Owner-based authorization for critical operations
- **Case Status Workflow**: Comprehensive status tracking from creation to completion

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity 3
- **Epoch**: Latest

### Contract Details
- **Version**: 1.0.0
- **Contract Name**: PanelDAO
- **Path**: `contracts/PanelDAO.clar`

### Qualification Levels
- `QUALIFICATION-BASIC (1)`: Entry-level evaluators
- `QUALIFICATION-INTERMEDIATE (2)`: Mid-level evaluators
- `QUALIFICATION-ADVANCED (3)`: Senior evaluators
- `QUALIFICATION-EXPERT (4)`: Expert evaluators

### Case Status Types
- `STATUS-PENDING (0)`: Case created, awaiting panel assignment
- `STATUS-PANEL-ASSIGNED (1)`: Panel assigned to case
- `STATUS-IN-PROGRESS (2)`: Case evaluation in progress
- `STATUS-COMPLETED (3)`: Case completed

### Panel Configuration
- **Minimum Panel Size**: 1 evaluator
- **Maximum Panel Size**: 10 evaluators

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) (Stacks smart contract development tool)
- Node.js and npm (for additional tooling)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PanelDAO
```

2. Navigate to the contract directory:
```bash
cd PanelDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as an Evaluator

```clarity
(contract-call? .PanelDAO register-evaluator u3 "Criminal Law")
```

Registers the caller as an evaluator with Advanced qualification (level 3) specializing in Criminal Law.

### Create a New Case

```clarity
(contract-call? .PanelDAO create-case "Criminal Trial" u2 u3)
```

Creates a new case requiring Intermediate qualification with a panel size of 3 evaluators.

### Update Availability

```clarity
(contract-call? .PanelDAO update-availability false)
```

Sets the evaluator's availability to unavailable (not accepting new cases).

### Assign Panel to Case

```clarity
(contract-call? .PanelDAO assign-panel u1
    (list 'ST1... 'ST2... 'ST3...))
```

Assigns a list of three evaluators to case ID 1.

### Complete a Case

```clarity
(contract-call? .PanelDAO complete-case u1)
```

Marks case ID 1 as completed.

### Query Evaluator Information

```clarity
(contract-call? .PanelDAO get-evaluator 'ST1...)
```

Retrieves detailed information about a specific evaluator.

### Query Case Information

```clarity
(contract-call? .PanelDAO get-case u1)
```

Retrieves detailed information about case ID 1.

### Get Panel Member

```clarity
(contract-call? .PanelDAO get-panel-member u1 u0)
```

Retrieves the evaluator assigned at index 0 for case ID 1.

## Contract Functions Documentation

### Public Functions

#### `register-evaluator`
**Parameters:**
- `qualification-level` (uint): Qualification level (1-4)
- `specialization` (string-ascii 50): Area of expertise

**Returns:** `(response bool uint)`

**Description:** Registers a new evaluator in the system with specified qualifications. Evaluators start with a reputation score of 100 and available status set to true.

**Error Codes:**
- `ERR-ALREADY-REGISTERED (101)`: Address already registered
- `ERR-INVALID-QUALIFICATIONS (103)`: Invalid qualification level

---

#### `update-availability`
**Parameters:**
- `is-available` (bool): Availability status

**Returns:** `(response bool uint)`

**Description:** Updates the evaluator's availability for new case assignments.

**Error Codes:**
- `ERR-NOT-REGISTERED (102)`: Caller is not a registered evaluator

---

#### `create-case`
**Parameters:**
- `case-type` (string-ascii 50): Type/category of the case
- `required-qualification` (uint): Minimum qualification level (1-4)
- `panel-size` (uint): Number of evaluators needed (1-10)

**Returns:** `(response uint uint)` - Returns the new case ID

**Description:** Creates a new case with specified requirements. Generates a randomness seed based on block height for future panel selection.

**Error Codes:**
- `ERR-INVALID-PANEL-SIZE (108)`: Panel size outside valid range
- `ERR-INVALID-QUALIFICATIONS (103)`: Invalid qualification level

---

#### `assign-panel`
**Parameters:**
- `case-id` (uint): The case identifier
- `evaluator-list` (list 10 principal): List of evaluator addresses

**Returns:** `(response bool uint)`

**Description:** Assigns a panel of evaluators to a pending case. Only the contract owner or case creator can perform this action. All evaluators must be available and meet qualifications.

**Authorization:** Contract owner or case creator only

**Error Codes:**
- `ERR-NOT-AUTHORIZED (100)`: Caller not authorized
- `ERR-CASE-NOT-FOUND (104)`: Case ID does not exist
- `ERR-CASE-ALREADY-ASSIGNED (105)`: Case already has a panel
- `ERR-INVALID-PANEL-SIZE (108)`: List size doesn't match required panel size
- `ERR-EVALUATOR-NOT-AVAILABLE (107)`: One or more evaluators unavailable
- `ERR-NOT-REGISTERED (102)`: Evaluator not registered

---

#### `complete-case`
**Parameters:**
- `case-id` (uint): The case identifier

**Returns:** `(response bool uint)`

**Description:** Marks a case as completed. Only the contract owner or case creator can perform this action.

**Authorization:** Contract owner or case creator only

**Error Codes:**
- `ERR-NOT-AUTHORIZED (100)`: Caller not authorized
- `ERR-CASE-NOT-FOUND (104)`: Case ID does not exist
- `ERR-PANEL-NOT-ASSIGNED (110)`: No panel assigned to case

---

#### `transfer-ownership`
**Parameters:**
- `new-owner` (principal): Address of the new contract owner

**Returns:** `(response bool uint)`

**Description:** Transfers contract ownership to a new address. Only the current owner can execute this function.

**Authorization:** Contract owner only

**Error Codes:**
- `ERR-NOT-AUTHORIZED (100)`: Caller is not the current owner

---

### Read-Only Functions

#### `get-evaluator`
**Parameters:**
- `evaluator` (principal): Evaluator address

**Returns:** `(optional {qualification-level: uint, specialization: string-ascii, cases-handled: uint, is-available: bool, reputation-score: uint, registered-at: uint})`

**Description:** Retrieves complete information about a registered evaluator.

---

#### `get-case`
**Parameters:**
- `case-id` (uint): Case identifier

**Returns:** `(optional {case-type: string-ascii, required-qualification: uint, panel-size: uint, status: uint, created-at: uint, created-by: principal, randomness-seed: uint})`

**Description:** Retrieves complete information about a case.

---

#### `get-panel-member`
**Parameters:**
- `case-id` (uint): Case identifier
- `evaluator-index` (uint): Index position in panel (0-based)

**Returns:** `(optional principal)`

**Description:** Retrieves the evaluator assigned at a specific index for a case.

---

#### `get-total-cases`
**Parameters:** None

**Returns:** `(response uint uint)`

**Description:** Returns the total number of cases created.

---

#### `get-total-evaluators`
**Parameters:** None

**Returns:** `(response uint uint)`

**Description:** Returns the total number of registered evaluators.

---

#### `is-evaluator`
**Parameters:**
- `address` (principal): Address to check

**Returns:** `bool`

**Description:** Checks if an address is a registered evaluator.

---

#### `get-contract-owner`
**Parameters:** None

**Returns:** `(response principal uint)`

**Description:** Returns the current contract owner address.

---

## Deployment Guide

### Local Development Deployment (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .PanelDAO ...)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

**Important:** Ensure you have sufficient STX for deployment fees and thoroughly test on testnet before mainnet deployment.

## Security Notes

### Randomization Mechanism
The contract uses block height combined with case ID for deterministic randomization. While this provides basic unpredictability, for production deployments, consider:
- Integration with Verifiable Random Functions (VRF)
- External oracle services for enhanced randomness
- Multi-block commit-reveal schemes

### Access Control
- Contract owner has elevated privileges including panel assignment and case completion
- Case creators can manage their own cases
- Consider implementing a multi-signature mechanism for sensitive operations

### Data Validation
- All qualification levels are validated within the range 1-4
- Panel sizes are constrained to 1-10 evaluators
- Duplicate evaluator registration is prevented

### Best Practices
- Always verify evaluator availability before assignment
- Maintain evaluator reputation scores accurately
- Regularly audit panel assignments for fairness
- Monitor contract owner actions for transparency
- Implement time-locks for critical state changes in production

### Known Considerations
- The randomization seed is deterministic based on block height
- Panel assignment requires manual evaluator list input
- No built-in dispute resolution mechanism
- Reputation scores are initialized but not automatically updated based on performance

### Audit Recommendations
Before production deployment:
1. Conduct a comprehensive security audit by qualified auditors
2. Perform extensive testing with various edge cases
3. Implement monitoring and alerting for anomalous activity
4. Consider adding emergency pause functionality
5. Implement upgradability mechanisms if needed
6. Add events/logging for critical operations

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-NOT-AUTHORIZED | Caller lacks permission for this operation |
| 101 | ERR-ALREADY-REGISTERED | Evaluator already registered |
| 102 | ERR-NOT-REGISTERED | Evaluator not found in registry |
| 103 | ERR-INVALID-QUALIFICATIONS | Qualification level out of valid range |
| 104 | ERR-CASE-NOT-FOUND | Case ID does not exist |
| 105 | ERR-CASE-ALREADY-ASSIGNED | Case already has an assigned panel |
| 106 | ERR-INSUFFICIENT-EVALUATORS | Not enough evaluators available |
| 107 | ERR-EVALUATOR-NOT-AVAILABLE | Evaluator marked as unavailable |
| 108 | ERR-INVALID-PANEL-SIZE | Panel size outside valid range (1-10) |
| 109 | ERR-CASE-ALREADY-CLOSED | Case already completed |
| 110 | ERR-PANEL-NOT-ASSIGNED | No panel assigned to case |

## Development

### Project Structure
```
PanelDAO/
├── PanelDAO_contract/
│   ├── contracts/
│   │   └── PanelDAO.clar          # Main contract
│   ├── settings/
│   │   ├── Devnet.toml            # Devnet configuration
│   │   ├── Testnet.toml           # Testnet configuration
│   │   └── Mainnet.toml           # Mainnet configuration
│   ├── Clarinet.toml              # Clarinet project configuration
│   └── package.json               # Node.js dependencies
└── README.md                      # This file
```

### Running Checks
```bash
cd PanelDAO_contract
clarinet check
```

### Testing
Create test files in the `tests/` directory and run:
```bash
clarinet test
```

## License

Please refer to the LICENSE file for licensing information.

## Contributing

Contributions are welcome. Please ensure all tests pass and follow the existing code style.

## Support

For issues, questions, or contributions, please open an issue in the project repository.

---

**Version**: 1.0.0
**Last Updated**: 2026-02-16
