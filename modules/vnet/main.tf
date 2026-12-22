# ============================================================
# VNET MODULE (Hub-and-Spoke)
# ============================================================
# Supports both Hub (10.0.0.0/16) and Spoke (10.10.0.0/16) VNets.
# Each VNet is a map(object) entry keyed by a stable logical key.
# ============================================================

resource "azurerm_virtual_network" "this" {
  for_each = var.vnets

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  address_space       = each.value.address_space
  tags                = var.common_tags
}
