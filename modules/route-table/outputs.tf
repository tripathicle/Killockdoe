# ============================================================
# ROUTE TABLE MODULE — OUTPUTS
# ============================================================

output "route_tables" {
  description = "Map of route table key -> { id, name, resource_group_name }. Consumed by route-table-association."
  value = {
    for key, rt in azurerm_route_table.this :
    key => {
      id                  = rt.id
      name                = rt.name
      resource_group_name = rt.resource_group_name
    }
  }
}

output "routes" {
  description = "Map of 'rt_key::route_key' -> { id, name, address_prefix, next_hop_type }. For audit and diagnostics."
  value = {
    for key, route in azurerm_route.this :
    key => {
      id             = route.id
      name           = route.name
      address_prefix = route.address_prefix
      next_hop_type  = route.next_hop_type
    }
  }
}