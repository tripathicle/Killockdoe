# ============================================================
# VNET OUTPUTS
# ============================================================

output "vnets" {
  description = "Map of VNet key -> { id, name, address_space, resource_group }"
  value = {
    for key, vnet in azurerm_virtual_network.this :
    key => {
      id             = vnet.id
      name           = vnet.name
      address_space  = vnet.address_space
      resource_group = var.resource_groups[var.vnets[key].resource_group_key].name
    }
  }
}
