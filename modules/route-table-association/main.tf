# ============================================================
# ROUTE TABLE ASSOCIATION MODULE
# ============================================================
# Associates subnets with route tables (e.g., spoke subnets -> forced-tunnel UDR).
# ============================================================

resource "azurerm_subnet_route_table_association" "this" {
  for_each = var.route_table_associations

  subnet_id      = var.subnets[each.value.subnet_key].id
  route_table_id = var.route_tables[each.value.route_table_key].id
}
