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
  # VAULT_ADDR      - Vault server address
  # VAULT_TOKEN     - Vault token
  # VAULT_NAMESPACE - Vault Enterprise namespace (optional)
}

# ---------------------------------------------------------------------------
# Full Enterprise Configuration
# Demonstrates:
# - Multiple service engines
# - Multiple key types (AES, ECDSA, RSA, Ed25519)
# - Key rotation policies
# - Identity groups
# - Additional policy rules
# - Resource tagging
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Platform secrets engine
# Core platform services encryption
# ---------------------------------------------------------------------------

module "transit_platform" {
  source = "../../"

  engine_path = "transit/platform"
  description = "Platform core encryption engine (enterprise)"

  keys = {
    "db-credentials" = {
      type                   = "aes256-gcm96"
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      min_decryption_version = 1
      min_encryption_version = 0
      auto_rotate_period     = 7776000 # 90 days
    }
    "session-tokens" = {
      type                   = "chacha20-poly1305"
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      auto_rotate_period     = 2592000 # 30 days
    }
    "config-secrets" = {
      type             = "aes256-gcm96"
      deletion_allowed = false
      exportable       = false
      auto_rotate_period = 15552000 # 180 days
    }
  }

  enable_policies = true
  enable_groups   = true

  tags = {
    team        = "platform-engineering"
    environment = "production"
    cost_centre = "INFRA-001"
    managed_by  = "terraform"
  }

  additional_policy_rules = {
    "db-credentials" = <<-POLICY
      # Allow reading key version information
      path "transit/platform/keys/db-credentials/trim" {
        capabilities = ["update"]
      }
    POLICY
  }
}

# ---------------------------------------------------------------------------
# Cryptographic signing engine
# Asymmetric keys for document signing and JWT issuance
# ---------------------------------------------------------------------------

module "transit_signing" {
  source = "../../"

  engine_path = "transit/signing"
  description = "Cryptographic signing engine (enterprise)"

  keys = {
    "document-signing" = {
      type             = "rsa-4096"
      deletion_allowed = false
      exportable       = false
    }
    "jwt-issuer" = {
      type             = "ecdsa-p384"
      deletion_allowed = false
      exportable       = false
    }
    "api-signing" = {
      type             = "ed25519"
      deletion_allowed = false
      exportable       = false
    }
  }

  enable_policies = true
  enable_groups   = true

  tags = {
    team        = "security-engineering"
    environment = "production"
    cost_centre = "SEC-001"
    managed_by  = "terraform"
  }
}

# ---------------------------------------------------------------------------
# Data protection engine
# PII and sensitive data encryption
# ---------------------------------------------------------------------------

module "transit_data_protection" {
  source = "../../"

  engine_path = "transit/data-protection"
  description = "Data protection engine for PII and sensitive data (enterprise)"

  keys = {
    "pii-encryption" = {
      type                   = "aes256-gcm96"
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      min_decryption_version = 1
      auto_rotate_period     = 7776000 # 90 days
    }
    "financial-data" = {
      type                   = "aes256-gcm96"
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      min_decryption_version = 1
      auto_rotate_period     = 7776000 # 90 days
    }
    "health-records" = {
      type                   = "aes256-gcm96"
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      min_decryption_version = 1
      auto_rotate_period     = 7776000 # 90 days
    }
  }

  enable_policies = true
  enable_groups   = true

  tags = {
    team           = "data-governance"
    environment    = "production"
    classification = "confidential"
    cost_centre    = "DATA-001"
    managed_by     = "terraform"
  }
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------

output "platform_engine_path" {
  description = "Platform Transit engine path."
  value       = module.transit_platform.engine_path
}

output "platform_policy_names" {
  description = "Platform ACL policy names."
  value       = module.transit_platform.policy_names
}

output "signing_engine_path" {
  description = "Signing Transit engine path."
  value       = module.transit_signing.engine_path
}

output "signing_key_names" {
  description = "Signing key names."
  value       = module.transit_signing.key_names
}

output "data_protection_engine_path" {
  description = "Data protection Transit engine path."
  value       = module.transit_data_protection.engine_path
}

output "data_protection_group_ids" {
  description = "Data protection identity group IDs."
  value       = module.transit_data_protection.group_ids
}
