# ============================================================
# PARENT MAIN — Hub-and-Spoke Landing Zone (dev)
# ============================================================
# Module orchestration only. No resources defined directly.
# ============================================================

# ----------------------------------------------------------
# 1. RESOURCE GROUPS (Hub, Spoke)
# ----------------------------------------------------------

module "resource_group" {
  source = "../../modules/resource-group"

  resource_groups = var.resource_groups
  common_tags     = local.common_tags
  prevent_destroy = var.prevent_destroy
}

# ----------------------------------------------------------
# 2. STORAGE ACCOUNT
# ----------------------------------------------------------

module "storage_account" {
  source = "../../modules/storage-account"

  storage_accounts   = var.storage_accounts
  storage_containers = var.storage_containers

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
  prevent_destroy = var.prevent_destroy
}

# ----------------------------------------------------------
# 3. HUB VNET — Platform Networking (RG: hub)
# ----------------------------------------------------------

module "hub_vnet" {
  source = "../../modules/vnet"

  vnets = local.hub_vnets

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 4. SPOKE VNET — Application Workload (RG: spoke)
# ----------------------------------------------------------

module "spoke_vnet" {
  source = "../../modules/vnet"

  vnets = local.spoke_vnets

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 5. HUB SUBNETS
# ----------------------------------------------------------

module "hub_subnets" {
  source = "../../modules/subnet"

  subnets = local.hub_subnets

  vnets           = module.hub_vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 6. SPOKE SUBNETS
# ----------------------------------------------------------

module "spoke_subnets" {
  source = "../../modules/subnet"

  subnets = local.spoke_subnets

  vnets           = module.spoke_vnet.vnets
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 7. PUBLIC IPs (Hub AGW, Hub Bastion, Hub Firewall)
# ----------------------------------------------------------

module "public_ip" {
  source = "../../modules/public-ip"

  public_ips      = var.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 8. NSGs (Hub + Spoke)
# ----------------------------------------------------------

module "nsg" {
  source = "../../modules/nsg"

  network_security_groups = var.network_security_groups
  resource_groups         = module.resource_group.resource_groups
  common_tags             = local.common_tags
}

# ----------------------------------------------------------
# 9. NSG ASSOCIATIONS
# ----------------------------------------------------------

module "nsg_association" {
  source = "../../modules/nsg-association"

  nsg_associations = var.nsg_associations

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  network_security_groups = module.nsg.network_security_groups
}

# ----------------------------------------------------------
# 10. ROUTE TABLES (UDR — Forced Tunneling via Azure Firewall)
# ----------------------------------------------------------

module "route_table" {
  source = "../../modules/route-table"

  route_tables    = var.route_tables
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 11. ROUTE TABLE ASSOCIATIONS
# ----------------------------------------------------------

module "route_table_association" {
  source = "../../modules/route-table-association"

  route_table_associations = var.route_table_associations

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  route_tables = module.route_table.route_tables
}

# ----------------------------------------------------------
# 12. NETWORK INTERFACES (Spoke VMs)
# ----------------------------------------------------------

module "network_interface" {
  source = "../../modules/network-interface"

  network_interfaces = var.network_interfaces

  resource_groups = module.resource_group.resource_groups
  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips  = module.public_ip.public_ips
  common_tags = local.common_tags
}

# ----------------------------------------------------------
# 13. LINUX VMs (Frontend, Backend — Spoke)
# ----------------------------------------------------------

module "linux_vm" {
  source = "../../modules/linux-vm"

  virtual_machines = {
    for key, vm in var.virtual_machines :
    key => merge(vm, {
      custom_data = (
        key == "frontend"
        ? base64encode(templatefile("${path.module}/../../modules/linux-vm/cloud-init-frontend.tmpl", {}))
        : key == "backend"
        ? base64encode(templatefile("${path.module}/../../modules/linux-vm/cloud-init-backend.tmpl", {}))
        : try(vm.custom_data, "")
      )
    })
  }

  admin_ssh_public_key = var.admin_ssh_public_key

