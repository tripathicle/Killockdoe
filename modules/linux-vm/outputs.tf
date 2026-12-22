# ============================================================
# LINUX VM OUTPUTS
# ============================================================

output "virtual_machines" {
  description = "Map of VM key -> { id, name, private_ip, zones, nic_id }"
  value = {
    for key, vm in azurerm_linux_virtual_machine.vm :
    key => {
      id         = vm.id
      name       = vm.name
      zones      = var.virtual_machines[key].zones
      nic_id     = azurerm_network_interface.vm[key].id
      private_ip = azurerm_network_interface.vm[key].ip_configuration.0.private_ip_address
    }
  }
}
