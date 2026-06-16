# ------------------------------------------------------------------------------
# Transit Engine Mount
# ------------------------------------------------------------------------------

resource "vault_mount" "transit" {
  path        = var.engine_path
  type        = "transit"
  description = var.description

  default_lease_ttl_seconds = local.ttl_seconds[var.default_lease_ttl]
  max_lease_ttl_seconds     = local.ttl_seconds[var.max_lease_ttl]

  namespace = var.namespace
}

# ------------------------------------------------------------------------------
# Transit Keys
# ------------------------------------------------------------------------------

resource "vault_transit_secret_backend_key" "keys" {
  for_each = var.keys

  backend = vault_mount.transit.path
  name    = each.key

  type                   = each.value.type
  deletion_allowed       = each.value.deletion_allowed
  exportable             = each.value.exportable
  allow_plaintext_backup = each.value.allow_plaintext_backup
  min_decryption_version = each.value.min_decryption_version
  min_encryption_version = each.value.min_encryption_version
  auto_rotate_period     = each.value.auto_rotate_period
  convergent_encryption  = each.value.convergent_encryption
  derived                = each.value.derived

  namespace = var.namespace
}

# ------------------------------------------------------------------------------
# ACL Policies
# ------------------------------------------------------------------------------

resource "vault_policy" "encrypt" {
  for_each = var.enable_policies ? var.keys : {}

  name      = "${var.engine_path}-${each.key}-encrypt"
  namespace = var.namespace

  policy = <<-EOT
    # Encrypt-only policy for key: ${each.key}
    # Engine path: ${var.engine_path}
    # Managed by Terraform — do not edit manually

    path "${var.engine_path}/encrypt/${each.key}" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/keys/${each.key}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_policy" "decrypt" {
  for_each = var.enable_policies ? var.keys : {}

  name      = "${var.engine_path}-${each.key}-decrypt"
  namespace = var.namespace

  policy = <<-EOT
    # Decrypt-only policy for key: ${each.key}
    # Engine path: ${var.engine_path}
    # Managed by Terraform — do not edit manually

    path "${var.engine_path}/decrypt/${each.key}" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/keys/${each.key}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_policy" "rotate" {
  for_each = var.enable_policies ? var.keys : {}

  name      = "${var.engine_path}-${each.key}-rotate"
  namespace = var.namespace

  policy = <<-EOT
    # Rotate policy for key: ${each.key}
    # Engine path: ${var.engine_path}
    # Managed by Terraform — do not edit manually

    path "${var.engine_path}/keys/${each.key}/rotate" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/keys/${each.key}/config" {
      capabilities = ["read", "update"]
    }

    path "${var.engine_path}/keys/${each.key}" {
      capabilities = ["read"]
    }
  EOT
}

resource "vault_policy" "admin" {
  for_each = var.enable_policies ? var.keys : {}

  name      = "${var.engine_path}-${each.key}-admin"
  namespace = var.namespace

  policy = <<-EOT
    # Admin policy for key: ${each.key}
    # Engine path: ${var.engine_path}
    # Managed by Terraform — do not edit manually

    path "${var.engine_path}/encrypt/${each.key}" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/decrypt/${each.key}" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/rewrap/${each.key}" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/rotate/${each.key}" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/keys/${each.key}" {
      capabilities = ["read", "update", "delete"]
    }

    path "${var.engine_path}/keys/${each.key}/config" {
      capabilities = ["read", "update"]
    }

    path "${var.engine_path}/keys/${each.key}/rotate" {
      capabilities = ["update"]
    }

    path "${var.engine_path}/keys/${each.key}/trim" {
      capabilities = ["update"]
    }
    ${lookup(var.additional_policy_rules, each.key, "")}
  EOT
}

# ------------------------------------------------------------------------------
# Identity Groups (optional)
# ------------------------------------------------------------------------------

resource "vault_identity_group" "encrypt" {
  for_each = var.enable_groups ? var.keys : {}

  name     = "${var.engine_path}-${each.key}-encrypt"
  type     = "internal"
  policies = [vault_policy.encrypt[each.key].name]

  metadata = merge(
    {
      key         = each.key
      engine_path = var.engine_path
      role        = "encrypt"
    },
    var.tags,
    lookup(var.group_metadata, "${each.key}-encrypt", {})
  )

  namespace = var.namespace
}

resource "vault_identity_group" "decrypt" {
  for_each = var.enable_groups ? var.keys : {}

  name     = "${var.engine_path}-${each.key}-decrypt"
  type     = "internal"
  policies = [vault_policy.decrypt[each.key].name]

  metadata = merge(
    {
      key         = each.key
      engine_path = var.engine_path
      role        = "decrypt"
    },
    var.tags,
    lookup(var.group_metadata, "${each.key}-decrypt", {})
  )

  namespace = var.namespace
}

resource "vault_identity_group" "rotate" {
  for_each = var.enable_groups ? var.keys : {}

  name     = "${var.engine_path}-${each.key}-rotate"
  type     = "internal"
  policies = [vault_policy.rotate[each.key].name]

  metadata = merge(
    {
      key         = each.key
      engine_path = var.engine_path
      role        = "rotate"
    },
    var.tags,
    lookup(var.group_metadata, "${each.key}-rotate", {})
  )

  namespace = var.namespace
}

resource "vault_identity_group" "admin" {
  for_each = var.enable_groups ? var.keys : {}

  name     = "${var.engine_path}-${each.key}-admin"
  type     = "internal"
  policies = [vault_policy.admin[each.key].name]

  metadata = merge(
    {
      key         = each.key
      engine_path = var.engine_path
      role        = "admin"
    },
    var.tags,
    lookup(var.group_metadata, "${each.key}-admin", {})
  )

  namespace = var.namespace
}

# ------------------------------------------------------------------------------
# Locals
# ------------------------------------------------------------------------------

locals {
  # Convert common TTL strings to seconds for the vault_mount resource.
  # The vault provider accepts integer seconds for lease TTL fields.
  ttl_seconds = {
    "1h"    = 3600
    "8h"    = 28800
    "24h"   = 86400
    "168h"  = 604800
    "720h"  = 2592000
    "768h"  = 2764800
    "8760h" = 31536000
  }
}
