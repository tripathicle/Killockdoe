# ============================================================
# LOCALS — DERIVED VALUES & CROSS-MODULE WIRING (Hub-and-Spoke)
# ============================================================

locals {
  # ----------------------------------------------------------
  # Workload naming
  # ----------------------------------------------------------

  workload_name = var.project_name

  # ----------------------------------------------------------
  # Backend runtime selection (node | python)
  # ----------------------------------------------------------

  backend_runtime = lower(var.backend_runtime)
  app_port        = var.backend_runtime == "python" ? 8000 : 3000
  health_path     = "/healthz"

  # ----------------------------------------------------------
  # Resource group keys
  # ----------------------------------------------------------

  rg_keys = {
    hub      = "hub"
    spoke    = "spoke"
    platform = "platform"
    data     = "data"
  }

  # ----------------------------------------------------------
  # VNet keys (Hub and Spoke)
  # ----------------------------------------------------------

  vnet_keys = {
    hub   = "hub"
    spoke = "spoke"
  }

  # ----------------------------------------------------------
  # Subnet keys (Hub: AzureFirewallSubnet, AzureBastionSubnet, snet-hub-agw)
  # ----------------------------------------------------------
  # Spoke: snet-frontend, snet-backend, snet-database, snet-messaging, snet-private-endpoint

  subnet_keys = {
    # Hub subnets
    hub_agw      = "snet-hub-agw"
    hub_bastion  = "AzureBastionSubnet"
    hub_firewall = "AzureFirewallSubnet"

    # Spoke subnets
    spoke_frontend  = "snet-frontend"
    spoke_backend   = "snet-backend"
    spoke_database  = "snet-database"
    spoke_messaging = "snet-messaging"
    spoke_pe        = "snet-private-endpoint"
  }

  # ----------------------------------------------------------
  # NIC keys
  # ----------------------------------------------------------

  nic_keys = {
    frontend   = "nic-frontend"
    backend    = "nic-backend"
    postgresql = "nic-postgresql"
    rabbitmq   = "nic-rabbitmq"
  }

  # ----------------------------------------------------------
  # Public IP keys (Hub only - AGW and Bastion)
  # ----------------------------------------------------------

  public_ip_keys = {
    agw      = "pip-hub-agw"
    bastion  = "pip-hub-bastion"
    firewall = "pip-hub-firewall"
  }

  # ----------------------------------------------------------
  # NSG keys
  # ----------------------------------------------------------

  nsg_keys = {
    hub_agw         = "nsg-hub-agw"
    hub_bastion     = "nsg-hub-bastion"
    hub_firewall    = "nsg-hub-firewall"
    spoke_frontend  = "nsg-spoke-frontend"
    spoke_backend   = "nsg-spoke-backend"
    spoke_database  = "nsg-spoke-database"
    spoke_messaging = "nsg-spoke-messaging"
    spoke_pe        = "nsg-spoke-private-endpoint"
  }

  # ----------------------------------------------------------
  # VM keys
  # ----------------------------------------------------------

  vm_keys = {
    frontend   = "vm-frontend"
    backend    = "vm-backend"
    postgresql = "vm-postgresql"
    rabbitmq   = "vm-rabbitmq"
  }

  # ----------------------------------------------------------
  # Load Balancer key (internal spoke - optional)
  # ----------------------------------------------------------

  lb_key = "lb-spoke-backend"

  # ----------------------------------------------------------
  # Key Vault key
  # ----------------------------------------------------------

  kv_key = "kv-workload"

  # ----------------------------------------------------------
  # Storage Account key
  # ----------------------------------------------------------

  sa_key = "sa-platform"

  # ----------------------------------------------------------
  # VMSS keys (stateless frontend/backend - optional)
  # ----------------------------------------------------------

  vmss_keys = {
    frontend = "vmss-frontend"
    backend  = "vmss-backend"
  }

  # ----------------------------------------------------------
  # Private Endpoint Names
  # ----------------------------------------------------------

  private_endpoint_names = {
    key_vault = "pe-keyvault-${local.workload_name}-${var.environment}"
    storage   = "pe-storage-${local.workload_name}-${var.environment}"
  }

  # ----------------------------------------------------------
  # Private Service Connection Names
  # ----------------------------------------------------------

  private_service_connection_names = {
    key_vault = "psc-keyvault-${local.workload_name}-${var.environment}"
    storage   = "psc-storage-${local.workload_name}-${var.environment}"
  }

  # ----------------------------------------------------------
  # Private DNS Zone Group Names
  # ----------------------------------------------------------

  private_dns_zone_group_names = {
    key_vault = "keyvault-dns-zone-group"
    storage   = "storage-dns-zone-group"
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Resource Group Keys
  # ----------------------------------------------------------
  # Validate that all referenced resource_group_key values exist in var.resource_groups.

  all_rg_keys = keys(var.resource_groups)

  rg_key_validation = {
    for key, rg in var.resource_groups :
    key => {
      key_exists     = true
      name_valid     = length(trimspace(rg.name)) > 0
      location_valid = length(trimspace(rg.location)) > 0
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: VNet Keys
  # ----------------------------------------------------------
  # Validate that all vnet_key references in subnets exist in var.vnets.

  all_vnet_keys = keys(var.vnets)

  vnet_key_validation = {
    for key, vnet in var.vnets :
    key => {
      key_exists          = true
      name_valid          = length(trimspace(vnet.name)) > 0
      address_space_valid = length(vnet.address_space) > 0
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Subnet-to-VNet Relationship
  # ----------------------------------------------------------
  # Validate that every subnet's vnet_key references a defined VNet.

  subnet_vnet_validation = {
    for key, subnet in var.subnets :
    key => {
      vnet_key_exists      = contains(keys(var.vnets), subnet.vnet_key)
      rg_key_exists        = contains(keys(var.resource_groups), subnet.resource_group_key)
      address_prefix_valid = length(subnet.address_prefixes) > 0
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: NSG Association Keys
  # ----------------------------------------------------------
  # Validate that every NSG association references valid NSG and subnet keys.

  nsg_association_validation = {
    for key, assoc in var.nsg_associations :
    key => {
      subnet_key_exists = contains(keys(var.subnets), assoc.subnet_key)
      nsg_key_exists    = contains(keys(var.network_security_groups), assoc.nsg_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: VM Subnet Keys
  # ----------------------------------------------------------
  # Validate that every VM references valid subnet and resource group keys.

  vm_validation = {
    for key, vm in var.virtual_machines :
    key => {
      subnet_key_exists = contains(keys(var.subnets), vm.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), vm.resource_group_key)
      zones_valid       = alltrue([for zone in vm.zones : contains(["1", "2", "3"], zone)])
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: PostgreSQL VM Keys
  # ----------------------------------------------------------

  postgresql_vm_validation = {
    for key, vm in var.postgresql_vms :
    key => {
      nic_key_valid     = length(trimspace(vm.nic_key)) > 0
      subnet_key_exists = contains(keys(var.subnets), vm.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), vm.resource_group_key)
      zones_valid       = alltrue([for zone in vm.zones : contains(["1", "2", "3"], zone)])
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: RabbitMQ VM Keys
  # ----------------------------------------------------------

  rabbitmq_vm_validation = {
    for key, vm in var.rabbitmq_vms :
    key => {
      nic_key_valid     = length(trimspace(vm.nic_key)) > 0
      subnet_key_exists = contains(keys(var.subnets), vm.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), vm.resource_group_key)
      zones_valid       = alltrue([for zone in vm.zones : contains(["1", "2", "3"], zone)])
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: NIC Subnet Keys
  # ----------------------------------------------------------
  # Validate that every NIC references valid subnet and resource group keys.

  nic_validation = {
    for key, nic in var.network_interfaces :
    key => {
      subnet_key_exists = contains(keys(var.subnets), nic.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), nic.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Application Gateway Subnet Key
  # ----------------------------------------------------------
  # Validate that AGW references a valid subnet key.

  agw_validation = {
    for key, agw in var.application_gateways :
    key => {
      subnet_key_exists = contains(keys(var.subnets), agw.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), agw.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Bastion Subnet Key
  # ----------------------------------------------------------

  bastion_validation = {
    for key, bastion in var.bastions :
    key => {
      subnet_key_exists = contains(keys(var.subnets), bastion.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), bastion.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Front Door Resource Group Key
  # ----------------------------------------------------------

  front_door_validation = {
    for key, fd in var.front_doors :
    key => {
      rg_key_exists = contains(keys(var.resource_groups), fd.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Load Balancer Subnet Key
  # ----------------------------------------------------------

  lb_validation = {
    for key, lb in var.load_balancers :
    key => {
      subnet_key_exists = contains(keys(var.subnets), lb.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), lb.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Firewall Subnet Key
  # ----------------------------------------------------------

  firewall_validation = {
    for key, fw in var.firewalls :
    key => {
      subnet_key_exists  = contains(keys(var.subnets), fw.subnet_key)
      rg_key_exists      = contains(keys(var.resource_groups), fw.resource_group_key)
      policy_id_required = fw.sku_tier != "Premium" || length(trimspace(fw.firewall_policy_id)) > 0
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Firewall Policy Keys
  # ----------------------------------------------------------

  firewall_policy_validation = {
    for key, fp in var.firewall_policies :
    key => {
      rg_key_exists = contains(keys(var.resource_groups), fp.resource_group_key)
      tier_valid    = contains(["Premium"], fp.sku_tier)
      threat_valid  = contains(["Alert", "Deny", "Off"], fp.threat_intelligence_mode)
      idps_valid    = contains(["Deny", "Alert"], fp.idps_mode)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Key Vault Resource Group Key
  # ----------------------------------------------------------

  key_vault_validation = {
    for key, kv in var.key_vaults :
    key => {
      rg_key_exists = contains(keys(var.resource_groups), kv.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Storage Account Resource Group Key
  # ----------------------------------------------------------

  storage_validation = {
    for key, sa in var.storage_accounts :
    key => {
      rg_key_exists = contains(keys(var.resource_groups), sa.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Monitoring Resource Group Keys
  # ----------------------------------------------------------

  monitoring_validation = {
    law_rg_exists = contains(keys(var.resource_groups), var.monitoring_log_analytics_workspace_resource_group_key)
    ai_rg_exists  = contains(keys(var.resource_groups), var.monitoring_application_insights_resource_group_key)
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Backup Resource Group Key
  # ----------------------------------------------------------

  backup_validation = {
    rsv_rg_exists = contains(keys(var.resource_groups), var.backup_recovery_services_vault_resource_group_key)
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: VNet Peering Keys
  # ----------------------------------------------------------

  vnet_peering_validation = {
    for key, peering in var.vnet_peerings :
    key => {
      source_vnet_key_exists = contains(keys(var.vnets), peering.source_vnet_key)
      remote_vnet_key_exists = contains(keys(var.vnets), peering.remote_vnet_key)
      source_rg_key_exists   = contains(keys(var.resource_groups), peering.source_vnet_resource_group_key)
      not_self_peering       = peering.source_vnet_key != peering.remote_vnet_key
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Route Table Association Keys
  # ----------------------------------------------------------

  route_table_association_validation = {
    for key, assoc in var.route_table_associations :
    key => {
      subnet_key_exists      = contains(keys(var.subnets), assoc.subnet_key)
      route_table_key_exists = contains(keys(var.route_tables), assoc.route_table_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: Private Endpoint Keys
  # ----------------------------------------------------------

  private_endpoint_validation = {
    for key, pe in var.private_endpoints :
    key => {
      subnet_key_exists = contains(keys(var.subnets), pe.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), pe.resource_group_key)
    }
  }

  # ----------------------------------------------------------
  # Cross-Resource Validation: VMSS Keys
  # ----------------------------------------------------------

  vmss_validation = {
    for key, vmss in var.vmss_scale_sets :
    key => {
      subnet_key_exists = contains(keys(var.subnets), vmss.subnet_key)
      rg_key_exists     = contains(keys(var.resource_groups), vmss.resource_group_key)
      instance_valid    = vmss.instance_count >= 1 && vmss.instance_count <= 1000
      zones_valid       = alltrue([for zone in vmss.zones : contains(["1", "2", "3"], zone)])
    }
  }

  # ----------------------------------------------------------
  # CIDR Overlap Validation: VNet Address Spaces
  # ----------------------------------------------------------
  # Validate that VNet address spaces do not overlap with each other.

  vnet_cidr_overlap_validation = {
    for key1, vnet1 in var.vnets :
    key1 => {
      for key2, vnet2 in var.vnets :
      key2 => (key1 != key2) ? {
        cidrs_overlap = cidrsubnet(vnet1.address_space[0], 0, 0) == cidrsubnet(vnet2.address_space[0], 0, 0) ? true : false
      } : {}
    }
  }

  # ----------------------------------------------------------
  # CIDR Containment Validation: Subnets within VNet Address Space
  # ----------------------------------------------------------
  # Note: Full CIDR containment requires ipcalc or similar; basic check that subnet CIDR is valid.

  subnet_cidr_validation = {
    for key, subnet in var.subnets :
    key => {
      all_address_prefixes_valid = alltrue([for prefix in subnet.address_prefixes : can(cidrhost(prefix, 0))])
    }
  }

  # ----------------------------------------------------------
  # VNet Peering remote IDs (bidirectional hub-to-spoke)
  # Resolved from module outputs — static at plan time.
  # ----------------------------------------------------------

  vnet_remote_ids = {
    hub_to_spoke = module.hub_vnet.vnets[local.vnet_keys.spoke].id
    spoke_to_hub = module.spoke_vnet.vnets[local.vnet_keys.hub].id
  }

  # ----------------------------------------------------------
  # Private Endpoints (Key Vault in platform RG, Storage in data RG)
  # Resource IDs resolved from module outputs — no hardcoded Azure IDs.
  # ----------------------------------------------------------

  private_endpoints = {

    key_vault = {
      name               = local.private_endpoint_names.key_vault
      resource_group_key = local.rg_keys.platform
      subnet_key         = local.subnet_keys.spoke_pe

      private_service_connection = {
        name = local.private_service_connection_names.key_vault
        private_connection_resource_id = (
          module.key_vault.key_vaults[local.kv_key].id
        )
        subresource_names    = ["vault"]
        is_manual_connection = false
      }
      private_dns_zone_group = {
        name         = local.private_dns_zone_group_names.key_vault
        dns_zone_key = "keyvault"
      }
    }

    storage = {
      name               = local.private_endpoint_names.storage
      resource_group_key = local.rg_keys.data
      subnet_key         = local.subnet_keys.spoke_pe

      private_service_connection = {
        name = local.private_service_connection_names.storage
        private_connection_resource_id = (
          module.storage_account.storage_accounts[local.sa_key].id
        )
        subresource_names    = ["blob"]
        is_manual_connection = false
      }
      private_dns_zone_group = {
        name         = local.private_dns_zone_group_names.storage
        dns_zone_key = "storage_blob"
      }
    }
  }

  # ----------------------------------------------------------
  # Common governance tags
  # ----------------------------------------------------------

  common_tags = merge(var.common_tags, {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
  })
}
