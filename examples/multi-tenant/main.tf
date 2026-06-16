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
# Tenant: payments
# Isolated Transit engine for the payments service
# ---------------------------------------------------------------------------

module "transit_payments" {
  source = "../../"

  engine_path = "transit/payments"
  description = "Transit engine for the payments service (tenant: payments)"

  keys = {
    "card-data" = {
      type                   = "aes256-gcm96"
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      min_decryption_version = 1
      min_encryption_version = 0
      auto_rotate_period     = 7776000 # 90 days in seconds
    }
    "api-token" = {
      type             = "aes256-gcm96"
      deletion_allowed = false
      exportable       = false
      auto_rotate_period = 2592000 # 30 days
    }
  }

  enable_policies = true
  enable_groups   = true

  tags = {
    tenant      = "payments"
    environment = "production"
    team        = "platform"
  }
}

# ---------------------------------------------------------------------------
# Tenant: identity
# Isolated Transit engine for the identity/authentication service
# ---------------------------------------------------------------------------

module "transit_identity" {
  source = "../../"

  engine_path = "transit/identity"
  description = "Transit engine for the identity service (tenant: identity)"

  keys = {
    "user-pii" = {
      type                   = "aes256-gcm96"
      deletion_allowed       = false
      exportable             = false
      allow_plaintext_backup = false
      min_decryption_version = 1
      auto_rotate_period     = 7776000 # 90 days
    }
    "jwt-signing" = {
      type             = "ecdsa-p384"
      deletion_allowed = false
      exportable       = false
    }
  }

  enable_policies = true
  enable_groups   = true

  tags = {
    tenant      = "identity"
    environment = "production"
    team        = "platform"
  }
}

# ---------------------------------------------------------------------------
# Tenant: analytics
# Analytics service — read-heavy, no key rotation requirement
# ---------------------------------------------------------------------------

module "transit_analytics" {
  source = "../../"

  engine_path = "transit/analytics"
  description = "Transit engine for the analytics service (tenant: analytics)"

  keys = {
    "event-data" = {
      type             = "aes256-gcm96"
      deletion_allowed = false
      exportable       = false
    }
  }

  enable_policies = true
  enable_groups   = false

  tags = {
    tenant      = "analytics"
    environment = "production"
    team        = "data"
  }
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------

output "payments_engine_path" {
  value = module.transit_payments.engine_path
}

output "payments_policy_names" {
  value = module.transit_payments.policy_names
}

output "identity_engine_path" {
  value = module.transit_identity.engine_path
}

output "analytics_engine_path" {
  value = module.transit_analytics.engine_path
}
