# ============================================================
# KEY VAULT MODULE — OUTPUTS
# ============================================================

output "key_vaults" {
  description = "Map of Key Vault key -> { id, name, uri, rbac_authorization_enabled, purge_protection_enabled }."
  value = {
    for key, kv in azurerm_key_vault.this :
    key => {
      id                        = kv.id
      name                      = kv.name
      uri                       = kv.vault_uri
      rbac_authorization_enabled = kv.rbac_authorization_enabled
      purge_protection_enabled   = kv.purge_protection_enabled
    }
  }
}