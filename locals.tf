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
