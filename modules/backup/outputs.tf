# ============================================================
# BACKUP OUTPUTS
# ============================================================

output "backup" {
  description = "Backup configuration details"
  value = {
    recovery_services_vault_id   = azurerm_recovery_services_vault.this.id
    recovery_services_vault_name = azurerm_recovery_services_vault.this.name
    rpo_hours                    = var.rpo_hours
    rto_hours                    = var.rto_hours
    storage_replication          = "Geo-Redundant (GRS)"
  }
}
