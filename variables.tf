# ------------------------------------------------------------------------------
# Transit Engine Mount
# ------------------------------------------------------------------------------

variable "engine_path" {
  description = "Mount path for the Vault Transit secrets engine. Must be unique within the Vault cluster."
  type        = string
  default     = "transit"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9/_-]*$", var.engine_path))
    error_message = "engine_path must start with a lowercase letter or digit and contain only lowercase letters, digits, hyphens, underscores, or forward slashes."
  }
}

variable "description" {
  description = "Human-readable description for the Transit engine mount."
  type        = string
  default     = "Vault Transit Engine managed by Terraform"
}

variable "default_lease_ttl" {
  description = "Default lease TTL for the Transit engine (e.g. '768h', '32d'). Defaults to 32 days."
  type        = string
  default     = "768h"
}

variable "max_lease_ttl" {
  description = "Maximum lease TTL for the Transit engine (e.g. '8760h', '365d'). Defaults to 1 year."
  type        = string
  default     = "8760h"
}

variable "namespace" {
  description = "Vault namespace for the engine mount. Requires Vault Enterprise. Leave null for community edition."
  type        = string
  default     = null
}

# ------------------------------------------------------------------------------
# Transit Keys
# ------------------------------------------------------------------------------

variable "keys" {
  description = <<-EOT
    Map of Transit key definitions. Key name is used as the Vault key name.
    Supports the following attributes per key:

    - type                   (string)  Key type. Default: "aes256-gcm96".
    - deletion_allowed        (bool)    Allow key deletion. Default: false.
    - exportable              (bool)    Allow key material export. Default: false.
    - allow_plaintext_backup  (bool)    Allow plaintext backup. Default: false.
    - min_decryption_version  (number)  Minimum key version for decryption. Default: 1.
    - min_encryption_version  (number)  Minimum key version for encryption (0 = latest). Default: 0.
    - auto_rotate_period      (number)  Automatic rotation period in seconds (0 = disabled). Default: 0.
    - convergent_encryption   (bool)    Enable convergent encryption (requires derived=true). Default: false.
    - derived                 (bool)    Derive unique keys per context (required for convergent). Default: false.

    Supported key types:
      aes256-gcm96, aes128-gcm96, chacha20-poly1305,
      rsa-2048, rsa-3072, rsa-4096,
      ecdsa-p256, ecdsa-p384, ecdsa-p521,
      ed25519
  EOT
  type = map(object({
    type                   = optional(string, "aes256-gcm96")
    deletion_allowed       = optional(bool, false)
    exportable             = optional(bool, false)
    allow_plaintext_backup = optional(bool, false)
    min_decryption_version = optional(number, 1)
    min_encryption_version = optional(number, 0)
    auto_rotate_period     = optional(number, 0)
    convergent_encryption  = optional(bool, false)
    derived                = optional(bool, false)
  }))
  default = {}

  validation {
    condition = alltrue([
      for k, v in var.keys : contains([
        "aes256-gcm96", "aes128-gcm96", "chacha20-poly1305",
        "rsa-2048", "rsa-3072", "rsa-4096",
        "ecdsa-p256", "ecdsa-p384", "ecdsa-p521",
        "ed25519"
      ], v.type)
    ])
    error_message = "Each key type must be one of: aes256-gcm96, aes128-gcm96, chacha20-poly1305, rsa-2048, rsa-3072, rsa-4096, ecdsa-p256, ecdsa-p384, ecdsa-p521, ed25519."
  }

  validation {
    condition = alltrue([
      for k, v in var.keys : v.min_decryption_version >= 0
    ])
    error_message = "min_decryption_version must be >= 0."
  }

  validation {
    condition = alltrue([
      for k, v in var.keys : v.min_encryption_version >= 0
    ])
    error_message = "min_encryption_version must be >= 0."
  }

  validation {
    condition = alltrue([
      for k, v in var.keys : !v.convergent_encryption || v.derived
    ])
    error_message = "convergent_encryption requires derived = true."
  }
}

# ------------------------------------------------------------------------------
# Policies
# ------------------------------------------------------------------------------

variable "enable_policies" {
  description = "Whether to create Vault ACL policies for encrypt, decrypt, rotate, and admin operations."
  type        = bool
  default     = true
}

variable "additional_policy_rules" {
  description = <<-EOT
    Map of key name to additional HCL policy rules to append to the generated
    admin policy. Allows extending default policies without overriding them.
    Example: { "my-key" = "path \"transit/keys/my-key/config\" { capabilities = [\"update\"] }" }
  EOT
  type    = map(string)
  default = {}
}

# ------------------------------------------------------------------------------
# Groups
# ------------------------------------------------------------------------------

variable "enable_groups" {
  description = "Whether to create Vault identity groups for encrypt, decrypt, rotate, and admin roles."
  type        = bool
  default     = false
}

variable "group_metadata" {
  description = "Map of key name to map of group metadata to attach to the created identity groups."
  type        = map(map(string))
  default     = {}
}

# ------------------------------------------------------------------------------
# Tags / Metadata
# ------------------------------------------------------------------------------

variable "tags" {
  description = "Map of tags to include in key descriptions as metadata context (e.g. team, environment, cost_centre)."
  type        = map(string)
  default     = {}
}
