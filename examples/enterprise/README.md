# Enterprise Example

Demonstrates a full enterprise-grade configuration with multiple service engines, various key types, identity groups, and resource tagging.

## Engines Created

| Engine | Path | Purpose |
|---|---|---|
| Platform | `transit/platform` | Core platform service encryption |
| Signing | `transit/signing` | Asymmetric signing — documents, JWT, APIs |
| Data Protection | `transit/data-protection` | PII, financial, health record encryption |

## Key Types Demonstrated

| Key | Type | Use Case |
|---|---|---|
| `db-credentials` | `aes256-gcm96` | Database credential encryption |
| `session-tokens` | `chacha20-poly1305` | Short-lived session token encryption |
| `document-signing` | `rsa-4096` | Document signing |
| `jwt-issuer` | `ecdsa-p384` | JWT token signing |
| `api-signing` | `ed25519` | API request signing |
| `pii-encryption` | `aes256-gcm96` | PII data encryption |

## Usage

```bash
export VAULT_ADDR="https://vault.example.internal:8200"
export VAULT_TOKEN="<your-vault-token>"

terraform init
terraform plan
terraform apply
```
