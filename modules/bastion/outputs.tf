# ============================================================
# AZURE BASTION MODULE — OUTPUTS
# ============================================================

output "bastions" {
  description = "Map of Bastion key -> { id, name, dns_name }. Consumed by diagnostics and audit."
  value = {
    for key, bastion in azurerm_bastion_host.this :
    key => {
      id       = bastion.id
      name     = bastion.name
      dns_name = bastion.dns_name
    }
  }
}