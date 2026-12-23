# ============================================================
# MONITORING MODULE — AzureRM 5.16.0
# ============================================================
# Log Analytics Workspace + workspace-based Application Insights.
#
# AzureRM 5.x note:
#   Application Insights MUST be workspace-based (workspace_id).
#   Classic Application Insights is deprecated.
# ============================================================

resource "azurerm_log_analytics_workspace" "this" {
  name                = var.log_analytics_workspace_name
  location            = var.resource_groups[var.log_analytics_workspace_resource_group_key].location
  resource_group_name = var.resource_groups[var.log_analytics_workspace_resource_group_key].name

  sku               = var.log_analytics_sku
  retention_in_days = var.log_analytics_retention_in_days

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = can(regex("^[a-z0-9][a-z0-9-]{2,61}[a-z0-9]$", var.log_analytics_workspace_name))
      error_message = "Log Analytics workspace name must be 4-63 chars, lowercase alphanumeric and hyphens, cannot start/end with hyphen."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), var.log_analytics_workspace_resource_group_key)
      error_message = "log_analytics_workspace_resource_group_key '${var.log_analytics_workspace_resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_application_insights" "this" {
  name                = var.application_insights_name
  location            = var.resource_groups[var.application_insights_resource_group_key].location
  resource_group_name = var.resource_groups[var.application_insights_resource_group_key].name

  application_type  = var.application_insights_application_type
  retention_in_days = var.application_insights_retention_in_days

  # Workspace-based Application Insights (required; classic is deprecated)
  workspace_id = azurerm_log_analytics_workspace.this.id

  tags = var.common_tags

  lifecycle {
    precondition {
      condition = contains(
        [30, 60, 90, 120, 180, 270, 365, 550, 730],
        var.application_insights_retention_in_days
      )
      error_message = "Application Insights retention_in_days must be one of: 30, 60, 90, 120, 180, 270, 365, 550, 730."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), var.application_insights_resource_group_key)
      error_message = "application_insights_resource_group_key '${var.application_insights_resource_group_key}' does not exist."
    }
  }
}