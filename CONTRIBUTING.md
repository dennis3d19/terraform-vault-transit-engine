# Contributing

Thank you for your interest in contributing to **terraform-vault-transit-engine**!

This document outlines the process for contributing changes, reporting bugs, and proposing new features.

---

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#getting-started)
- [Development Workflow](#development-workflow)
- [Pull Request Process](#pull-request-process)
- [Coding Standards](#coding-standards)
- [Commit Messages](#commit-messages)
- [Reporting Bugs](#reporting-bugs)
- [Proposing Features](#proposing-features)

---

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](https://www.contributor-covenant.org/version/2/1/code_of_conduct/).
Please be respectful and professional in all interactions.

---

## Getting Started

### Prerequisites

```bash
# macOS
brew install pre-commit terraform tflint checkov python3

# Python dependencies
pip install -r tests/requirements.txt

# Install pre-commit hooks
pre-commit install
pre-commit install --hook-type commit-msg
```

### Fork and Clone

```bash
git clone https://github.com/<your-username>/terraform-vault-transit-engine.git
cd terraform-vault-transit-engine
pre-commit install
```

---

## Development Workflow

```bash
# 1. Create a feature branch
git checkout -b feat/my-feature

# 2. Make changes

# 3. Format code
make fmt

# 4. Validate
make validate
make lint

# 5. Security scan
make security

# 6. Run tests
make test

# 7. Run all pre-commit hooks
make pre-commit

# 8. Commit and push
git add .
git commit -m "feat: add my feature"
git push origin feat/my-feature
```

---

## Pull Request Process

1. **Fork** the repository and create your branch from `main`.
2. Ensure all pre-commit hooks pass locally before opening a PR.
3. Ensure all GitHub Actions checks pass.
4. Update `CHANGELOG.md` under the `[Unreleased]` section.
5. Update documentation (README, docs/) if your change affects behaviour.
6. Request a review from a CODEOWNER.
7. Squash commits before merging (maintainer may do this).

### PR Title Convention

Follow [Conventional Commits](https://www.conventionalcommits.org/):

```
feat: add convergent encryption support
fix: correct min_decryption_version default
docs: update multi-tenant architecture diagram
chore: bump vault provider to 3.21.0
refactor: extract key submodule
test: add dtap environment tests
```

---

## Coding Standards

### Terraform

- Run `terraform fmt -recursive` before committing.
- All variables must have `description` and `type`.
- All outputs must have `description`.
- Use `sensitive = true` for outputs containing key material.
- Avoid hardcoded values; use variables with sensible defaults.
- Group related resources with comments.

### Python Tests

- Use `pytest` as the test framework.
- Tests live in `tests/`.
- Name test files `test_*.py`.
- Each test should be independent and idempotent.

### YAML

- Use 2-space indentation.
- Maximum line length: 120 characters.
- Run `yamllint` before committing.

---

## Commit Messages

Follow [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/):

```
<type>(<scope>): <description>

[optional body]

[optional footer]
```

**Types**: `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `perf`, `ci`, `build`, `revert`

**Scope**: module component or area, e.g. `keys`, `policies`, `groups`, `examples`, `ci`

---

## Reporting Bugs

Please open a [GitHub Issue](../../issues/new?template=bug_report.md) with:

- Terraform version
- Vault version
- Module version
- Minimal reproduction configuration
- Expected vs actual behaviour
- Error messages / logs

---

## Proposing Features

Please open a [GitHub Issue](../../issues/new?template=feature_request.md) with:

- Problem statement
- Proposed solution
- Alternatives considered
- Additional context

---

## Security Vulnerabilities

**Do not open public issues for security vulnerabilities.**
See [SECURITY.md](SECURITY.md) for the responsible disclosure process.

---

Thank you for contributing!
