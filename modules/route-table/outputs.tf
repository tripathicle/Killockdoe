# ============================================================
# ROUTE TABLE OUTPUTS
# ============================================================

output "route_tables" {
  description = "Map of route table key -> { id, name }"
  value = {
    for key, rt in azurerm_route_table.this :
    key => {
      id   = rt.id
      name = rt.name
    }
  }
}
