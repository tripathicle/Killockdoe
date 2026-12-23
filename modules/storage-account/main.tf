# ============================================================
# STORAGE ACCOUNT MODULE — AzureRM 5.16.0
# ============================================================
# Private-access-only posture. Caller must wire a private
# endpoint via private-endpoint-and-dns to make the account
# reachable from spoke workloads.
#
# AzureRM 5.x note:
#   public_network_access_enabled is DEPRECATED.
#   Use public_network_access (string: "Enabled" | "Disabled"
#   | "SecuredByPerimeter") instead.
# ============================================================

resource "azurerm_storage_account" "this" {
  for_each = var.storage_accounts

  name                     = each.value.name
  resource_group_name      = var.resource_groups[each.value.resource_group_key].name
  location                 = var.resource_groups[each.value.resource_group_key].location
  account_tier             = each.value.account_tier
  account_replication_type = each.value.account_replication_type
  account_kind             = try(each.value.account_kind, "StorageV2")
  access_tier              = each.value.access_tier
  min_tls_version          = each.value.min_tls_version
  is_hns_enabled           = try(each.value.is_hns_enabled, false)

  # AzureRM 5.16.0: use public_network_access (string), NOT the
  # deprecated public_network_access_enabled (bool).
  public_network_access = each.value.public_network_access
  shared_access_key_enabled = try(each.value.shared_access_key_enabled, true)
  https_traffic_only_enabled = true

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9]{3,24}$", each.value.name))
      error_message = "Storage account name must be 3-24 chars, lowercase alphanumeric only."
    }

    precondition {
      condition     = contains(["Standard", "Premium"], each.value.account_tier)
      error_message = "account_tier must be 'Standard' or 'Premium'."
    }

    precondition {
      condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RA-GZRS"], each.value.account_replication_type)
      error_message = "account_replication_type must be LRS, GRS, RAGRS, ZRS, GZRS, or RA-GZRS."
    }

    precondition {
      condition     = contains(["Hot", "Cool", "Cold", "Archive"], each.value.access_tier)
      error_message = "access_tier must be Hot, Cool, Cold, or Archive."
    }

    precondition {
      condition     = each.value.min_tls_version == "TLS1_2"
      error_message = "min_tls_version must be 'TLS1_2'."
    }

    precondition {
      condition     = contains(["Enabled", "Disabled", "SecuredByPerimeter"], each.value.public_network_access)
      error_message = "public_network_access must be 'Enabled', 'Disabled', or 'SecuredByPerimeter'."
    }

    precondition {
      condition     = each.value.public_network_access == "Disabled"
      error_message = "public_network_access must be 'Disabled' (private-access-only posture)."
    }

    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "this" {
  for_each = var.storage_containers

  name                  = each.value.name
  storage_account_id    = azurerm_storage_account.this[each.value.storage_account_key].id
  container_access_type = each.value.container_access_type

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Storage container name must not be empty."
    }

    precondition {
      condition     = each.value.container_access_type == "private"
      error_message = "container_access_type must be 'private' (no public blob/container access)."
    }
  }
}