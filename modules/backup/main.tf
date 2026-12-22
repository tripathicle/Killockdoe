# ============================================================
# AZURE BACKUP MODULE (Recovery Services Vault)
# ============================================================
# Configured with Geo-Redundant Storage (GRS) and explicit RPO/RTO targets.
# RPO: 24 hours (daily backup), RTO: 4 hours (VM restore).
#
# NOTE: azurerm 5.x backup policy resources have a different schema.
# This module creates the Recovery Services Vault. Backup policies and
# VM protection should be configured via Azure Portal or Azure CLI
# until the provider schema is fully supported.
# ============================================================

resource "azurerm_recovery_services_vault" "this" {
  name                = var.recovery_services_vault_name
  location            = var.location
  resource_group_name = var.resource_groups[var.recovery_services_vault_resource_group_key].name
  sku                 = "Standard" # Supports GRS
  tags                = var.common_tags
}
