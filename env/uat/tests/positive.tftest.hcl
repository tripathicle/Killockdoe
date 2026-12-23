# ============================================================
# POSITIVE TESTS — Valid configurations must plan successfully
# ============================================================

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "00000000-0000-0000-0000-000000000000"
      client_id       = "00000000-0000-0000-0000-000000000000"
      subscription_id = "00000000-0000-0000-0000-000000000000"
      object_id       = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  project_name = "nextops"
  environment  = "dev"
  location     = "swedencentral"
}

run "storage_account_valid" {
  command = plan

  variables {
    storage_accounts = {
      spoke = {
        name                     = "nextopsdevstorespoke"
        resource_group_key       = "spoke"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        access_tier              = "Hot"
        min_tls_version          = "TLS1_2"
        public_network_access    = "Disabled"
      }
    }
  }

  assert {
    condition     = var.storage_accounts["spoke"].public_network_access == "Disabled"
    error_message = "Storage must be private-access-only."
  }

  assert {
    condition     = var.storage_accounts["spoke"].min_tls_version == "TLS1_2"
    error_message = "Storage must enforce TLS 1.2 minimum."
  }
}

run "key_vault_valid" {
  command = plan

  variables {
    key_vaults = {
      kv_workload = {
        name                          = "nextops-dev-kv"
        resource_group_key            = "hub"
        sku_name                      = "standard"
        soft_delete_retention_days    = 90
        purge_protection_enabled      = true
        public_network_access_enabled = false
        rbac_authorization_enabled    = true
      }
    }
  }

  assert {
    condition     = var.key_vaults["kv_workload"].purge_protection_enabled == true
    error_message = "Key Vault purge protection must be enabled."
  }

  assert {
    condition     = var.key_vaults["kv_workload"].public_network_access_enabled == false
    error_message = "Key Vault must be private-access-only."
  }
}

run "public_ip_valid" {
  command = plan

  variables {
    public_ips = {
      agw = {
        name               = "nextops-dev-pip-hub-agw"
        resource_group_key = "hub"
        allocation_method  = "Static"
        sku                = "Standard"
        zones              = ["1", "2", "3"]
      }
    }
  }

  assert {
    condition     = var.public_ips["agw"].sku == "Standard"
    error_message = "Public IP must be Standard SKU."
  }

  assert {
    condition     = var.public_ips["agw"].allocation_method == "Static"
    error_message = "Public IP must use Static allocation."
  }
}

run "bastion_valid" {
  command = plan

  variables {
    bastions = {
      hub_bastion = {
        name               = "nextops-dev-bastion-hub"
        resource_group_key = "hub"
        subnet_key         = "hub_bastion"
        public_ip_key      = "bastion"
        sku                = "Standard"
        zones              = ["1", "2", "3"]
      }
    }
  }

  assert {
    condition     = var.bastions["hub_bastion"].sku == "Standard"
    error_message = "Bastion must use Standard SKU."
  }
}