# DTAP Example

Demonstrates environment-specific configuration for Development, Test, Acceptance, and Production.

## Key Differences by Environment

| Setting | Dev | Test | Acc | Prd |
|---|---|---|---|---|
| `deletion_allowed` | `true` | `false` | `false` | `false` |
| `exportable` | `true` | `false` | `false` | `false` |
| `allow_plaintext_backup` | `true` | `false` | `false` | `false` |
| `auto_rotate_period` | disabled | disabled | disabled | 90 days |
| Identity Groups | No | No | No | Yes |

## Usage

```bash
export VAULT_ADDR="https://vault-dev.example.internal:8200"
export VAULT_TOKEN="<your-vault-token>"

# Deploy to dev
terraform apply -var="environment=dev"

# Deploy to production
terraform apply -var="environment=prd"
```
