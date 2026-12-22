# ============================================================
# NSG ASSOCIATION OUTPUTS
# ============================================================

output "nsg_associations" {
  description = "Map of NSG association key -> { id }"
  value = {
    for key, assoc in azurerm_subnet_network_security_group_association.this :
    key => {
      id = assoc.id
    }
  }
}
