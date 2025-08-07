# Decentralized Biometric Security Gateway

A Stacks blockchain smart contract for decentralized biometric identity verification with privacy-preserving off-chain processing.

## Overview

This smart contract provides the on-chain infrastructure for a decentralized biometric security system. It manages identity profiles, biometric template metadata, device authorization, and verification logging while keeping sensitive biometric data off-chain for privacy and security.

## Key Features

- **Privacy-First Design**: No actual biometric data stored on-chain, only cryptographic hashes
- **Decentralized Identity Management**: Users control their own identity profiles
- **Multi-Device Support**: Register and manage multiple authorized devices
- **Template Lifecycle Management**: Automatic expiration and renewal of biometric templates
- **Comprehensive Audit Trail**: All verification attempts are logged with tamper-proof records
- **Administrative Controls**: System-wide configuration and emergency controls

## Architecture

### Core Components

1. **Identity Profiles**: User account management with operational status tracking
2. **Biometric Templates**: Metadata registry for biometric templates (hashes only)
3. **Device Authorization**: Trusted device management for each identity
4. **Verification Logging**: Immutable record of all verification attempts
5. **System Configuration**: Adjustable security parameters

### Privacy Design

- Biometric templates are stored off-chain; only cryptographic hashes on-chain
- Device credentials use hash-based identification
- Verification proofs reference off-chain data via secure hashes
- No personally identifiable information stored directly

## Configuration Constants

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| `standard-verification-threshold` | 85% | Minimum confidence for successful verification |
| `standard-failure-limit` | 5 | Maximum failed attempts before action |
| `template-lifecycle-duration` | 7,776,000 blocks (~90 days) | Template expiration period |
| `text-identifier-size-limit` | 64 characters | Maximum size for text identifiers |
| `cryptographic-hash-size` | 32 bytes | Standard hash size |

## Smart Contract Functions

### Administrative Functions

#### `modify-gateway-operational-state(operational-flag: bool)`
Enable or disable the entire gateway system.

**Access**: Administrator only
**Parameters**:
- `operational-flag`: Boolean to enable/disable system

#### `adjust-verification-confidence-requirements(revised-threshold: uint)`
Modify the minimum confidence threshold for successful verifications.

**Access**: Administrator only
**Parameters**:
- `revised-threshold`: New threshold (50-100)

### Identity Management

#### `establish-new-identity-profile()`
Create a new identity profile for the calling principal.

**Access**: Any user (self-registration)
**Returns**: Success confirmation

#### `suspend-identity-profile-operations(target-identity: principal, suspension-blocks: uint)`
Temporarily suspend an identity profile.

**Access**: Administrator or identity owner
**Parameters**:
- `target-identity`: Principal to suspend
- `suspension-blocks`: Duration of suspension

### Biometric Template Management

#### `register-biometric-template(template-reference-code, template-hash, biometric-classification)`
Register metadata for a new biometric template.

**Access**: Identity owner
**Parameters**:
- `template-reference-code`: Unique identifier (max 64 chars)
- `template-hash`: SHA-256 hash of template data (32 bytes)
- `biometric-classification`: Type of biometric (e.g., "fingerprint", "face")

#### `deactivate-biometric-template(template-owner-identity, template-reference-code)`
Disable a biometric template.

**Access**: Administrator or template owner
**Parameters**:
- `template-owner-identity`: Owner of the template
- `template-reference-code`: Template identifier

### Device Authorization

#### `enroll-authorized-device(device-identification-code, device-hash)`
Register a new authorized device for biometric operations.

**Access**: Identity owner
**Parameters**:
- `device-identification-code`: Unique device identifier
- `device-hash`: Cryptographic hash of device credentials

### Verification Logging

#### `log-verification-result(verification-subject-identity, template-reference-code, device-identification-code, verification-successful, verification-proof-hash)`
Log the result of a biometric verification attempt.

**Access**: Verification service
**Parameters**:
- `verification-subject-identity`: User being verified
- `template-reference-code`: Template used for verification
- `device-identification-code`: Device used for verification
- `verification-successful`: Boolean result
- `verification-proof-hash`: Hash of verification proof data

### Data Retrieval (Read-Only)

#### `retrieve-identity-profile-information(identity-owner: principal)`
Get identity profile details.

#### `retrieve-template-metadata(identity-owner, template-reference-code)`
Get biometric template metadata.

#### `retrieve-device-authorization-details(identity-owner, device-identification-code)`
Get device authorization information.

#### `retrieve-verification-log-entry(log-entry-id: uint)`
Get specific verification log entry.

#### `retrieve-system-configuration()`
Get current system configuration parameters.

#### `evaluate-identity-suspension-state(identity-owner: principal)`
Check if an identity is currently suspended.

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR-ACCESS-DENIED | Unauthorized access attempt |
| 101 | ERR-PERMISSION-INSUFFICIENT | Insufficient permissions |
| 102 | ERR-IDENTITY-MISSING | Identity profile not found |
| 103 | ERR-TEMPLATE-DUPLICATE | Template already exists |
| 104 | ERR-TEMPLATE-UNAVAILABLE | Template not found or inactive |
| 106 | ERR-VERIFICATION-FAILED | Verification process failed |
| 107 | ERR-DEVICE-UNTRUSTED | Device not authorized |
| 109 | ERR-TEMPLATE-OUTDATED | Template has expired |
| 111 | ERR-IDENTITY-SUSPENDED | Identity is currently suspended |
| 112 | ERR-PARAMETER-SIZE-EXCEEDED | Parameter exceeds size limit |
| 113 | ERR-PARAMETER-VALUE-INVALID | Invalid parameter value |

## Security Considerations

### On-Chain Security
- All sensitive operations require proper authentication
- Template expiration prevents stale biometric data usage
- Identity suspension provides emergency controls
- Comprehensive input validation prevents malformed data

### Privacy Protection
- Zero biometric data on-chain
- Hash-based verification system
- Off-chain processing for sensitive operations
- Minimal metadata exposure

### Access Control
- Multi-level permission system
- Self-sovereign identity management
- Administrative oversight capabilities
- Device-level authorization

## Integration Guide

### For Application Developers

1. **Identity Registration Flow**:
   ```clarity
   (contract-call? .biometric-gateway establish-new-identity-profile)
   ```

2. **Template Registration**:
   ```clarity
   (contract-call? .biometric-gateway register-biometric-template 
     "template-001" 
     0x1234...hash 
     "fingerprint")
   ```

3. **Device Enrollment**:
   ```clarity
   (contract-call? .biometric-gateway enroll-authorized-device 
     "device-001" 
     0x5678...hash)
   ```

### For Verification Services

1. Connect to off-chain biometric processing system
2. Perform biometric matching using stored templates
3. Log results on-chain via `log-verification-result`
4. Provide verification proofs for audit trail

## Deployment

### Prerequisites
- Stacks blockchain node
- Clarinet development environment
- Administrative wallet for contract deployment

### Deployment Steps
1. Compile contract with Clarinet
2. Deploy to Stacks testnet/mainnet
3. Initialize administrator account
4. Configure system parameters as needed

## Testing

The contract includes comprehensive test coverage for:
- Identity lifecycle management
- Template registration and expiration
- Device authorization flows
- Verification logging
- Administrative controls
- Error conditions and edge cases