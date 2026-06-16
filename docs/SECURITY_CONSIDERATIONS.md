# Security Considerations

This document provides an in-depth security analysis of the `terraform-vault-transit-engine` module.

---

## Threat Model

| Threat | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Over-privileged policies | High | Critical | Four-policy model (encrypt/decrypt/rotate/admin) |
| Accidental key deletion | Medium | Critical | `deletion_allowed = false` default |
| Key material export | Low | Critical | `exportable = false` default |
| Terraform state exposure | Medium | High | Encrypted remote state backend |
| Vault token compromise | Medium | High | Short-lived tokens; AppRole with response wrapping |
| Old key version exposure | Low | Medium | `min_decryption_version` advancement after rotation |
| Convergent encryption correlation | Low | Medium | Disabled by default |

---

## Vault ACL Policy Design

### Principle of Least Privilege

Each generated policy grants only the capabilities required for a specific operation:

```hcl
# Encrypt-only — cannot decrypt, rotate, or delete
path "transit/payments/encrypt/card-data" {
  capabilities = ["update"]
}

# Read key metadata (required for key version validation)
path "transit/payments/keys/card-data" {
  capabilities = ["read"]
}
```

### Policy Naming Convention

```
{engine_path}-{key_name}-{role}

Examples:
  transit/payments-card-data-encrypt
  transit/payments-card-data-decrypt
  transit/payments-card-data-rotate
  transit/payments-card-data-admin
```

This naming convention makes policy intent explicit and facilitates automated auditing.

---

## Key Lifecycle Security

### Key Rotation

After rotation:

1. New data is encrypted with the new key version
2. Old ciphertext can still be decrypted (if `min_decryption_version` allows)
3. Advance `min_decryption_version` to retire old key versions

```hcl
# After rotating and re-encrypting all data:
keys = {
  "card-data" = {
    type                   = "aes256-gcm96"
    min_decryption_version = 3  # Retire versions 1 and 2
  }
}
```

### Deletion Protection

Never set `deletion_allowed = true` in production without:

1. A verified backup strategy
2. Confirmation that all data encrypted with the key has been re-encrypted or is no longer needed
3. Change management approval

### Key Export

`exportable = true` should only be used for:

- Development environments
- Key migration scenarios (with explicit justification)
- Never in production data encryption paths

---

## Terraform State Security

Terraform state files contain:

- Vault policy HCL (readable as plaintext)
- Resource IDs and attributes

They do **not** contain:

- Key material (Vault never exposes key material through the API)
- Vault tokens

### Recommended Remote State Configuration

```hcl
terraform {
  backend "s3" {
    bucket         = "company-terraform-state"
    key            = "vault-transit/terraform.tfstate"
    region         = "eu-west-1"
    encrypt        = true
    kms_key_id     = "arn:aws:kms:eu-west-1:123456789012:key/..."
    dynamodb_table = "terraform-state-lock"
  }
}
```

---

## Vault Authentication Security

This module does not configure Vault authentication methods. The following are recommended patterns for application integration:

### AppRole (Recommended for CI/CD)

```bash
# Create approle with response wrapping for secure secret-id delivery
vault write auth/approle/role/transit-encrypt \
  token_policies="transit/payments-card-data-encrypt" \
  token_ttl=1h \
  token_max_ttl=4h

# Deliver secret_id via response-wrapping (single-use retrieval)
vault write -wrap-ttl=120s -f auth/approle/role/transit-encrypt/secret-id
```

### Kubernetes Auth (Recommended for K8s workloads)

```bash
vault write auth/kubernetes/role/payments-service \
  bound_service_account_names=payments-sa \
  bound_service_account_namespaces=payments \
  policies="transit/payments-card-data-encrypt" \
  ttl=1h
```

---

## Audit Logging

This module does **not** configure Vault audit devices. Audit logging must be configured separately and is mandatory for production deployments.

```bash
# Enable file audit log
vault audit enable file file_path=/var/log/vault/audit.log

# Enable syslog audit
vault audit enable syslog
```

Audit logs capture all API interactions including:

- Authentication attempts
- Policy lookups
- Encrypt/decrypt operations (without plaintext — ciphertext and metadata only)

---

## Compliance Considerations

### GDPR / Data Minimisation

- Encrypt PII fields at the application layer using Vault Transit
- Vault Transit provides envelope encryption: data encryption keys are managed by Vault, not by the application
- Key deletion (with `deletion_allowed = true`) can support the right-to-erasure — once the key is deleted, the data is effectively destroyed

### PCI DSS

- Vault Transit with `aes256-gcm96` satisfies AES-256 requirements for cardholder data protection
- Key rotation via `auto_rotate_period` supports PCI DSS key rotation requirements
- Vault audit logs satisfy PCI DSS audit trail requirements (configured separately)

### FIPS 140-2

- Vault Enterprise supports FIPS 140-2 mode
- Key types `aes256-gcm96`, `rsa-2048`, `rsa-3072`, `rsa-4096`, `ecdsa-p256`, `ecdsa-p384` are FIPS-approved
- `chacha20-poly1305` and `ed25519` are not FIPS-approved algorithms
