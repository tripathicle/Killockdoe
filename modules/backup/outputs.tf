# ============================================================
# AZURE BACKUP MODULE — OUTPUTS
# ============================================================

output "backup" {
  description = "Backup configuration details."
  value = {
    recovery_services_vault_id   = azurerm_recovery_services_vault.this.id
    recovery_services_vault_name = azurerm_recovery_services_vault.this.name
    backup_policy_id             = azurerm_backup_policy_vm.this.id
    backup_policy_name           = azurerm_backup_policy_vm.this.name
    protected_vms                = { for k, v in azurerm_backup_protected_vm.this : k => v.id }
  }
}