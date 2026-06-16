terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = ">= 3.20.0, < 5.0.0"
    }
  }
}

provider "vault" {
  # Configure via environment variables:
  # VAULT_ADDR  - Vault server address
  # VAULT_TOKEN - Vault token
}

# ---------------------------------------------------------------------------
# DTAP environment configuration
# Switch between environments by setting the 'environment' variable.
#
# Usage:
#   terraform apply -var="environment=dev"
#   terraform apply -var="environment=test"
#   terraform apply -var="environment=acc"
#   terraform apply -var="environment=prd"
# ---------------------------------------------------------------------------

variable "environment" {
  description = "Target DTAP environment: dev, test, acc, prd"
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "acc", "prd"], var.environment)
    error_message = "environment must be one of: dev, test, acc, prd"
  }
}

locals {
  # Per-environment configuration overrides
  env_config = {
    dev = {
      deletion_allowed       = true
      exportable             = true
      allow_plaintext_backup = true
      auto_rotate_period     = 0
      min_decryption_version = 1
    }
    test = {
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      auto_rotate_period     = 0
      min_decryption_version = 1
    }
    acc = {
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      auto_rotate_period     = 0
      min_decryption_version = 1
    }
    prd = {
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      auto_rotate_period     = 7776000 # 90 days
      min_decryption_version = 1
    }
  }

  cfg = local.env_config[var.environment]
}

module "transit" {
  source = "../../"

  engine_path = "transit/${var.environment}"
  description = "Transit engine — environment: ${var.environment}"

  keys = {
    "app-data" = {
      type                   = "aes256-gcm96"
      deletion_allowed       = local.cfg.deletion_allowed
      exportable             = local.cfg.exportable
      allow_plaintext_backup = local.cfg.allow_plaintext_backup
      auto_rotate_period     = local.cfg.auto_rotate_period
      min_decryption_version = local.cfg.min_decryption_version
    }
    "signing-key" = {
      type             = "ecdsa-p384"
      deletion_allowed = local.cfg.deletion_allowed
      exportable       = local.cfg.exportable
    }
  }

  enable_policies = true
  enable_groups   = var.environment == "prd" ? true : false

  tags = {
    environment = var.environment
    managed_by  = "terraform"
  }
}

output "engine_path" {
  value = module.transit.engine_path
}

output "environment" {
  value = var.environment
}

output "key_names" {
  value = module.transit.key_names
}
