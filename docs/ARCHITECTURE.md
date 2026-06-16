# Architecture

This document describes the architecture of the `terraform-vault-transit-engine` Terraform module.

---

## Overview

The module manages the full lifecycle of a HashiCorp Vault Transit secrets engine, including:

1. The Transit engine mount
2. Encryption keys within the engine
3. ACL policies scoped to each key and operation type
4. Identity groups mapped to those policies

---

## Component Breakdown

### Transit Engine Mount (`vault_mount`)

The Transit engine is mounted at a configurable path (default: `transit`). The module sets:

- `type = "transit"` — the Vault secrets engine type
- `default_lease_ttl_seconds` and `max_lease_ttl_seconds` — lease duration bounds
- `namespace` — Vault Enterprise namespace (optional)

Multiple tenants each get their own distinct engine path (e.g. `transit/payments`, `transit/identity`), providing isolation at the Vault ACL level.

### Transit Keys (`vault_transit_secret_backend_key`)

Keys are created with `for_each` over the `keys` input map. Each key supports:

| Attribute | Purpose |
|---|---|
| `type` | Cryptographic algorithm and key size |
| `deletion_allowed` | Protects against accidental deletion |
| `exportable` | Controls whether raw key material can leave Vault |
| `allow_plaintext_backup` | Controls whether unencrypted backup is permitted |
| `min_decryption_version` | Limits which key versions can be used for decryption |
| `min_encryption_version` | Limits which key versions can be used for encryption |
| `auto_rotate_period` | Automatic key rotation frequency |
| `convergent_encryption` | Deterministic encryption (requires `derived = true`) |
| `derived` | Derive context-specific keys from a root key |

### ACL Policies (`vault_policy`)

The module generates four distinct policies per key (when `enable_policies = true`):

```
{engine_path}-{key_name}-encrypt
{engine_path}-{key_name}-decrypt
{engine_path}-{key_name}-rotate
{engine_path}-{key_name}-admin
```

This separation allows services to hold only the minimum required capability:

- A **data producer** holds the `encrypt` policy
- A **data consumer** holds the `decrypt` policy
- A **key operator** holds the `rotate` policy
- A **platform team member** holds the `admin` policy

### Identity Groups (`vault_identity_group`)

When `enable_groups = true`, the module creates four Vault identity groups per key, each mapped to its corresponding policy. Groups provide a stable binding point — membership can be managed independently of the Terraform module by adding entity aliases to groups.

---

## Data Flow

```mermaid
sequenceDiagram
    participant Service
    participant Vault
    participant Policy
    participant Key

    Service->>Vault: Authenticate (AppRole / K8s / OIDC)
    Vault-->>Service: Vault Token (with policies attached)
    Service->>Vault: POST /transit/payments/encrypt/card-data
    Vault->>Policy: Check token policies include encrypt permission
    Policy-->>Vault: Allowed
    Vault->>Key: Encrypt plaintext with current key version
    Key-->>Vault: Ciphertext (vault:v1:...)
    Vault-->>Service: Ciphertext response
```

---

## Namespace Isolation (Vault Enterprise)

When using Vault Enterprise, the `namespace` variable enables hard multi-tenancy. Each namespace has its own:

- Auth methods
- Policies
- Secrets engines
- Identity entities

The `namespace` variable is passed to all Vault resources in the module, ensuring all objects are created within the correct namespace boundary.

---

## Scaling Considerations

| Concern | Approach |
|---|---|
| **Key sprawl** | Use meaningful key names; avoid one key per record |
| **Policy sprawl** | Use the four-policy model (encrypt/decrypt/rotate/admin); avoid custom one-off policies |
| **Engine sprawl** | Use one engine per service/tenant, not one engine per key |
| **Rotation overhead** | Use `auto_rotate_period`; monitor `latest_version` and `min_decryption_version` drift |
| **Performance** | Transit is in-memory; it scales with Vault cluster capacity, not storage |

---

## Failure Scenarios

| Scenario | Impact | Mitigation |
|---|---|---|
| Vault cluster unavailable | All encrypt/decrypt operations fail | HA Vault cluster with 3+ nodes |
| Key version mismatch | Decryption fails for old ciphertext | Set `min_decryption_version` conservatively; don't advance too quickly |
| Accidental key deletion | Permanent data loss | `deletion_allowed = false` (default) |
| Terraform state corruption | Drift between state and Vault | Use versioned, encrypted remote state backend |
| Namespace misconfiguration | Resources created in wrong namespace | Validate `namespace` variable in CI |

---

## Future Roadmap

- [ ] Sub-module for key rotation runbook automation
- [ ] Vault Agent configuration examples for application-level integration
- [ ] Kubernetes auth method integration example
- [ ] Terraform Cloud workspace-per-environment example
- [ ] Key inventory dashboard (Prometheus metrics integration)
- [ ] Automated compliance check (NIST SP 800-57 key expiry validation)
