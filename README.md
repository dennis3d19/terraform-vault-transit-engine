# terraform-vault-transit-engine

[![Validate](https://github.com/dennis3d19/terraform-vault-transit-engine/actions/workflows/validate.yml/badge.svg)](https://github.com/dennis3d19/terraform-vault-transit-engine/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![pre-commit](https://img.shields.io/badge/pre--commit-enabled-brightgreen?logo=pre-commit)](https://github.com/pre-commit/pre-commit)

Terraform module for managing HashiCorp Vault Transit Engine, encryption keys, policies, and multi-tenant configurations.

---

## Background

This repository is a clean-room implementation built to demonstrate technologies, patterns, architecture, and automation used in professional environments.

The original work was performed for employers and clients and cannot be published due to confidentiality and intellectual property restrictions.

No client code, client data, internal documentation, or proprietary configurations are included.

---

## What This Demonstrates

This repository demonstrates the following professional skills:

| Skill | Description |
|---|---|
| **Terraform Module Design** | Reusable, composable module structure with sub-modules for keys and policies |
| **HashiCorp Vault** | Transit Engine configuration, key lifecycle management, and ACL policies |
| **Security Engineering** | Least-privilege RBAC, deletion protection, key rotation policies, exportable-key controls |
| **Multi-Tenancy** | Namespace-aware configurations supporting independent tenant isolation |
| **DTAP Environments** | Dev, Test, Acceptance, Production environment segregation via workspace-aware variables |
| **CI/CD Automation** | GitHub Actions pipeline with linting, validation, security scanning, and artifact generation |
| **Pre-commit Hooks** | Automated code quality gates: `terraform fmt`, `tflint`, `checkov`, `detect-secrets`, `yamllint` |
| **Infrastructure Testing** | Python-based tests using `tftest` to validate module behaviour without live Vault |
| **Documentation** | Mermaid architecture diagrams, design decisions, trade-offs, and operational runbooks |
| **Open Source Practices** | CODEOWNERS, CONTRIBUTING guide, CHANGELOG, SECURITY policy, and semantic versioning |

---

## Table of Contents

- [Architecture](#architecture)
- [Features](#features)
- [Requirements](#requirements)
- [Usage](#usage)
- [Module Inputs](#module-inputs)
- [Module Outputs](#module-outputs)
- [Examples](#examples)
- [Security Considerations](#security-considerations)
- [Development](#development)
- [Changelog](#changelog)
- [License](#license)

---

## Architecture

### High-Level Design

```mermaid
graph TB
    subgraph "Vault Cluster"
        VaultEngine["Transit Engine<br/>(vault_mount)"]
        subgraph "Keys"
            K1["aes256-gcm96 key<br/>(default)"]
            K2["rsa-4096 key<br/>(signing)"]
            K3["ecdsa-p384 key<br/>(jwt)"]
        end
        subgraph "Policies"
            P_encrypt["encrypt-only policy"]
            P_decrypt["decrypt-only policy"]
            P_admin["admin policy"]
            P_rotate["rotate policy"]
        end
        subgraph "Auth / Identity"
            GrpEnc["encrypt group"]
            GrpDec["decrypt group"]
            GrpAdm["admin group"]
        end
    end

    VaultEngine --> K1
    VaultEngine --> K2
    VaultEngine --> K3
    K1 --> P_encrypt
    K1 --> P_decrypt
    K1 --> P_admin
    K1 --> P_rotate
    P_encrypt --> GrpEnc
    P_decrypt --> GrpDec
    P_admin --> GrpAdm
```

### Multi-Tenant Architecture

```mermaid
graph LR
    subgraph "Vault Namespace: tenant-a"
        TA_Engine["Transit Engine<br/>transit/tenant-a"]
        TA_Keys["Keys"]
        TA_Policies["Policies"]
    end
    subgraph "Vault Namespace: tenant-b"
        TB_Engine["Transit Engine<br/>transit/tenant-b"]
        TB_Keys["Keys"]
        TB_Policies["Policies"]
    end
    subgraph "Vault Namespace: tenant-c"
        TC_Engine["Transit Engine<br/>transit/tenant-c"]
        TC_Keys["Keys"]
        TC_Policies["Policies"]
    end

    TF["Terraform<br/>(this module)"] --> TA_Engine
    TF --> TB_Engine
    TF --> TC_Engine
```

### DTAP Environment Model

```mermaid
graph TD
    subgraph "Development"
        DEV_V["Vault Dev<br/>vault-dev.internal"]
        DEV_M["Module Instance<br/>deletion_allowed=true<br/>exportable=true"]
    end
    subgraph "Test"
        TST_V["Vault Test<br/>vault-test.internal"]
        TST_M["Module Instance<br/>deletion_allowed=false<br/>exportable=false"]
    end
    subgraph "Acceptance"
        ACC_V["Vault Acceptance<br/>vault-acc.internal"]
        ACC_M["Module Instance<br/>deletion_allowed=false<br/>exportable=false"]
    end
    subgraph "Production"
        PRD_V["Vault Production<br/>vault-prd.internal"]
        PRD_M["Module Instance<br/>deletion_allowed=false<br/>exportable=false<br/>min_decryption_version=2"]
    end

    DEV_M --> DEV_V
    TST_M --> TST_V
    ACC_M --> ACC_V
    PRD_M --> PRD_V
```

### Key Lifecycle

```mermaid
stateDiagram-v2
    [*] --> Active: key created
    Active --> Rotating: rotate triggered
    Rotating --> Active: new version promoted
    Active --> MinDecryptionVersionBump: old versions retired
    MinDecryptionVersionBump --> Active: versions pruned
    Active --> Archived: deletion_allowed=true
    Archived --> [*]: destroy
```

---

## Features

- **Multiple key types**: `aes256-gcm96`, `aes128-gcm96`, `chacha20-poly1305`, `rsa-2048`, `rsa-3072`, `rsa-4096`, `ecdsa-p256`, `ecdsa-p384`, `ecdsa-p521`, `ed25519`
- **Multi-tenant**: Isolated engine paths per tenant, independent key and policy namespacing
- **DTAP-aware**: Environment-scoped defaults with overridable key behaviours
- **Key rotation**: Automatic rotation period and minimum decryption version enforcement
- **Deletion protection**: `deletion_allowed` defaults to `false`; explicit opt-in required
- **Exportable keys**: `exportable` and `allow_plaintext_backup` are `false` by default
- **Encryption policies**: Granular ACL policies for encrypt-only, decrypt-only, rotate, and admin operations
- **RBAC**: Identity groups mapped to policies; least-privilege design throughout
- **Convergent encryption**: Optional convergent encryption support for deterministic outputs

---

## Requirements

| Dependency | Version |
|---|---|
| Terraform | `>= 1.5.0` |
| hashicorp/vault provider | `>= 3.20.0` |
| Vault | `>= 1.13.0` |

---

## Usage

### Minimal Example

```hcl
module "transit" {
  source = "github.com/dennis3d19/terraform-vault-transit-engine"

  engine_path   = "transit"
  keys = {
    "app-encryption-key" = {
      type = "aes256-gcm96"
    }
  }
}
```

### Multi-Key Example

```hcl
module "transit" {
  source = "github.com/dennis3d19/terraform-vault-transit-engine"

  engine_path   = "transit/payments"
  description   = "Payment service encryption engine"

  keys = {
    "card-data" = {
      type                  = "aes256-gcm96"
      deletion_allowed      = false
      exportable            = false
      allow_plaintext_backup = false
      min_decryption_version = 1
      min_encryption_version = 0
      auto_rotate_period     = 7776000  # 90 days
    }
    "signing-key" = {
      type             = "ecdsa-p384"
      deletion_allowed = false
      exportable       = false
    }
  }

  enable_policies = true
  enable_groups   = true
}
```

---

## Module Inputs

| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `engine_path` | Mount path for the Transit engine | `string` | `"transit"` | no |
| `description` | Human-readable description for the engine mount | `string` | `""` | no |
| `default_lease_ttl` | Default lease TTL for the engine | `string` | `"768h"` | no |
| `max_lease_ttl` | Max lease TTL for the engine | `string` | `"8760h"` | no |
| `keys` | Map of Transit key definitions | `map(object({...}))` | `{}` | yes |
| `enable_policies` | Whether to create Vault ACL policies | `bool` | `true` | no |
| `enable_groups` | Whether to create Vault identity groups | `bool` | `false` | no |
| `namespace` | Vault namespace (Enterprise only) | `string` | `null` | no |
| `tags` | Tags to add to Vault key metadata descriptions | `map(string)` | `{}` | no |

See [variables.tf](variables.tf) for the complete, annotated variable definitions.

---

## Module Outputs

| Name | Description |
|---|---|
| `engine_path` | Configured Transit engine mount path |
| `key_names` | List of all managed key names |
| `key_ids` | Map of key name to Vault resource ID |
| `policy_names` | Map of key name to associated policy names |
| `group_ids` | Map of group name to Vault identity group ID |

See [outputs.tf](outputs.tf) for full output definitions.

---

## Examples

| Example | Description |
|---|---|
| [basic](examples/basic/) | Minimal single-key configuration |
| [multi-tenant](examples/multi-tenant/) | Multiple isolated tenant engines |
| [dtap](examples/dtap/) | DTAP environment configuration |
| [enterprise](examples/enterprise/) | Full enterprise configuration with groups, namespaces |

---

## Security Considerations

See [docs/SECURITY_CONSIDERATIONS.md](docs/SECURITY_CONSIDERATIONS.md) for a full security analysis.

Summary:

- All keys default to `deletion_allowed = false`
- `exportable` and `allow_plaintext_backup` default to `false`
- ACL policies follow least-privilege: separate encrypt-only, decrypt-only, rotate, and admin paths
- Convergent encryption is disabled by default (deterministic ciphertext leaks correlation data)
- `min_decryption_version` should be advanced after key rotation to limit exposure of old key material
- Vault audit logging must be enabled separately; this module does not manage audit devices
- Vault namespaces (Enterprise) provide hard multi-tenancy boundaries

---

## Development

### Prerequisites

```bash
brew install pre-commit terraform tflint checkov python3
pip install detect-secrets pytest python-hcl2 tftest
pre-commit install
```

### Available Make Targets

```bash
make help           # Show all targets
make fmt            # Run terraform fmt
make validate       # Run terraform validate
make lint           # Run tflint
make security       # Run checkov
make test           # Run pytest suite
make docs           # Regenerate terraform-docs
make pre-commit     # Run all pre-commit hooks
make clean          # Remove generated artifacts
```

### Running Tests

```bash
cd tests/
pip install -r requirements.txt
pytest -v
```

---

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

---

## License

[MIT](LICENSE) © dennis3d19
