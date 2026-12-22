# ============================================================
# SUBNET OUTPUTS
# ============================================================

output "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key }"
  value = {
    for key, subnet in azurerm_subnet.this :
    key => {
      id               = subnet.id
      name             = subnet.name
      address_prefixes = subnet.address_prefixes
      vnet_key         = var.subnets[key].vnet_key
      resource_group   = var.resource_groups[var.subnets[key].resource_group_key].name
    }
  }
}
