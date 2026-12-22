# ============================================================
# NETWORK INTERFACE OUTPUTS
# ============================================================

output "network_interfaces" {
  description = "Map of NIC key -> { id, name }"
  value = {
    for key, nic in azurerm_network_interface.this :
    key => {
      id   = nic.id
      name = nic.name
    }
  }
}
