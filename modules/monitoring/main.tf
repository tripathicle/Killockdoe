# ============================================================
# MONITORING MODULE (Log Analytics + Application Insights)
# ============================================================
# Centralized infrastructure logs, diagnostic settings, alerts.
# ============================================================

resource "azurerm_log_analytics_workspace" "this" {
  name                = var.log_analytics_workspace_name
  location            = var.location
  resource_group_name = var.resource_groups[var.log_analytics_workspace_resource_group_key].name
  sku                 = var.log_analytics_sku
  retention_in_days   = var.log_analytics_retention_in_days
  tags                = var.common_tags
}

resource "azurerm_application_insights" "this" {
  name                = var.application_insights_name
  location            = var.location
  resource_group_name = var.resource_groups[var.application_insights_resource_group_key].name
  application_type    = var.application_insights_application_type
  retention_in_days   = var.application_insights_retention_in_days
  tags                = var.common_tags
}
