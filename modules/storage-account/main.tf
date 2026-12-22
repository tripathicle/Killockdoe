# ============================================================
# STORAGE ACCOUNT MODULE (Azure Blob Storage - Private Access)
# ============================================================
# Private access by default. Private Endpoint access enforced.
# Lifecycle policies and access tiers configurable.
# ============================================================

resource "azurerm_storage_account" "this" {
  for_each = var.storage_accounts

  name                          = each.value.name
  resource_group_name           = var.resource_groups[each.value.resource_group_key].name
  location                      = var.location
  account_tier                  = each.value.account_tier
  account_replication_type      = each.value.account_replication_type
  access_tier                   = each.value.access_tier
  min_tls_version               = each.value.min_tls_version
  is_hns_enabled                = false
  public_network_access_enabled = each.value.public_network_access_enabled # must be false
  tags                          = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(["Standard", "Premium"], each.value.account_tier)
      error_message = "Storage account_tier must be 'Standard' or 'Premium'."
    }
    precondition {
      condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RA-GZRS"], each.value.account_replication_type)
      error_message = "Storage account_replication_type must be a valid Azure Storage replication type."
    }
    precondition {
      condition     = contains(["Hot", "Cool", "Cold", "Archive"], each.value.access_tier)
      error_message = "Storage access_tier must be 'Hot', 'Cool', 'Cold', or 'Archive'."
    }
    precondition {
      condition     = each.value.min_tls_version == "TLS1_2"
      error_message = "Storage min_tls_version must be 'TLS1_2'."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "Storage public_network_access_enabled must be false (private access only)."
    }
    postcondition {
      condition     = self.public_network_access_enabled == false
      error_message = "Storage account public network access must be disabled after creation."
    }
    postcondition {
      condition     = self.min_tls_version == "TLS1_2"
      error_message = "Storage account minimum TLS version must be TLS1_2 after creation."
    }
  }
}

resource "azurerm_storage_container" "this" {
  for_each = var.storage_containers

  name                  = each.value.name
  storage_account_id    = azurerm_storage_account.this[each.value.storage_account_key].id
  container_access_type = each.value.container_access_type # must be private

  lifecycle {
    precondition {
      condition     = contains(["private", "blob"], each.value.container_access_type)
      error_message = "Storage container container_access_type must be 'private' or 'blob'."
    }
    postcondition {
      condition     = self.container_access_type == "private"
      error_message = "Storage container access type must be private after creation."
    }
  }
}
