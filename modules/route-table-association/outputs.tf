# ============================================================
# ROUTE TABLE ASSOCIATION MODULE — OUTPUTS
# ============================================================

output "route_table_associations" {
  description = "Map of association key -> { id, subnet_key, route_table_key }. For audit and downstream reference."
  value = {
    for key, assoc in azurerm_subnet_route_table_association.this :
    key => {
      id              = assoc.id
      subnet_key      = var.route_table_associations[key].subnet_key
      route_table_key = var.route_table_associations[key].route_table_key
    }
  }
}