# ============================================================
# VNET PEERING MODULE — OUTPUTS
# ============================================================

output "vnet_peerings" {
  description = "Map of peering key -> { id, name, source_vnet_key, remote_vnet_key }. For audit and downstream reference."
  value = {
    for key, peering in azurerm_virtual_network_peering.this :
    key => {
      id             = peering.id
      name           = peering.name
      source_vnet_key = var.vnet_peerings[key].source_vnet_key
      remote_vnet_key = var.vnet_peerings[key].remote_vnet_key
    }
  }
}