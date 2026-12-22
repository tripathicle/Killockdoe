# ============================================================
# KEY VAULT OUTPUTS
# ============================================================

output "key_vaults" {
  description = "Map of Key Vault key -> { id, name, uri }"
  value = {
    for key, kv in azurerm_key_vault.this :
    key => {
      id   = kv.id
      name = kv.name
      uri  = kv.vault_uri
    }
  }
}
