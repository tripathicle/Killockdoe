# ============================================================
# POSTGRESQL VM MODULE — OUTPUTS
# ============================================================

output "postgresql_vms" {
  description = "Map of PostgreSQL VM key -> { id, name, private_ip_address, nic_id }."
  value = {
    for key, vm in azurerm_linux_virtual_machine.this :
    key => {
      id                 = vm.id
      name               = vm.name
      private_ip_address = var.network_interfaces[var.postgresql_vms[key].nic_key].private_ip_address
      nic_id             = var.network_interfaces[var.postgresql_vms[key].nic_key].id
    }
  }
}

