# ============================================================
# LOAD BALANCER MODULE — OUTPUTS
# ============================================================

output "load_balancers" {
  description = "Map of LB key -> { id, name, frontend_private_ip_address }."
  value = {
    for key, lb in azurerm_lb.this :
    key => {
      id                        = lb.id
      name                      = lb.name
      frontend_private_ip_address = lb.frontend_ip_configuration[0].private_ip_address
    }
  }
}

output "backend_address_pools" {
  description = "Map of LB key -> { id, name }."
  value = {
    for key, pool in azurerm_lb_backend_address_pool.this :
    key => {
      id   = pool.id
      name = pool.name
    }
  }
}