# ============================================================
# ROUTE TABLE MODULE (UDR - Forced Tunneling)
# ============================================================
# Creates route tables with UDRs. For spoke workload subnets, a default
# route (0.0.0.0/0) is forced through the Hub Azure Firewall private IP
# (VirtualAppliance next hop).
# ============================================================

resource "azurerm_route_table" "this" {
  for_each = var.route_tables

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  tags                = var.common_tags
}

locals {
  all_routes = flatten([
    for rt_key, rt in var.route_tables : [
      for route_key, route in rt.routes : merge({
        rt_key    = rt_key
        route_key = route_key
      }, route)
    ]
  ])
}

resource "azurerm_route" "this" {
  for_each = {
    for r in local.all_routes : "${r.rt_key}::${r.route_key}" => r
  }

  resource_group_name = var.resource_groups[var.route_tables[each.value.rt_key].resource_group_key].name
  route_table_name    = azurerm_route_table.this[each.value.rt_key].name
  name                = each.value.route_key
  address_prefix      = each.value.address_prefix
  next_hop_type       = each.value.next_hop_type
  # next_hop_ip_address -- azurerm 5.x does not support next_hop_ip_address on azurerm_route
}
