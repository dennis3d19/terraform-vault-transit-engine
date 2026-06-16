# Basic Example

Demonstrates the simplest possible usage of the `terraform-vault-transit-engine` module.

## What This Creates

- One Transit engine at path `transit`
- One `aes256-gcm96` encryption key
- ACL policies: `encrypt`, `decrypt`, `rotate`, `admin`

## Usage

```bash
export VAULT_ADDR="https://vault.example.internal:8200"
export VAULT_TOKEN="<your-vault-token>"

terraform init
terraform plan
terraform apply
```

## Cleanup

```bash
# First enable key deletion
# Edit main.tf and set deletion_allowed = true, then apply
terraform apply

# Then destroy
terraform destroy
```
