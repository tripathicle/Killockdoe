# ============================================================
# VNET PEERING MODULE (Bidirectional Hub-to-Spoke)
# ============================================================
# Creates two peering connections: hub->spoke AND spoke->hub.
# Each peering is a map(object) entry keyed by a stable logical key.
# ============================================================

resource "azurerm_virtual_network_peering" "this" {
  for_each = var.vnet_peerings

  name                      = each.value.name
  resource_group_name       = var.resource_groups[each.value.source_vnet_resource_group_key].name
  virtual_network_name      = var.vnets[each.value.source_vnet_key].name
  remote_virtual_network_id = var.remote_vnet_ids[each.key]

  allow_virtual_network_access = each.value.allow_virtual_network_access
  allow_forwarded_traffic      = each.value.allow_forwarded_traffic
  allow_gateway_transit        = each.value.allow_gateway_transit
  use_remote_gateways          = each.value.use_remote_gateways
}
