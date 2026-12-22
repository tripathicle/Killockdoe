# ============================================================
# DIAGNOSTIC SETTINGS MODULE
# ============================================================
# Deploys Azure Monitor Diagnostic Settings for Azure Firewall
# to send logs and metrics to Log Analytics Workspace.
# azurerm 5.x schema: enabled_log/enabled_metric blocks with
# category argument; detailed configuration via Azure Portal.
# ============================================================

resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_settings

  name               = each.value.name
  target_resource_id = each.value.target_resource_id

  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "AzureFirewallApplicationRule"
  }

  enabled_metric {
    category = "AllMetrics"
  }

  lifecycle {
    precondition {
      condition     = each.value.target_resource_id == null || length(trimspace(each.value.target_resource_id)) > 0
      error_message = "Diagnostic setting target_resource_id must not be empty when provided."
    }
  }
}
