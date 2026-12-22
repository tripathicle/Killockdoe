# ============================================================
# ROUTE TABLE ASSOCIATION OUTPUTS
# ============================================================

output "route_table_associations" {
  description = "Map of route table association key -> { id }"
  value = {
    for key, assoc in azurerm_subnet_route_table_association.this :
    key => {
      id = assoc.id
    }
  }
}
