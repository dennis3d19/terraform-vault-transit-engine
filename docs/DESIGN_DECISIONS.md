# Design Decisions

This document records the architectural and design decisions made during the development of this module, along with trade-offs and alternatives considered.

---

## DD-001: Four-Policy Model (encrypt / decrypt / rotate / admin)

**Status**: Accepted

### Context

Vault ACL policies must be scoped to specific capabilities. A single all-access policy for a key creates an over-privileged binding — services that only need to encrypt data should not be able to decrypt, rotate, or delete keys.

### Decision

Generate four separate policies per key:

1. **`encrypt`** — `update` on `transit/encrypt/<key>`
2. **`decrypt`** — `update` on `transit/decrypt/<key>`
3. **`rotate`** — `update` on `transit/keys/<key>/rotate` and `read`/`update` on config
4. **`admin`** — full lifecycle management

### Consequences

- **Positive**: Least-privilege by design; services hold only what they need
- **Positive**: Audit logs clearly show which role performed which operation
- **Negative**: Four policies per key creates more objects in Vault; mitigated by naming convention
- **Negative**: Consumers must know which policy to request; mitigated by identity groups and documentation

### Alternatives Considered

- **Single policy per key**: Rejected — violates least privilege
- **Path-based policy with glob**: Rejected — glob policies can inadvertently grant access to adjacent keys

---

## DD-002: `deletion_allowed = false` as Default

**Status**: Accepted

### Context

Vault Transit keys are permanent by default. Enabling deletion is an irreversible operation at the key level — once deleted, any data encrypted with that key cannot be recovered.

### Decision

Default `deletion_allowed = false` for all keys. Operators must explicitly set `deletion_allowed = true` and apply Terraform before destruction is possible.

### Consequences

- **Positive**: Prevents accidental data loss
- **Positive**: Forces deliberate change management for key lifecycle
- **Negative**: Slightly more friction for development environments (addressed by the DTAP example)

---

## DD-003: Engine Path as Tenant Boundary

**Status**: Accepted

### Context

Vault supports multi-tenancy through namespaces (Enterprise) and policy scoping (Community). For teams without Vault Enterprise, engine path isolation is the practical alternative.

### Decision

Use one engine path per tenant/service (e.g. `transit/payments`, `transit/identity`). Policies are scoped to the engine path, creating an isolation boundary enforced by Vault ACLs.

### Consequences

- **Positive**: Works on Vault Community Edition without Enterprise licensing
- **Positive**: Clear ownership boundary — each engine belongs to a specific team/service
- **Negative**: No cryptographic isolation — Vault admin can still access all engines. For true isolation, Vault Enterprise namespaces are required.

---

## DD-004: Optional Identity Groups

**Status**: Accepted

### Context

Vault identity groups provide a stable membership object that can be managed independently of Terraform. However, group management is only relevant for teams using Vault identity and may add unnecessary complexity for simple deployments.

### Decision

Make identity groups opt-in (`enable_groups = false` by default). Groups can be enabled for production deployments where RBAC through Vault identity is desired.

### Consequences

- **Positive**: Simpler default configuration
- **Positive**: Module is usable with minimal Vault permissions (no identity management required)
- **Negative**: Users must explicitly enable groups; documentation and examples must make this clear

---

## DD-005: TTL Conversion via Locals Map

**Status**: Accepted

### Context

The `vault_mount` resource requires `default_lease_ttl_seconds` and `max_lease_ttl_seconds` as integer seconds. Common TTL values are typically specified as duration strings (e.g. `768h`, `8760h`).

### Decision

Maintain a `ttl_seconds` locals map for common duration values and use it for the `vault_mount` resource. Variables accept string values for human readability.

### Consequences

- **Positive**: Variables are human-readable (`"768h"` vs `2764800`)
- **Negative**: Only pre-defined durations are supported; arbitrary durations would require a different approach (e.g. Terraform's `timeadd` function or explicit seconds input)

### Future Consideration

Accept seconds directly or use a validation + conversion approach for arbitrary durations.

---

## DD-006: No Vault Auth Method Management

**Status**: Accepted

### Context

Vault supports many authentication methods (AppRole, Kubernetes, AWS IAM, OIDC, etc.). Managing auth methods within this module would couple key management to authentication configuration, which has a different lifecycle and ownership.

### Decision

This module manages Transit engine resources only. Authentication method configuration is out of scope and should be managed by a separate module or configuration.

### Consequences

- **Positive**: Focused scope; module does one thing well
- **Positive**: Auth methods can be managed by a separate team (e.g. platform vs. security)
- **Negative**: Users must configure auth methods separately before policies are usable

---

## DD-007: Convergent Encryption Disabled by Default

**Status**: Accepted

### Context

Convergent encryption produces the same ciphertext for the same plaintext + context. This is useful for certain lookups but introduces a correlation risk: an attacker with access to multiple ciphertexts can determine if two records have the same plaintext.

### Decision

Default `convergent_encryption = false`. Explicitly require `derived = true` as a prerequisite (enforced by variable validation).

### Consequences

- **Positive**: Safe default; avoids inadvertent information leakage
- **Negative**: Lookups on encrypted fields require storing a secondary plaintext index (e.g. HMAC) — this complexity is the cost of non-deterministic encryption
