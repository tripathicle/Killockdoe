# ============================================================
# VNET MODULE — AzureRM 5.16.0
# ============================================================
# Manages Azure Virtual Networks (Hub and Spoke).
# Map(object) + for_each pattern. Location is derived from
# the referenced resource group so VNet and RG are guaranteed
# to be in the same region.
# ============================================================

resource "azurerm_virtual_network" "this" {
  for_each = var.vnets

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  address_space       = each.value.address_space
  tags                = var.common_tags

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "VNet name must not be empty."
    }

    precondition {
      condition     = length(each.value.name) <= 80
      error_message = "VNet name must be 80 characters or fewer."
    }

    precondition {
      condition     = length(each.value.address_space) > 0
      error_message = "VNet must define at least one address space CIDR."
    }

    precondition {
      condition     = alltrue([
        for cidr in each.value.address_space :
        can(cidrhost(cidr, 0))
      ])
      error_message = "Every VNet address_space entry must be a valid CIDR notation."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist in var.resource_groups."
    }
  }
}