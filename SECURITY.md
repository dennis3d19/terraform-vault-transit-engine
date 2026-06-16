# Security Policy

## Supported Versions

| Version | Supported |
| ------- | --------- |
| 1.x     | ✅ Yes    |
| < 1.0   | ❌ No     |

## Reporting a Vulnerability

**Please do not open a public GitHub issue for security vulnerabilities.**

To report a security vulnerability, please use one of the following methods:

1. **GitHub Security Advisories**: Navigate to the [Security tab](../../security/advisories/new) and open a private advisory.
2. **Email**: Send a detailed report to the repository maintainer via the contact information on the GitHub profile.

### What to Include

- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if known)

### Response Timeline

- **Acknowledgement**: Within 48 hours
- **Initial assessment**: Within 5 business days
- **Fix timeline**: Coordinated disclosure after fix is available, typically within 90 days

## Security Considerations for this Module

This module manages cryptographic key material in HashiCorp Vault. Please review the following before deploying:

### Vault ACL Policies

- This module generates least-privilege ACL policies by default.
- Review generated policies before applying them in production environments.
- Use Vault namespaces (Enterprise) for hard multi-tenancy boundaries.

### Key Exportability

- `exportable` defaults to `false`. Changing this to `true` allows key material to leave Vault.
- `allow_plaintext_backup` defaults to `false`. Enabling this creates a risk of key exposure.
- Once a key is created as non-exportable, it **cannot** be changed to exportable.

### Deletion Protection

- `deletion_allowed` defaults to `false`. Keys cannot be destroyed without explicitly enabling this.
- Changing `deletion_allowed = true` in production should go through a change management process.

### Key Rotation

- Set `auto_rotate_period` to enforce automatic rotation.
- After rotation, advance `min_decryption_version` to limit exposure of old key versions.
- Review [NIST SP 800-57](https://csrc.nist.gov/publications/detail/sp/800-57-part-1/rev-5/final) for key management guidance.

### Terraform State

- Terraform state may contain sensitive Vault policy HCL. Use encrypted remote state backends.
- Avoid storing Vault tokens or credentials in Terraform variables or state.

### Vault Audit Logging

- This module does **not** configure Vault audit devices.
- Ensure audit logging is enabled on your Vault cluster independently.
- Audit logs capture all Vault API interactions, including encrypt/decrypt operations.

## Dependency Scanning

This repository uses:

- `checkov` for Terraform security scanning
- `detect-secrets` to prevent credential leakage
- Dependabot for provider version updates

## Acknowledgements

Security issues are taken seriously. Responsible disclosure is appreciated and acknowledged.
