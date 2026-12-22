# ============================================================
# BASTION OUTPUTS
# ============================================================

output "bastions" {
  description = "Map of Bastion key -> { id, name }"
  value = {
    for key, bastion in azurerm_bastion_host.this :
    key => {
      id   = bastion.id
      name = bastion.name
    }
  }
}
