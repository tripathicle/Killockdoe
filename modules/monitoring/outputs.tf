# ============================================================
# MONITORING MODULE — OUTPUTS
# ============================================================

output "monitoring" {
  description = "Monitoring resources (Log Analytics, Application Insights)."
  value = {
    log_analytics_workspace = {
      id   = azurerm_log_analytics_workspace.this.id
      name = azurerm_log_analytics_workspace.this.name
    }
    application_insights = {
      id                  = azurerm_application_insights.this.id
      name                = azurerm_application_insights.this.name
      connection_string   = azurerm_application_insights.this.connection_string
      instrumentation_key = azurerm_application_insights.this.instrumentation_key
    }
  }
}