# ============================================================
# OUTPUTS — Hub-and-Spoke Landing Zone (dev)
# ============================================================

output "resource_groups" {
  value = module.resource_group.resource_groups
}

output "hub_vnet" {
  value = module.hub_vnet.vnets
}

output "spoke_vnet" {
  value = module.spoke_vnet.vnets
}

output "hub_subnets" {
  value = module.hub_subnets.subnets
}

output "spoke_subnets" {
  value = module.spoke_subnets.subnets
}

output "public_ips" {
  value = module.public_ip.public_ips
}

output "network_security_groups" {
  value = module.nsg.network_security_groups
}

output "nsg_associations" {
  value = module.nsg_association.nsg_associations
}

output "azure_firewall" {
  value = module.firewall.firewalls
}

output "firewall_policy" {
  value = module.firewall_policy.firewall_policies
}

output "diagnostics" {
  value = module.diagnostics.diagnostic_settings
}

output "application_gateway" {
  value = module.application_gateway.application_gateways
}

output "front_door" {
  value = module.front_door.front_doors
}

output "bastion" {
  value = module.bastion.bastions
}

output "network_interfaces" {
  value = module.network_interface.network_interfaces
}

output "virtual_machines" {
  value = module.linux_vm.virtual_machines
}

output "postgresql_vm" {
  value = module.postgresql_vm.postgresql_vms
}

output "rabbitmq_vm" {
  value = module.rabbitmq_vm.rabbitmq_vms
}

output "load_balancer" {
  value = module.load_balancer.load_balancers
}

output "backend_address_pools" {
  value = module.load_balancer.backend_address_pools
}

output "vnet_peerings" {
  value = module.vnet_peering.vnet_peerings
}

output "route_tables" {
  value = module.route_table.route_tables
}

output "route_table_associations" {
  value = module.route_table_association.route_table_associations
}

output "key_vaults" {
  value = module.key_vault.key_vaults
}

output "storage_accounts" {
  value = module.storage_account.storage_accounts
}

output "storage_containers" {
  value = module.storage_account.storage_containers
}

output "private_access" {
  value = module.private_access.private_access
}

output "monitoring" {
  value = module.monitoring.monitoring
}

output "backup" {
  value = module.backup.backup
}

output "vmss_scale_sets" {
  value = module.vmss.vmss_scale_sets
}

output "backend_runtime" {
  value = var.backend_runtime
}

output "postgresql_ha_enabled" {
  value = var.postgresql_ha_enabled
}

output "common_tags" {
  value = local.common_tags
}
