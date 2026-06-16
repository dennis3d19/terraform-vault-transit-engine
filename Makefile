.DEFAULT_GOAL := help
SHELL := /bin/bash

TERRAFORM_VERSION ?= 1.9.0
PYTHON ?= python3

# Directories
ROOT_DIR := $(shell pwd)
EXAMPLES_DIR := $(ROOT_DIR)/examples
TESTS_DIR := $(ROOT_DIR)/tests

# Colours
GREEN  := $(shell tput -Txterm setaf 2)
YELLOW := $(shell tput -Txterm setaf 3)
WHITE  := $(shell tput -Txterm setaf 7)
RESET  := $(shell tput -Txterm sgr0)

# ==============================================================================
# Help
# ==============================================================================

.PHONY: help
help: ## Show available make targets
	@echo ''
	@echo 'Usage:'
	@echo '  ${YELLOW}make${RESET} ${GREEN}<target>${RESET}'
	@echo ''
	@echo 'Targets:'
	@awk 'BEGIN {FS = ":.*?## "} { \
		if (/^[a-zA-Z_-]+:.*?##.*$$/) { \
			printf "    ${YELLOW}%-20s${GREEN}%s${RESET}\n", $$1, $$2 \
		} \
	}' $(MAKEFILE_LIST)
	@echo ''

# ==============================================================================
# Formatting
# ==============================================================================

.PHONY: fmt
fmt: ## Run terraform fmt recursively
	@echo "$(GREEN)→ Running terraform fmt...$(RESET)"
	terraform fmt -recursive .

# ==============================================================================
# Validation
# ==============================================================================

.PHONY: init
init: ## Run terraform init for all configurations
	@echo "$(GREEN)→ Initialising module root...$(RESET)"
	terraform init -backend=false
	@echo "$(GREEN)→ Initialising examples/basic...$(RESET)"
	cd $(EXAMPLES_DIR)/basic && terraform init -backend=false
	@echo "$(GREEN)→ Initialising examples/multi-tenant...$(RESET)"
	cd $(EXAMPLES_DIR)/multi-tenant && terraform init -backend=false
	@echo "$(GREEN)→ Initialising examples/dtap...$(RESET)"
	cd $(EXAMPLES_DIR)/dtap && terraform init -backend=false
	@echo "$(GREEN)→ Initialising examples/enterprise...$(RESET)"
	cd $(EXAMPLES_DIR)/enterprise && terraform init -backend=false

.PHONY: validate
validate: init ## Run terraform validate for all configurations
	@echo "$(GREEN)→ Validating module root...$(RESET)"
	terraform validate
	@echo "$(GREEN)→ Validating examples/basic...$(RESET)"
	cd $(EXAMPLES_DIR)/basic && terraform validate
	@echo "$(GREEN)→ Validating examples/multi-tenant...$(RESET)"
	cd $(EXAMPLES_DIR)/multi-tenant && terraform validate
	@echo "$(GREEN)→ Validating examples/dtap...$(RESET)"
	cd $(EXAMPLES_DIR)/dtap && terraform validate
	@echo "$(GREEN)→ Validating examples/enterprise...$(RESET)"
	cd $(EXAMPLES_DIR)/enterprise && terraform validate
	@echo "$(GREEN)✓ All Terraform configurations validated$(RESET)"

# ==============================================================================
# Linting
# ==============================================================================

.PHONY: lint
lint: lint-terraform lint-yaml lint-markdown lint-shell ## Run all linters

.PHONY: lint-terraform
lint-terraform: ## Run tflint
	@echo "$(GREEN)→ Running tflint...$(RESET)"
	tflint --init
	tflint --config .tflint.hcl --recursive

.PHONY: lint-yaml
lint-yaml: ## Run yamllint
	@echo "$(GREEN)→ Running yamllint...$(RESET)"
	yamllint -c .yamllint.yml .

.PHONY: lint-markdown
lint-markdown: ## Run markdownlint
	@echo "$(GREEN)→ Running markdownlint...$(RESET)"
	markdownlint --config .markdownlint.yml "**/*.md"

.PHONY: lint-shell
lint-shell: ## Run shellcheck on all shell scripts
	@echo "$(GREEN)→ Running shellcheck...$(RESET)"
	@find . -name "*.sh" -not -path "./.git/*" -not -path "./.terraform/*" \
		| xargs --no-run-if-empty shellcheck --severity=warning \
		&& echo "$(GREEN)✓ shellcheck passed$(RESET)" \
		|| echo "$(YELLOW)⚠ No shell scripts found$(RESET)"

# ==============================================================================
# Security
# ==============================================================================

.PHONY: security
security: security-checkov security-secrets ## Run all security scans

.PHONY: security-checkov
security-checkov: ## Run checkov security scan
	@echo "$(GREEN)→ Running checkov...$(RESET)"
	checkov --directory . --framework terraform --quiet --compact

.PHONY: security-secrets
security-secrets: ## Run detect-secrets scan
	@echo "$(GREEN)→ Running detect-secrets...$(RESET)"
	detect-secrets scan \
		--exclude-files '.*\.tfvars\.example$$' \
		--exclude-files '.*\.baseline$$' \
		| $(PYTHON) -c "import json,sys; d=json.load(sys.stdin); \
		  r=d.get('results',{}); \
		  [print(f'  {f}:{s[\"line_number\"]} - {s[\"type\"]}') for f,ss in r.items() for s in ss] if r else print('No secrets detected.'); \
		  sys.exit(1 if r else 0)"

# ==============================================================================
# Testing
# ==============================================================================

.PHONY: test
test: ## Run pytest test suite
	@echo "$(GREEN)→ Running pytest...$(RESET)"
	cd $(TESTS_DIR) && pip install -q -r requirements.txt
	pytest $(TESTS_DIR) -v --tb=short

.PHONY: test-install
test-install: ## Install test dependencies
	pip install -r $(TESTS_DIR)/requirements.txt

# ==============================================================================
# Documentation
# ==============================================================================

.PHONY: docs
docs: ## Regenerate terraform-docs
	@echo "$(GREEN)→ Generating terraform-docs...$(RESET)"
	terraform-docs markdown table --sort-by required . > /tmp/terraform-docs-output.md
	@echo "$(GREEN)✓ terraform-docs written to /tmp/terraform-docs-output.md$(RESET)"

# ==============================================================================
# Pre-commit
# ==============================================================================

.PHONY: pre-commit
pre-commit: ## Run all pre-commit hooks
	@echo "$(GREEN)→ Running pre-commit hooks...$(RESET)"
	pre-commit run --all-files

.PHONY: pre-commit-update
pre-commit-update: ## Update pre-commit hook versions
	pre-commit autoupdate

# ==============================================================================
# Clean
# ==============================================================================

.PHONY: clean
clean: ## Remove generated Terraform artifacts
	@echo "$(GREEN)→ Cleaning .terraform directories...$(RESET)"
	find . -name ".terraform" -type d -not -path "./.git/*" | xargs rm -rf
	find . -name ".terraform.lock.hcl" -not -path "./.git/*" | xargs rm -f
	find . -name "terraform.tfstate*" -not -path "./.git/*" | xargs rm -f
	find . -name "*.tfplan" | xargs rm -f
	find . -name "__pycache__" -type d | xargs rm -rf
	find . -name ".pytest_cache" -type d | xargs rm -rf
	@echo "$(GREEN)✓ Clean complete$(RESET)"

# ==============================================================================
# All
# ==============================================================================

.PHONY: all
all: fmt validate lint security test ## Run fmt, validate, lint, security, and test
	@echo "$(GREEN)✓ All checks passed$(RESET)"
