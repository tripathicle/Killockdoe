# ============================================================
# LOAD BALANCER OUTPUTS
# ============================================================

output "load_balancers" {
  description = "Map of LB key -> { id }"
  value = {
    for key, lb in azurerm_lb.this :
    key => {
      id = lb.id
    }
  }
}

output "backend_address_pools" {
  description = "Map of LB key -> backend address pool id"
  value = {
    for key, pool in azurerm_lb_backend_address_pool.this :
    key => {
      id = pool.id
    }
  }
}
