# ============================================================
# RESOURCE GROUP MODULE — AzureRM 5.16.0
# ============================================================
# Manages one or more Azure Resource Groups via map(object).
# Follows the map(object) + for_each pattern used across all
# child modules in this landing zone.
#
# AzureRM 5.x compatibility:
#   - azurerm_resource_group has no breaking changes in 5.x
#   - Provider-level resource_provider_registrations defaults
#     to "none" in 5.x — configure in root provider block
# ============================================================

resource "azurerm_resource_group" "this" {
  for_each = var.resource_groups

  name     = each.value.name
  location = each.value.location
  tags     = var.common_tags

  lifecycle {
    # Guardrail: RG names must be non-empty and follow Azure rules.
    # Azure RG naming: alphanumeric, underscores, hyphens, periods;
    # cannot end with a period; max 90 characters.
    precondition {
      condition     = length(trimspace(each.value.name)) > 0
      error_message = "Resource Group name must not be empty."
    }

    precondition {
      condition     = can(regex("^[a-zA-Z0-9._-]+$", each.value.name))
      error_message = "Resource Group name must contain only alphanumeric characters, underscores, hyphens, and periods."
    }

    precondition {
      condition     = length(each.value.name) <= 90
      error_message = "Resource Group name must be 90 characters or fewer (Azure limit)."
    }

    precondition {
      condition     = !endswith(each.value.name, ".")
      error_message = "Resource Group name must not end with a period."
    }

    precondition {
      condition     = length(trimspace(each.value.location)) > 0
      error_message = "Resource Group location must not be empty."
    }

    # Production safety: prevent accidental RG deletion (cascades to all
    # resources inside). Set prevent_destroy = false explicitly for
    # ephemeral/dev environments where teardown is expected.
    prevent_destroy = true
  }
}