# ============================================================
# NETWORK INTERFACE MODULE — OUTPUTS
# ============================================================

output "network_interfaces" {
  description = "Map of NIC key -> { id, name, private_ip_address, subnet_key, resource_group_name }. Consumed by VM modules."
  value = {
    for key, nic in azurerm_network_interface.this :
    key => {
      id                  = nic.id
      name                = nic.name
      private_ip_address  = nic.private_ip_address
      subnet_key          = var.network_interfaces[key].subnet_key
      resource_group_name = nic.resource_group_name
    }
  }
}