# ============================================================
# RABBITMQ VM OUTPUTS
# ============================================================

output "rabbitmq_vms" {
  description = "Map of RabbitMQ VM key -> { id, name }"
  value = {
    for key, vm in azurerm_linux_virtual_machine.this :
    key => {
      id   = vm.id
      name = vm.name
    }
  }
}
