# ============================================================
# PRIVATE ACCESS MODULE
# ============================================================

resource "azurerm_private_dns_zone" "this" {
  for_each = var.private_dns_zones

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each = var.private_dns_zone_vnet_links

  name                 = "${each.value.dns_zone_key}-link-${each.value.vnet_key}"
  private_dns_zone_id  = azurerm_private_dns_zone.this[each.value.dns_zone_key].id
  virtual_network_id   = var.vnets[each.value.vnet_key].id
  registration_enabled = each.value.registration
}

resource "azurerm_private_endpoint" "this" {
  for_each = var.private_endpoints

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  subnet_id = var.subnets[each.value.subnet_key].id

  private_service_connection {
    name                           = each.value.private_service_connection.name
    private_connection_resource_id = each.value.private_service_connection.private_connection_resource_id
    subresource_names              = each.value.private_service_connection.subresource_names
    is_manual_connection           = each.value.private_service_connection.is_manual_connection
  }

  private_dns_zone_group {
    name = each.value.private_dns_zone_group.name
    private_dns_zone_ids = [
      azurerm_private_dns_zone.this[each.value.private_dns_zone_group.dns_zone_key].id
    ]
  }

  tags = var.tags
}
