# ============================================================
# STORAGE ACCOUNT OUTPUTS
# ============================================================

output "storage_accounts" {
  description = "Map of storage account key -> { id, name, primary_blob_endpoint }"
  value = {
    for key, sa in azurerm_storage_account.this :
    key => {
      id                    = sa.id
      name                  = sa.name
      primary_blob_endpoint = sa.primary_blob_endpoint
    }
  }
}

output "storage_containers" {
  description = "Map of container key -> { id, name }"
  value = {
    for key, container in azurerm_storage_container.this :
    key => {
      id   = container.id
      name = container.name
    }
  }
}
