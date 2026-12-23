# ============================================================
# STORAGE ACCOUNT MODULE — OUTPUTS
# ============================================================

output "storage_accounts" {
  description = "Map of storage account key -> { id, name, primary_blob_endpoint, primary_blob_host }."
  value = {
    for key, sa in azurerm_storage_account.this :
    key => {
      id                    = sa.id
      name                  = sa.name
      primary_blob_endpoint = sa.primary_blob_endpoint
      primary_blob_host     = sa.primary_blob_host
      resource_group_name   = sa.resource_group_name
      location              = sa.location
    }
  }
}

output "storage_containers" {
  description = "Map of container key -> { id, name, storage_account_key }."
  value = {
    for key, c in azurerm_storage_container.this :
    key => {
      id                  = c.id
      name                = c.name
      storage_account_key = var.storage_containers[key].storage_account_key
    }
  }
}