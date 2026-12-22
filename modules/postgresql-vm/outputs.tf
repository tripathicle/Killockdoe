# ============================================================
# POSTGRESQL VM OUTPUTS
# ============================================================

output "postgresql_vms" {
  description = "Map of PostgreSQL VM key -> { id, name }"
  value = {
    for key, vm in azurerm_linux_virtual_machine.this :
    key => {
      id   = vm.id
      name = vm.name
    }
  }
}
