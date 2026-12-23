# ============================================================
# PARENT LOCALS — dev
# ============================================================
# Derived values and cross-module wiring.
# Only locals required by the resource_group module are
# defined here. Additional locals are added as each child
# module is wired into main.tf.
# ============================================================

locals {
  # Workload naming
  workload_name = var.project_name

  # Resource group keys (logical identifiers matching var.resource_groups)
  rg_keys = {
    hub   = "hub"
    spoke = "spoke"
  }

  # Common governance tags — merged with project/environment/managed_by
  # so every resource gets a consistent tag set regardless of caller input.
  common_tags = merge(var.common_tags, {
    project     = var.project_name
    environment = var.environment
    managed_by  = "terraform"
  })

  sa_key = "spoke"

  hub_vnets = {
    for key, vnet in var.vnets :
    key => vnet if key == "hub"
  }

  spoke_vnets = {
    for key, vnet in var.vnets :
    key => vnet if key == "spoke"
  }

  # ... existing locals ...

  # Split var.subnets into hub and spoke groups so each module
  # receives only subnets belonging to its VNet.
  hub_subnets = {
    for key, subnet in var.subnets :
    key => subnet if subnet.vnet_key == "hub"
  }

  spoke_subnets = {
    for key, subnet in var.subnets :
    key => subnet if subnet.vnet_key == "spoke"
  }

  # ... existing locals ...

  # Remote VNet IDs keyed by peering key.
  # Must match the keys in var.vnet_peerings.
  vnet_remote_ids = {
    hub_to_spoke = module.spoke_vnet.vnets["spoke"].id
    spoke_to_hub = module.hub_vnet.vnets["hub"].id
  }


  # ... existing locals ...

  kv_key = "kv_workload"


  private_endpoints = {
    key_vault = {
      name               = "pe-keyvault-${var.project_name}-${var.environment}"
      resource_group_key = "hub"
      subnet_key         = "spoke_pe"

      private_service_connection = {
        name                           = "psc-keyvault-${var.project_name}-${var.environment}"
        private_connection_resource_id = module.key_vault.key_vaults[local.kv_key].id
        subresource_names              = ["vault"]
        is_manual_connection           = false
      }
      private_dns_zone_group = {
        name         = "keyvault-dns-zone-group"
        dns_zone_key = "keyvault"
      }
    }

    storage = {
      name               = "pe-storage-${var.project_name}-${var.environment}"
      resource_group_key = "spoke"
      subnet_key         = "spoke_pe"

      private_service_connection = {
        name                           = "psc-storage-${var.project_name}-${var.environment}"
        private_connection_resource_id = module.storage_account.storage_accounts[local.sa_key].id
        subresource_names              = ["blob"]
        is_manual_connection           = false
      }
      private_dns_zone_group = {
        name         = "storage-dns-zone-group"
        dns_zone_key = "storage_blob"
      }
    }
  }

}



