# ============================================================
# NEGATIVE TESTS — Invalid configurations must be rejected
# ============================================================

variables {
  project_name = "nextops"
  environment  = "dev"
  location     = "swedencentral"
}

run "invalid_environment_rejected" {
  command = plan

  variables {
    environment = "production"
  }

  expect_failures = [
    var.environment,
  ]
}

run "rg_name_ends_with_period_rejected" {
  command = plan

  variables {
    resource_groups = {
      hub   = { name = "nextops-dev-rg-hub.", location = "swedencentral" }
      spoke = { name = "nextops-dev-rg-spoke", location = "swedencentral" }
    }
  }

  expect_failures = [
    var.resource_groups,
  ]
}

run "storage_public_access_rejected" {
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
        public_network_access    = "Enabled"
      }
    }
  }

  expect_failures = [
    var.storage_accounts,
  ]
}

run "storage_name_uppercase_rejected" {
  command = plan

  variables {
    storage_accounts = {
      spoke = {
        name                     = "NextOpsDevStore"
        resource_group_key       = "spoke"
        account_tier             = "Standard"
        account_replication_type = "LRS"
        access_tier              = "Hot"
        min_tls_version          = "TLS1_2"
        public_network_access    = "Disabled"
      }
    }
  }

  expect_failures = [
    var.storage_accounts,
  ]
}

run "key_vault_purge_protection_false_rejected" {
  command = plan

  variables {
    key_vaults = {
      kv_workload = {
        name                          = "nextops-dev-kv"
        resource_group_key            = "hub"
        sku_name                      = "standard"
        soft_delete_retention_days    = 90
        purge_protection_enabled      = false
        public_network_access_enabled = false
        rbac_authorization_enabled    = true
      }
    }
  }

  expect_failures = [
    var.key_vaults,
  ]
}

run "public_ip_dynamic_allocation_rejected" {
  command = plan

  variables {
    public_ips = {
      agw = {
        name               = "nextops-dev-pip-hub-agw"
        resource_group_key = "hub"
        allocation_method  = "Dynamic"
        sku                = "Standard"
        zones              = ["1", "2", "3"]
      }
    }
  }

  expect_failures = [
    var.public_ips,
  ]
}

run "bastion_basic_sku_rejected" {
  command = plan

  variables {
    bastions = {
      hub_bastion = {
        name               = "nextops-dev-bastion-hub"
        resource_group_key = "hub"
        subnet_key         = "hub_bastion"
        public_ip_key      = "bastion"
        sku                = "Basic"
        zones              = ["1", "2", "3"]
      }
    }
  }

  expect_failures = [
    var.bastions,
  ]
}