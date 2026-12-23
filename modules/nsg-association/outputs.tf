# ============================================================
# NSG ASSOCIATION MODULE — OUTPUTS
# ============================================================

output "nsg_associations" {
  description = "Map of association key -> { id, subnet_key, nsg_key }. For audit and downstream reference."
  value = {
    for key, assoc in azurerm_subnet_network_security_group_association.this :
    key => {
      id         = assoc.id
      subnet_key = var.nsg_associations[key].subnet_key
      nsg_key    = var.nsg_associations[key].nsg_key
    }
  }
}