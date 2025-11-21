# FactoryMint

Industrial IoT protocol for minting synthetic assets tied to digital twin adoption, factory automation, and virtual-physical system integration.

## Overview

FactoryMint is a Clarity smart contract built on the Stacks blockchain that creates a bridge between physical industrial operations and blockchain-based digital assets. The protocol enables factories to register digital twins of their physical systems and mint synthetic assets based on their integration level and automation capabilities.

## Features

- **Factory Registration**: Register industrial facilities on-chain with unique identifiers
- **Digital Twin Management**: Create and manage digital representations of physical factory systems
- **Synthetic Asset Minting**: Mint fungible tokens based on digital twin integration and automation metrics
- **Multi-Level Integration**: Support for four distinct integration levels (Basic, Standard, Advanced, Premium)
- **Automation Scoring**: Dynamic asset minting based on automation scores (0-100 scale)
- **Operator Authorization**: Granular access control with factory owner and authorized operator roles
- **Asset Tracking**: Comprehensive tracking of minting events and asset distribution by integration level
- **Administrative Controls**: Protocol-level controls for minting enable/disable and rate adjustments

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Token Standard**: Fungible Token (SIP-010 compatible)
- **Contract Version**: 1.0.0

### Integration Levels

The protocol supports four distinct integration levels, each with corresponding minting multipliers:

| Level | Code | Multiplier | Description |
|-------|------|------------|-------------|
| Basic | 1 | 1x | Entry-level digital twin integration |
| Standard | 2 | 2x | Standard industrial automation integration |
| Advanced | 3 | 3x | Advanced virtual-physical system integration |
| Premium | 4 | 4x | Full-featured digital twin ecosystem |

### Minting Formula

The synthetic asset minting amount is calculated using the following formula:

```
mint_amount = (base_rate × level_multiplier) + ((automation_score × base_rate) / 100)
```

Where:
- `base_rate`: Configurable base minting rate (default: 100)
- `level_multiplier`: 1-4 based on integration level
- `automation_score`: 0-100 representing factory automation level

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this action |
| u102 | err-invalid-amount | Invalid amount or value provided |
| u103 | err-twin-not-found | Digital twin ID does not exist |
| u104 | err-twin-already-exists | Digital twin already registered |
| u105 | err-twin-inactive | Digital twin is not active |
| u106 | err-insufficient-balance | Insufficient token balance |
| u107 | err-invalid-integration-level | Integration level out of valid range |
| u108 | err-factory-not-found | Factory ID does not exist |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd FactoryMint
```

2. Install Clarinet (if not already installed):
```bash
# macOS/Linux
curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin/

