# Production Considerations

This document covers operational guidance for deploying the `terraform-vault-transit-engine` module in production environments.

---

## Pre-Production Checklist

Before deploying to production:

- [ ] Vault HA cluster deployed (3+ nodes)
- [ ] Vault audit logging enabled
- [ ] Vault unsealing strategy defined (cloud KMS auto-unseal or Shamir with quorum)
- [ ] Encrypted remote state backend configured
- [ ] Vault token/credential management defined (no static long-lived tokens)
- [ ] Key rotation policy documented and scheduled
- [ ] Backup and recovery procedure tested
- [ ] `deletion_allowed = false` on all production keys
- [ ] `exportable = false` on all production keys
- [ ] CI/CD pipeline validated (pre-commit, checkov, tflint passing)
- [ ] Production DTAP variables reviewed

---

## Remote State

Always use encrypted remote state for production:

```hcl
terraform {
  backend "s3" {
    bucket         = "your-terraform-state-bucket"
    key            = "vault-transit/production/terraform.tfstate"
    region         = "eu-west-1"
    encrypt        = true
    kms_key_id     = "alias/terraform-state"
    dynamodb_table = "terraform-state-lock"
  }
}
```

---

## Vault HA Deployment

For production, deploy Vault in HA mode:

```mermaid
graph TB
    subgraph "Vault Cluster (HA)"
        V1["Vault Node 1 (Active)"]
        V2["Vault Node 2 (Standby)"]
        V3["Vault Node 3 (Standby)"]
        Raft["Integrated Storage (Raft)"]
    end
    LB["Load Balancer"] --> V1
    LB --> V2
    LB --> V3
    V1 --- Raft
    V2 --- Raft
    V3 --- Raft
```

---

## Key Rotation Runbook

### Manual Rotation

```bash
# 1. Rotate the key
vault write -f transit/payments/keys/card-data/rotate

# 2. Verify the new key version
vault read transit/payments/keys/card-data

# 3. Re-wrap all existing ciphertext (optional but recommended)
# Application should call /rewrap for each stored ciphertext

# 4. Advance min_decryption_version (after all data re-wrapped)
vault write transit/payments/keys/card-data/config \
  min_decryption_version=<new_version>

# 5. Update Terraform state to reflect new min_decryption_version
# Update variables.tf / tfvars and re-apply
```

### Automated Rotation

Set `auto_rotate_period` in the key configuration:

```hcl
keys = {
  "card-data" = {
    type               = "aes256-gcm96"
    auto_rotate_period = 7776000  # 90 days
  }
}
```

Monitor key versions via Vault audit logs or Vault Prometheus metrics.

---

## Monitoring

### Vault Metrics (Prometheus)

Key metrics to monitor:

| Metric | Alert Threshold |
|---|---|
| `vault_transit_encrypt_count` | Baseline deviation |
| `vault_transit_decrypt_count` | Baseline deviation |
| `vault_core_unsealed` | < 1 (Vault sealed) |
| `vault_raft_peers` | < 3 (HA degraded) |

### Key Version Drift

Monitor for excessive version drift between `latest_version` and `min_decryption_version`. A large gap indicates old key versions are being retained unnecessarily.

---

## Disaster Recovery

### Vault Snapshot (Integrated Storage)

```bash
# Take a snapshot
vault operator raft snapshot save vault-snapshot-$(date +%Y%m%d).snap

# Restore from snapshot
vault operator raft snapshot restore vault-snapshot-20240101.snap
```

### Terraform State Backup

Remote state backends (S3, GCS, Azure Blob) should have versioning enabled for state file recovery.

---

## Access Management Lifecycle

When a team member leaves:

1. Remove the entity alias from the relevant identity groups
2. Revoke any outstanding Vault tokens for the member
3. Rotate any keys that may have been accessed by the member (per security policy)

This is handled outside Terraform — identity group membership is intentionally decoupled from the module.

---

## Cost and Scaling

- Vault Transit is purely in-memory; there are no per-key or per-operation storage costs within Vault itself
- Vault Enterprise licensing costs scale with cluster size, not key count
- At high throughput (100k+ encrypt/decrypt requests/second), consider Vault Performance Replication to distribute load across regions
