# ============================================================
# KEY VAULT MODULE — AzureRM 5.16.0
# ============================================================
# Enterprise security enforced:
#   - RBAC authorization (rbac_authorization_enabled = true)
#   - Purge protection enabled
#   - Public network access disabled
#   - Soft delete retention 7-90 days
#
# AzureRM 5.x note:
#   enable_rbac_authorization REMOVED.
#   Use rbac_authorization_enabled (Required) instead.
# ============================================================

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "this" {
  for_each = var.key_vaults

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  tenant_id = data.azurerm_client_config.current.tenant_id
  sku_name  = each.value.sku_name

  soft_delete_retention_days = each.value.soft_delete_retention_days
  purge_protection_enabled   = each.value.purge_protection_enabled

  enabled_for_disk_encryption     = each.value.enabled_for_disk_encryption
  enabled_for_deployment          = each.value.enabled_for_deployment
  enabled_for_template_deployment = each.value.enabled_for_template_deployment

  # AzureRM 5.x: rbac_authorization_enabled is Required
  rbac_authorization_enabled = each.value.rbac_authorization_enabled

  public_network_access_enabled = each.value.public_network_access_enabled

  tags = var.common_tags

  lifecycle {
    # ---- Name guardrail: 3-24 chars, alphanumeric + hyphens only ----
    precondition {
      condition     = can(regex("^[a-zA-Z0-9-]{3,24}$", each.value.name))
      error_message = "Key Vault name must be 3-24 characters, alphanumeric and hyphens only."
    }

    # ---- SKU guardrail ----
    precondition {
      condition     = contains(["standard", "premium"], each.value.sku_name)
      error_message = "Key Vault sku_name must be 'standard' or 'premium'."
    }

    # ---- Soft delete retention guardrail ----
    precondition {
      condition     = each.value.soft_delete_retention_days >= 7 && each.value.soft_delete_retention_days <= 90
      error_message = "soft_delete_retention_days must be between 7 and 90."
    }

    # ---- Purge protection enforced ----
    precondition {
      condition     = each.value.purge_protection_enabled == true
      error_message = "purge_protection_enabled must be true (enterprise security requirement)."
    }

    # ---- Public access disabled enforced ----
    precondition {
      condition     = each.value.public_network_access_enabled == false
      error_message = "public_network_access_enabled must be false (private access only)."
    }

    # ---- RBAC enforced ----
    precondition {
      condition     = each.value.rbac_authorization_enabled == true
      error_message = "rbac_authorization_enabled must be true (RBAC required, replaces access policies)."
    }

    # ---- Reference integrity ----
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    # ---- Postconditions ----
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