  network_interfaces = module.network_interface.network_interfaces
  resource_groups    = module.resource_group.resource_groups
  common_tags        = local.common_tags
}

# ----------------------------------------------------------
# 14. VNET PEERING (Bidirectional Hub-to-Spoke)
# ----------------------------------------------------------

module "vnet_peering" {
  source = "../../modules/vnet-peering"

  vnet_peerings   = var.vnet_peerings
  remote_vnet_ids = local.vnet_remote_ids

  vnets = merge(
    module.hub_vnet.vnets,
    module.spoke_vnet.vnets
  )
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 15. AZURE FIREWALL POLICY (Premium) — must come BEFORE firewall
# ----------------------------------------------------------

module "firewall_policy" {
  source = "../../modules/azure-firewall-policy"

  firewall_policies                                  = var.firewall_policies
  firewall_policy_network_rule_collection_groups     = var.firewall_policy_network_rule_collection_groups
  firewall_policy_application_rule_collection_groups = var.firewall_policy_application_rule_collection_groups
  firewall_policy_nat_rule_collection_groups         = var.firewall_policy_nat_rule_collection_groups

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 16. AZURE FIREWALL (Hub AzureFirewallSubnet)
# ----------------------------------------------------------
# firewall_policy_id is injected via merge from
# module.firewall_policy output (cannot be in tfvars).

module "firewall" {
  source = "../../modules/firewall"

  firewalls = {
    for key, fw in var.firewalls :
    key => merge(fw, {
      firewall_policy_id = (
        fw.sku_tier == "Premium"
        ? module.firewall_policy.firewall_policies[key].id
        : null
      )
    })
  }

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips      = module.public_ip.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 17. AZURE BASTION (Hub AzureBastionSubnet)
# ----------------------------------------------------------

module "bastion" {
  source = "../../modules/bastion"

  bastions = var.bastions

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips      = module.public_ip.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 18. APPLICATION GATEWAY WAF_v2 (Hub snet-hub-agw)
# ----------------------------------------------------------

module "application_gateway" {
  source = "../../modules/application-gateway"

  application_gateways = {
    for key, agw in var.application_gateways :
    key => merge(agw, {
      backend_ip_addresses = [
        module.network_interface.network_interfaces["frontend"].private_ip_address
      ]
    })
  }

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  public_ips      = module.public_ip.public_ips
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 19. KEY VAULT (Enterprise Security)
# ----------------------------------------------------------

module "key_vault" {
  source = "../../modules/key-vault"

  key_vaults      = var.key_vaults
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 20. PRIVATE ENDPOINTS & PRIVATE DNS
# ----------------------------------------------------------

module "private_access" {
  source = "../../modules/private-endpoint-and-dns"

  private_endpoints           = local.private_endpoints
  private_dns_zones           = var.private_dns_zones
  private_dns_zone_vnet_links = var.private_dns_zone_vnet_links

  resource_groups = module.resource_group.resource_groups
  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  vnets = merge(
    module.hub_vnet.vnets,
    module.spoke_vnet.vnets
  )
  common_tags = local.common_tags
}

# ----------------------------------------------------------
# 21. MONITORING (Log Analytics + Application Insights) — must come BEFORE diagnostics
# ----------------------------------------------------------

module "monitoring" {
  source = "../../modules/monitoring"

  log_analytics_workspace_name               = var.monitoring_log_analytics_workspace_name
  log_analytics_workspace_resource_group_key = var.monitoring_log_analytics_workspace_resource_group_key
  log_analytics_sku                          = var.monitoring_log_analytics_sku
  log_analytics_retention_in_days            = var.monitoring_log_analytics_retention_in_days

  application_insights_name               = var.monitoring_application_insights_name
  application_insights_resource_group_key = var.monitoring_application_insights_resource_group_key
  application_insights_application_type   = var.monitoring_application_insights_application_type
  application_insights_retention_in_days  = var.monitoring_application_insights_retention_in_days

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 22. DIAGNOSTIC SETTINGS (Firewall → Log Analytics)
# ----------------------------------------------------------

module "diagnostics" {
  source = "../../modules/diagnostics"

