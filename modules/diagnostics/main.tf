# ============================================================
# DIAGNOSTIC SETTINGS MODULE — AzureRM 5.16.0
# ============================================================
# Sends resource logs and metrics to Log Analytics Workspace.
#
# AzureRM 5.x notes:
#   - `metric` block REMOVED → use `enabled_metric`
#   - `retention_policy` block REMOVED
#   - `enabled_log` supports `category` or `category_group`
#   - `target_resource_id` is Required (cannot be null)
# ============================================================

resource "azurerm_monitor_diagnostic_setting" "this" {
  for_each = var.diagnostic_settings

  name               = each.value.name
  target_resource_id = each.value.target_resource_id

  log_analytics_workspace_id      = var.log_analytics_workspace_id
  log_analytics_destination_type  = try(each.value.log_analytics_destination_type, "Dedicated")

  dynamic "enabled_log" {
    for_each = each.value.logs
    content {
      category       = try(enabled_log.value.category, null)
      category_group = try(enabled_log.value.category_group, null)
    }
  }

  dynamic "enabled_metric" {
    for_each = each.value.metrics
    content {
      category = enabled_metric.value.category
    }
  }

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.target_resource_id)) > 0
      error_message = "target_resource_id must not be empty."
    }

    precondition {
      condition     = can(regex("^/subscriptions/", each.value.target_resource_id))
      error_message = "target_resource_id must be a valid Azure resource ID starting with /subscriptions/."
    }

    precondition {
      condition = (
        length(each.value.logs) > 0 || length(each.value.metrics) > 0
      )
      error_message = "At least one log or metric must be enabled."
    }

    precondition {
      condition = alltrue([
        for log in each.value.logs :
        try(log.category, null) != null || try(log.category_group, null) != null
      ])
      error_message = "Each log entry must define either category or category_group."
    }
  }
}