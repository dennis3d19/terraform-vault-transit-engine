# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

---

## [1.0.0] - 2024-01-01

### Added

- Initial release of the `terraform-vault-transit-engine` module
- Transit engine mount management via `vault_mount`
- Multiple encryption key type support: `aes256-gcm96`, `aes128-gcm96`, `chacha20-poly1305`, `rsa-2048`, `rsa-3072`, `rsa-4096`, `ecdsa-p256`, `ecdsa-p384`, `ecdsa-p521`, `ed25519`
- Key lifecycle configuration: `deletion_allowed`, `exportable`, `allow_plaintext_backup`, `min_decryption_version`, `min_encryption_version`, `auto_rotate_period`
- ACL policy generation: `encrypt`, `decrypt`, `rotate`, `admin` policy types per key
- Identity group management for RBAC (`enable_groups = true`)
- Vault namespace support for Enterprise multi-tenancy
- DTAP environment examples (`examples/dtap/`)
- Multi-tenant configuration examples (`examples/multi-tenant/`)
- Enterprise full-configuration example (`examples/enterprise/`)
- Basic usage example (`examples/basic/`)
- Python test suite in `tests/`
- GitHub Actions CI pipeline (`.github/workflows/validate.yml`)
- Pre-commit hooks configuration (`.pre-commit-config.yaml`)
- `tflint`, `checkov`, `detect-secrets` integration
- Architecture documentation with Mermaid diagrams
- Security considerations documentation
- Design decisions documentation

### Security

- All keys default to `deletion_allowed = false`
- `exportable` and `allow_plaintext_backup` default to `false`
- ACL policies enforce least-privilege per operation type
- Convergent encryption disabled by default

---

[Unreleased]: https://github.com/dennis3d19/terraform-vault-transit-engine/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/dennis3d19/terraform-vault-transit-engine/releases/tag/v1.0.0
