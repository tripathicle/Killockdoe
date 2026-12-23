# ============================================================
# DIAGNOSTIC SETTINGS MODULE — OUTPUTS
# ============================================================

output "diagnostic_settings" {
  description = "Map of Diagnostic Setting key -> { id, name }."
  value = {
    for key, ds in azurerm_monitor_diagnostic_setting.this :
    key => {
      id   = ds.id
      name = ds.name
    }
  }
}