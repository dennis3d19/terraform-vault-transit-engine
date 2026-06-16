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
  # VAULT_ADDR   - Vault server address (e.g. https://vault.example.internal:8200)
  # VAULT_TOKEN  - Vault token
  # Or use alternative auth methods: VAULT_ROLE_ID + VAULT_SECRET_ID for AppRole
}

module "transit" {
  source = "../../"

  engine_path = "transit"
  description = "Basic Transit Engine example"

  keys = {
    "app-data-key" = {
      type             = "aes256-gcm96"
      deletion_allowed = false
      exportable       = false
    }
  }

  enable_policies = true
  enable_groups   = false
}

output "engine_path" {
  value = module.transit.engine_path
}

output "key_names" {
  value = module.transit.key_names
}

output "policy_names" {
  value = module.transit.policy_names
}
