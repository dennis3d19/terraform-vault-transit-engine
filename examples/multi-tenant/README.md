# Multi-Tenant Example

Demonstrates isolating multiple service tenants on a single Vault cluster using separate Transit engine paths.

## Architecture

```
transit/payments   → card-data key, api-token key
transit/identity   → user-pii key, jwt-signing key
transit/analytics  → event-data key
```

Each tenant has:

- Its own engine mount path (isolation boundary at the Vault policy level)
- Independent key configurations
- Separate ACL policies scoped to the tenant path
- Identity groups for RBAC

## Tenants

| Tenant | Path | Keys | Groups |
|---|---|---|---|
| Payments | `transit/payments` | `card-data`, `api-token` | Yes |
| Identity | `transit/identity` | `user-pii`, `jwt-signing` | Yes |
| Analytics | `transit/analytics` | `event-data` | No |

## Usage

```bash
export VAULT_ADDR="https://vault.example.internal:8200"
export VAULT_TOKEN="<your-vault-token>"

terraform init
terraform plan
terraform apply
```
