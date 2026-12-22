# ============================================================
# VMSS OUTPUTS
# ============================================================

output "vmss_scale_sets" {
  description = "Map of VMSS key -> { id, name, lb_id }"
  value = {
    for key, lb in azurerm_lb.vmss_lb :
    key => {
      id    = lb.id
      name  = lb.name
      lb_id = lb.id
    }
  }
}