# Or use brew on macOS
brew install clarinet
```

3. Verify installation:
```bash
cd FactoryMint_contract
clarinet --version
```

4. Run the contract checker:
```bash
clarinet check
```

## Usage Examples

### Factory Registration

Register a new factory on the protocol:

```clarity
(contract-call? .FactoryMint register-factory "Advanced Manufacturing Facility")
```

Returns: `(ok u1)` - Factory ID

### Register Digital Twin

Register a digital twin for an existing factory:

```clarity
(contract-call? .FactoryMint register-digital-twin
    u1          ;; factory-id
    u3          ;; integration-level (Advanced)
    u85         ;; automation-score (85%)
)
```

Returns: `(ok u1)` - Twin ID

### Mint Synthetic Assets

Mint assets based on a digital twin's configuration:

```clarity
(contract-call? .FactoryMint mint-assets u1)  ;; twin-id
```

For an Advanced integration (level 3) with 85% automation score:
- Base calculation: 100 × 3 = 300
- Automation bonus: (85 × 100) / 100 = 85
- Total minted: 385 tokens

### Update Integration Level

Upgrade a digital twin's integration level:

```clarity
(contract-call? .FactoryMint update-integration-level u1 u4)  ;; Upgrade to Premium
```

### Update Automation Score

Update the automation score for a digital twin:

```clarity
(contract-call? .FactoryMint update-automation-score u1 u92)
```

### Authorize Factory Operator

Factory owners can authorize operators to manage their twins:

```clarity
(contract-call? .FactoryMint authorize-operator
    u1                                      ;; factory-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; operator principal
)
```

### Transfer Assets

Transfer synthetic assets between principals:

```clarity
(contract-call? .FactoryMint transfer
    u100                                    ;; amount
    tx-sender                               ;; sender
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
)
```

### Query Functions

Check balances and contract state:

```clarity
;; Get synthetic asset balance
(contract-call? .FactoryMint get-balance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get total supply
(contract-call? .FactoryMint get-total-supply)

;; Get digital twin details
(contract-call? .FactoryMint get-digital-twin u1)

;; Get factory information
(contract-call? .FactoryMint get-factory u1)

;; Check if operator is authorized
(contract-call? .FactoryMint is-authorized-operator u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### Factory Management

**register-factory**
```clarity
(define-public (register-factory (name (string-ascii 50))))
```
Registers a new factory on the protocol. Returns the factory ID.

**authorize-operator**
```clarity
(define-public (authorize-operator (factory-id uint) (operator principal)))
```
Authorizes an operator to manage a factory's digital twins. Only callable by factory owner.

**revoke-operator**
```clarity
(define-public (revoke-operator (factory-id uint) (operator principal)))
```
Revokes operator authorization. Only callable by factory owner.

#### Digital Twin Management

**register-digital-twin**
```clarity
(define-public (register-digital-twin (factory-id uint) (integration-level uint) (automation-score uint)))
```
Registers a new digital twin for a factory. Requires valid factory ID, integration level (1-4), and automation score (0-100).

**update-integration-level**
```clarity
(define-public (update-integration-level (twin-id uint) (new-level uint)))
```
Updates a digital twin's integration level. Only callable by twin owner or authorized operator.

**update-automation-score**
```clarity
(define-public (update-automation-score (twin-id uint) (new-score uint)))
```
Updates a digital twin's automation score (0-100). Only callable by twin owner or authorized operator.

**toggle-twin-status**
```clarity
(define-public (toggle-twin-status (twin-id uint)))
```
Activates or deactivates a digital twin. Only callable by twin owner or authorized operator.

#### Asset Operations

**mint-assets**
```clarity
(define-public (mint-assets (twin-id uint)))
```
Mints synthetic assets based on the digital twin's integration level and automation score. Requires active twin and operational factory.

**transfer**
```clarity
(define-public (transfer (amount uint) (sender principal) (recipient principal)))
```
Transfers synthetic assets from sender to recipient. Only callable by the sender.

#### Administrative Functions

**set-minting-enabled**
```clarity
(define-public (set-minting-enabled (enabled bool)))
```
Enables or disables protocol-wide minting. Only callable by contract owner.

**set-base-mint-rate**
```clarity
(define-public (set-base-mint-rate (new-rate uint)))
```
Updates the base minting rate. Only callable by contract owner.

### Read-Only Functions

**get-digital-twin**
```clarity
(define-read-only (get-digital-twin (twin-id uint)))
```
Returns digital twin details including factory-id, owner, integration-level, automation-score, active status, and timestamps.

**get-factory**
```clarity
(define-read-only (get-factory (factory-id uint)))
```
Returns factory details including owner, name, total-twins, total-assets-minted, operational status, and registration timestamp.

**get-minting-record**
```clarity
(define-read-only (get-minting-record (record-id uint)))
```
Returns minting record details for a specific minting event.

**get-balance**
```clarity
(define-read-only (get-balance (account principal)))
```
Returns the synthetic asset balance for a given account.

**get-total-supply**
```clarity
(define-read-only (get-total-supply))
```
Returns the total supply of synthetic assets.

**get-total-digital-twins**
```clarity
(define-read-only (get-total-digital-twins))
```
Returns the total number of registered digital twins.

**get-total-factories**
```clarity
(define-read-only (get-total-factories))
```
Returns the total number of registered factories.

**calculate-mint-amount**
```clarity
(define-read-only (calculate-mint-amount (integration-level uint) (automation-score uint)))
```
Calculates the mint amount for given integration level and automation score without executing the mint.

**is-authorized-operator**
```clarity
(define-read-only (is-authorized-operator (factory-id uint) (operator principal)))
```
Checks if a principal is an authorized operator for a factory.

**get-user-integration-assets**
```clarity
(define-read-only (get-user-integration-assets (user principal) (integration-level uint)))
```
Returns the total assets minted by a user at a specific integration level.

**is-minting-enabled**
```clarity
(define-read-only (is-minting-enabled))
```
Returns whether minting is currently enabled protocol-wide.

**get-base-mint-rate**
```clarity
(define-read-only (get-base-mint-rate))
```
Returns the current base minting rate.

## Deployment Guide

### Testnet Deployment

1. Configure your testnet deployment settings in `FactoryMint_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
cd FactoryMint_contract
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments status --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `FactoryMint_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX in your deployment wallet

3. Deploy to mainnet:
```bash
cd FactoryMint_contract
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify and announce deployment:
```bash
clarinet deployments status --mainnet
```

### Post-Deployment Configuration

After deployment, the contract owner should:

1. Verify the base mint rate is appropriate
2. Ensure minting is enabled (default: enabled)
3. Document the contract address for frontend integration
4. Set up monitoring for contract interactions

## Testing

### Run Contract Tests

```bash
cd FactoryMint_contract
clarinet test
```

### Interactive Console Testing

Launch an interactive Clarinet console:

```bash
clarinet console
```

Example test sequence:
```clarity
;; Register a factory
(contract-call? .FactoryMint register-factory "Test Factory")

;; Register a digital twin
(contract-call? .FactoryMint register-digital-twin u1 u2 u75)

;; Mint assets
(contract-call? .FactoryMint mint-assets u1)

;; Check balance
(contract-call? .FactoryMint get-balance tx-sender)
```

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to enable/disable minting and adjust base rates
- **Factory Owners**: Control factory registration and operator authorization
- **Digital Twin Owners**: Manage their twins and mint assets
- **Authorized Operators**: Can perform actions on behalf of factory owners for specific factories

### Security Considerations

1. **Owner Privileges**: The contract owner has significant control over the protocol. Use a multi-sig wallet or DAO governance for production deployments.

2. **Operator Authorization**: Factory owners should carefully manage operator permissions. Regularly audit authorized operators.

3. **Minting Controls**: The ability to disable minting protocol-wide provides an emergency stop mechanism.

4. **Integration Level Validation**: All integration level updates are validated to ensure they fall within the valid range (1-4).

5. **Automation Score Validation**: Automation scores are capped at 100 to prevent overflow in minting calculations.

6. **Active Status Checks**: Assets can only be minted from active twins in operational factories, preventing unauthorized minting.

7. **Transfer Validation**: The transfer function validates that the sender matches tx-sender, preventing unauthorized transfers.

### Audit Recommendations

Before mainnet deployment:

- Conduct a professional security audit
- Perform extensive testnet testing with various edge cases
- Implement comprehensive monitoring and alerting
- Establish incident response procedures
- Consider implementing time-locks for administrative functions
- Review and test operator authorization workflows

### Best Practices

1. **Factory Registration**: Use descriptive, unique names for factories
2. **Digital Twin Updates**: Keep automation scores current to reflect actual factory state
3. **Operator Management**: Limit operator authorizations to trusted parties only
4. **Regular Audits**: Periodically review factory and twin registrations for accuracy
5. **Monitoring**: Track minting events and total supply for anomalies

## Data Structures

### Digital Twin
```clarity
{
    factory-id: uint,
    owner: principal,
    integration-level: uint,          ;; 1-4
    automation-score: uint,           ;; 0-100
    is-active: bool,
    created-at: uint,                 ;; block height
    last-updated: uint                ;; block height
}
```

### Factory
```clarity
{
    owner: principal,
    name: (string-ascii 50),
    total-twins: uint,
    total-assets-minted: uint,
    is-operational: bool,
    registered-at: uint               ;; block height
}
```

### Minting Record
```clarity
{
    twin-id: uint,
    minter: principal,
    amount: uint,
    integration-level: uint,
    minted-at: uint                   ;; block height
}
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review existing documentation
- Check the Clarity language documentation at https://docs.stacks.co/clarity

## Roadmap

Future enhancements under consideration:

- Integration with IoT oracles for automated automation score updates
- Multi-token support for different asset classes
- Staking mechanisms for long-term asset holders
- Governance system for protocol parameter updates
- Analytics dashboard for factory performance metrics
- Cross-chain bridge integration for asset portability

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks community and Hiro Systems for development tools and documentation.
