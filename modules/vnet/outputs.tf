# ============================================================
# VNET MODULE — OUTPUTS
# ============================================================

output "vnets" {
  description = "Map of VNet key -> { id, name, location, address_space, resource_group_name }. Consumed by subnet, peering, and private-endpoint modules."
  value = {
    for key, vnet in azurerm_virtual_network.this :
    key => {
      id                    = vnet.id
      name                  = vnet.name
      location              = vnet.location
      address_space         = vnet.address_space
      resource_group_name   = vnet.resource_group_name
    }
  }
}