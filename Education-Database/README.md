# Decentralized Learning Portfolio Smart Contract

## Overview

The Decentralized Learning Portfolio Smart Contract is a blockchain-based solution for managing portable, verifiable learning records. This contract enables learners to maintain ownership of their educational achievements while providing institutions and organizations with the ability to issue verified credentials.

## Features

- **Portable Learning Records**: Learners maintain complete ownership of their educational achievements
- **Verified Credentials**: Authorized issuers can create tamper-proof learning records
- **Skills Registry**: Standardized skill tracking and categorization
- **Peer Endorsements**: Community-driven skill validation system
- **Portfolio Management**: Organized display of learning achievements
- **Privacy Controls**: Learners control the visibility of their portfolios

## Contract Architecture

### Core Data Structures

#### Learning Records
Stores individual learning achievements with the following attributes:
- Learner and issuer principals
- Title and description
- Completion date and verification hash
- Associated skills and credential type
- Verification status and creation timestamp

#### Learner Portfolios
Organizes learning records by learner:
- Collection of record IDs
- Public/private visibility settings
- Portfolio statistics and timestamps

#### Authorized Issuers
Manages entities authorized to issue verified credentials:
- Issuer name and status
- Authorization timestamp
- Total credentials issued

#### Skills Registry
Standardized catalog of skills:
- Skill categorization
- Detailed descriptions
- Creation timestamps

#### Skill Endorsements
Peer validation system:
- Endorsement levels (1-10)
- Comments and timestamps
- Prevents self-endorsement

## Key Functions

### Portfolio Management

#### `create-portfolio`
```clarity
(create-portfolio (public-visibility bool))
```
Creates a new learning portfolio for the caller.

#### `update-portfolio-visibility`
```clarity
(update-portfolio-visibility (public-visibility bool))
```
Updates the visibility settings of the caller's portfolio.

### Issuer Management

#### `register-as-issuer`
```clarity
(register-as-issuer (name (string-ascii 100)))
```
Registers the caller as an authorized credential issuer.

#### `add-learning-record`
```clarity
(add-learning-record 
    (learner principal)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (completion-date uint)
    (verification-hash (buff 32))
    (skills (list 20 (string-ascii 50)))
    (credential-type (string-ascii 50)))
```
Creates a new verified learning record. Only authorized issuers can call this function.

### Skills Management

#### `register-skill`
```clarity
(register-skill 
    (skill-name (string-ascii 50))
    (category (string-ascii 30))
    (description (string-ascii 200)))
```
Adds a new skill to the standardized skills registry.

#### `endorse-skill`
```clarity
(endorse-skill 
    (learner principal)
    (skill (string-ascii 50))
    (level uint)
    (comments (string-ascii 200)))
```
Provides a peer endorsement for a learner's skill at a specified level (1-10).

### Verification

#### `verify-record`
```clarity
(verify-record (record-id uint) (verification-data (buff 32)))
```
Verifies the authenticity of a learning record using its verification hash.

## Read-Only Functions

### Data Retrieval
- `get-learning-record`: Retrieve specific learning record details
- `get-learner-portfolio`: Get complete portfolio information
- `get-issuer-info`: Fetch authorized issuer details
- `get-skill-info`: Retrieve skill registry information
- `get-skill-endorsement`: Get specific endorsement details

### Utility Functions
- `is-portfolio-public`: Check portfolio visibility status
- `get-contract-stats`: View overall contract statistics

## Validation Rules

### String Length Constraints
- Title: 3-100 characters
- Description: 10-500 characters
- Skill names: 2-50 characters
- Categories: 2-30 characters

### Business Rules
- Maximum 20 skills per learning record
- Skill endorsement levels: 1-10
- Maximum 100 records per portfolio
- Completion dates cannot be in the future
- Self-endorsement is prohibited

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (u100)`: Insufficient permissions
- `ERR-RECORD-NOT-FOUND (u101)`: Requested record does not exist
- `ERR-INVALID-ISSUER (u102)`: Issuer not authorized or inactive
- `ERR-RECORD-ALREADY-EXISTS (u103)`: Duplicate record creation attempt
- `ERR-INVALID-PARAMETERS (u104)`: Invalid input parameters
- `ERR-INSUFFICIENT-PERMISSIONS (u105)`: Lack of required permissions
- `ERR-VERIFICATION-FAILED (u106)`: Record verification unsuccessful
- `ERR-PORTFOLIO-NOT-FOUND (u107)`: Portfolio does not exist
- `ERR-ENDORSEMENT-EXISTS (u108)`: Endorsement already provided
- `ERR-SKILL-NOT-FOUND (u109)`: Skill not in registry

## Administrative Functions

### `deactivate-issuer`
```clarity
(deactivate-issuer (issuer principal))
```
Contract owner function to deactivate an authorized issuer.

## Usage Workflow

### For Learners
1. Create a learning portfolio using `create-portfolio`
2. Receive credentials from authorized issuers
3. Manage portfolio visibility with `update-portfolio-visibility`
4. Receive skill endorsements from peers

### For Educational Institutions
1. Register as an authorized issuer using `register-as-issuer`
2. Issue verified learning records using `add-learning-record`
3. Track issuance statistics through read-only functions

### For Skills Development
1. Register new skills in the standardized registry
2. Provide endorsements for learner skills
3. Build reputation through peer validation

## Security Considerations

- Only authorized issuers can create verified records
- Learners maintain full control over their portfolio visibility
- Verification hashes ensure record integrity
- Administrative functions restricted to contract owner
- Input validation prevents malformed data

## Contract Statistics Tracking

The contract maintains global counters for:
- Total learning records issued
- Number of active portfolios
- Skills in the registry

## Integration Notes

This contract is designed to work with external verification systems and can be integrated with:
- Educational management systems
- Professional certification platforms
- Skills assessment tools
- Portfolio display applications

## Deployment

Deploy this contract on the Stacks blockchain to begin managing decentralized learning portfolios. Ensure proper testing of all functions before mainnet deployment.