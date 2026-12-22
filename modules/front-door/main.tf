# ============================================================
# FRONT DOOR MODULE
# ============================================================
# Azure Front Door Standard/Premium with frontend endpoint,
# backend pool, health probe, load balancing, and routing rule.
# Follows the same map(object) pattern as other modules.
# ============================================================

resource "azurerm_frontdoor" "this" {
  for_each = var.front_doors

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  frontend_endpoint {
    name      = each.value.frontend_endpoint_name
    host_name = each.value.frontend_endpoint_host_name
  }

  backend_pool {
    name                = "backend-pool-${each.key}"
    load_balancing_name = "lb-${each.key}"
    health_probe_name   = "hp-${each.key}"
    backend {
      address     = var.resource_groups[each.value.resource_group_key].name
      host_header = var.resource_groups[each.value.resource_group_key].name
      http_port   = 80
      https_port  = 443
    }
  }

  backend_pool_load_balancing {
    name = "lb-${each.key}"
  }

  backend_pool_health_probe {
    name     = "hp-${each.key}"
    path     = "/healthz"
    protocol = "Http"
  }

  routing_rule {
    name               = "rule-${each.key}"
    frontend_endpoints = [each.value.frontend_endpoint_name]
    accepted_protocols = ["Http", "Https"]
    patterns_to_match  = ["/*"]
  }

  tags = var.tags
}