  log_analytics_workspace_id = module.monitoring.monitoring.log_analytics_workspace.id

  diagnostic_settings = {
    for key, ds in var.diagnostic_settings :
    key => merge(ds, {
      target_resource_id = (
        key == "firewall_diagnostics"
        ? module.firewall.firewalls["hub_fw"].id
        : ds.target_resource_id
      )
    })
  }

  common_tags = local.common_tags
}

# ----------------------------------------------------------
# 23. BACKUP (Recovery Services Vault)
# ----------------------------------------------------------

module "backup" {
  source = "../../modules/backup"

  recovery_services_vault_name               = var.backup_recovery_services_vault_name
  recovery_services_vault_resource_group_key = var.backup_recovery_services_vault_resource_group_key

  backup_policy_name   = var.backup_policy_name
  backup_policy_type   = var.backup_policy_type
  backup_timezone      = var.backup_timezone
  backup_frequency     = var.backup_frequency
  backup_time          = var.backup_time
  backup_weekdays      = var.backup_weekdays
  backup_week_of_month = var.backup_week_of_month
  backup_month         = var.backup_month

  retention_daily_count   = var.backup_retention_daily_count
  retention_weekly_count  = var.backup_retention_weekly_count
  retention_monthly_count = var.backup_retention_monthly_count
  retention_yearly_count  = var.backup_retention_yearly_count

  vm_backup_protection = {
    for key, vm in var.vm_backup_protection :
    key => merge(vm, {
      vm_id = module.linux_vm.virtual_machines[key].id
    })
  }

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 24. POSTGRESQL VM (Self-managed IaaS)
# ----------------------------------------------------------

module "postgresql_vm" {
  source = "../../modules/postgresql-vm"

  postgresql_vms = {
    for key, vm in var.postgresql_vms :
    key => merge(vm, {
      custom_data    = base64encode(templatefile("${path.module}/../../modules/postgresql-vm/cloud-init.tmpl", {}))
      admin_password = var.postgresql_admin_password
    })
  }

  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces   = module.network_interface.network_interfaces
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

# ----------------------------------------------------------
# 25. RABBITMQ VM (Self-managed IaaS)
# ----------------------------------------------------------

module "rabbitmq_vm" {
  source = "../../modules/rabbitmq-vm"

  rabbitmq_vms = {
    for key, vm in var.rabbitmq_vms :
    key => merge(vm, {
      custom_data    = base64encode(templatefile("${path.module}/../../modules/rabbitmq-vm/cloud-init.tmpl", {}))
      admin_password = var.rabbitmq_admin_password
    })
  }

  admin_ssh_public_key = var.admin_ssh_public_key
  network_interfaces   = module.network_interface.network_interfaces
  resource_groups      = module.resource_group.resource_groups
  common_tags          = local.common_tags
}

# ----------------------------------------------------------
# 26. FRONT DOOR (Global — Azure Front Door Standard/Premium)
# ----------------------------------------------------------
# origin_host_name is injected via merge from AGW public IP
# (cannot be in tfvars because tfvars can't reference module outputs).

module "front_door" {
  source = "../../modules/front-door"

  front_doors = {
    for key, fd in var.front_doors :
    key => merge(fd, {
      origin_host_name = (
        key == "nextops"
        ? module.application_gateway.application_gateways["hub_agw"].frontend_public_ip
        : fd.origin_host_name
      )
    })
  }

  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}

# ----------------------------------------------------------
# 27. INTERNAL LOAD BALANCER (Optional — multi-instance backend)
# ----------------------------------------------------------

module "load_balancer" {
  source = "../../modules/load-balancer"

  load_balancers = var.load_balancers

  subnets = merge(
    module.hub_subnets.subnets,
    module.spoke_subnets.subnets
  )
  resource_groups = module.resource_group.resource_groups
  common_tags     = local.common_tags
}




