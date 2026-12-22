# ============================================================
# PUBLIC IP MODULE
# ============================================================
# Public IPs only where required (Application Gateway, Bastion).
# All VMs, database, and messaging use private IPs only.
# ============================================================

resource "azurerm_public_ip" "this" {
  for_each = var.public_ips

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  allocation_method   = each.value.allocation_method
  sku                 = each.value.sku
  zones               = try(each.value.zones, []) # AGW and Bastion support Zones
  tags                = var.common_tags
}
