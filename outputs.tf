output "engine_path" {
  description = "The configured Transit engine mount path."
  value       = vault_mount.transit.path
}

output "engine_accessor" {
  description = "The accessor ID of the Transit engine mount."
  value       = vault_mount.transit.accessor
}

output "key_names" {
  description = "List of all managed Transit key names."
  value       = keys(vault_transit_secret_backend_key.keys)
}

output "key_ids" {
  description = "Map of key name to Vault resource ID (backend/name)."
  value = {
    for k, v in vault_transit_secret_backend_key.keys : k => v.id
  }
}

output "key_latest_versions" {
  description = "Map of key name to the current latest key version number."
  value = {
    for k, v in vault_transit_secret_backend_key.keys : k => v.latest_version
  }
}

output "key_min_decryption_versions" {
  description = "Map of key name to the configured minimum decryption version."
  value = {
    for k, v in vault_transit_secret_backend_key.keys : k => v.min_decryption_version
  }
}

output "policy_names" {
  description = "Map of key name to the set of generated ACL policy names (encrypt, decrypt, rotate, admin)."
  value = var.enable_policies ? {
    for k in keys(var.keys) : k => {
      encrypt = vault_policy.encrypt[k].name
      decrypt = vault_policy.decrypt[k].name
      rotate  = vault_policy.rotate[k].name
      admin   = vault_policy.admin[k].name
    }
  } : {}
}

output "group_ids" {
  description = "Map of group name to Vault identity group ID. Empty when enable_groups = false."
  value = var.enable_groups ? merge(
    { for k, v in vault_identity_group.encrypt : "${k}-encrypt" => v.id },
    { for k, v in vault_identity_group.decrypt : "${k}-decrypt" => v.id },
    { for k, v in vault_identity_group.rotate : "${k}-rotate" => v.id },
    { for k, v in vault_identity_group.admin : "${k}-admin" => v.id },
  ) : {}
}
