# ============================================================
# LINUX VM MODULE — OUTPUTS
# ============================================================

output "virtual_machines" {
  description = "Map of VM key -> { id, name, private_ip_address, zone, nic_id }."
  value = {
    for key, vm in azurerm_linux_virtual_machine.vm :
    key => {
      id                 = vm.id
      name               = vm.name
      private_ip_address = var.network_interfaces[var.virtual_machines[key].nic_key].private_ip_address
      zone               = vm.zone
      nic_id             = var.network_interfaces[var.virtual_machines[key].nic_key].id
    }
  }
}