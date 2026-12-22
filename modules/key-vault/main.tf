# ============================================================
# KEY VAULT MODULE (Enterprise Security)
# ============================================================
# Enforced: RBAC authorization, purge protection, soft delete,
# private network access, Private Endpoint access.
# No secrets created at this stage — secrets injected via CI/CD or Key Vault API.
# ============================================================

resource "azurerm_key_vault" "this" {
  for_each = var.key_vaults

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  tenant_id = data.azurerm_client_config.current.tenant_id
  sku_name  = each.value.sku_name

  # Enterprise security enforcement
  soft_delete_retention_days = each.value.soft_delete_retention_days
  purge_protection_enabled   = each.value.purge_protection_enabled # must be true

  enabled_for_disk_encryption     = each.value.enabled_for_disk_encryption
  enabled_for_deployment          = each.value.enabled_for_deployment
  enabled_for_template_deployment = each.value.enabled_for_template_deployment

  # RBAC authorization required (replaces access policies)
  rbac_authorization_enabled = each.value.enable_rbac_authorization # must be true

  # Private network access only
  public_network_access_enabled = each.value.public_network_access_enabled # must be false

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(["standard", "premium"], each.value.sku_name)
      error_message = "Key Vault sku_name must be 'standard' or 'premium'."
    }
    precondition {
      condition     = each.value.soft_delete_retention_days >= 7 && each.value.soft_delete_retention_days <= 90
      error_message = "Key Vault soft_delete_retention_days must be between 7 and 90."
    }
    precondition {
      condition     = each.value.purge_protection_enabled == true
      error_message = "Key Vault purge_protection_enabled must be true (enterprise security requirement)."
    }
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "Key Vault public_network_access_enabled must be false (private access only)."
    }
    precondition {
      condition     = each.value.enable_rbac_authorization == true
      error_message = "Key Vault enable_rbac_authorization must be true (RBAC required, replaces access policies)."
    }
    postcondition {
      condition     = self.rbac_authorization_enabled == true
      error_message = "Key Vault RBAC authorization must be enabled after creation."
    }
    postcondition {
      condition     = self.purge_protection_enabled == true
      error_message = "Key Vault purge protection must be enabled after creation."
    }
  }
}

data "azurerm_client_config" "current" {}
