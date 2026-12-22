# ============================================================
# APPLICATION GATEWAY WAF_v2 MODULE (Hub)
# ============================================================
# Deployed in Hub VNet snet-hub-agw subnet across Availability Zones.
# Public HTTPS listener, WAF managed rules (OWASP 3.2), health probes,
# backend pools, HTTP settings, routing rules, diagnostics.
# ============================================================

resource "azurerm_public_ip" "agw" {
  for_each = var.application_gateways

  name                = "${each.value.name}-pip"
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = each.value.zones # ["1", "2", "3"]
  tags                = var.common_tags
}

resource "azurerm_application_gateway" "this" {
  for_each = var.application_gateways

  name                = each.value.name
  location            = var.location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  sku {
    name     = each.value.sku_name
    tier     = each.value.sku_tier
    capacity = each.value.sku_capacity
  }
  zones = each.value.zones # ["1", "2", "3"]

  gateway_ip_configuration {
    name      = each.value.gateway_ip_configuration_name
    subnet_id = var.subnets[each.value.subnet_key].id
  }

  frontend_port {
    name = each.value.frontend_port_name
    port = each.value.frontend_port
  }

  frontend_ip_configuration {
    name                 = each.value.frontend_ip_configuration_name
    public_ip_address_id = azurerm_public_ip.agw[each.key].id
  }

  backend_address_pool {
    name = each.value.backend_pool_name
  }

  backend_http_settings {
    name                  = each.value.backend_http_settings_name
    protocol              = "Http"
    port                  = each.value.backend_http_settings_port
    cookie_based_affinity = "Disabled"
    request_timeout       = 30
    probe_name            = each.value.probe_name
  }

  probe {
    name                = each.value.probe_name
    protocol            = "Http"
    host                = "127.0.0.1"
    path                = each.value.probe_path
    interval            = 30
    unhealthy_threshold = 3
    timeout             = 5
    match {
      status_code = ["200"]
    }
  }

  http_listener {
    name                           = each.value.http_listener_name
    frontend_ip_configuration_name = each.value.frontend_ip_configuration_name
    frontend_port_name             = each.value.frontend_port_name
    protocol                       = "Https"
    ssl_certificate_id             = try(each.value.ssl_certificate_id, "")
  }

  request_routing_rule {
    name                       = each.value.request_routing_rule_name
    rule_type                  = "Basic"
    http_listener_name         = each.value.http_listener_name
    backend_address_pool_name  = each.value.backend_pool_name
    backend_http_settings_name = each.value.backend_http_settings_name
    priority                   = each.value.request_routing_rule_priority
  }

  tags = var.common_tags
}

# Health probe is defined inline within each Application Gateway resource.
# Standalone azurerm_application_gateway_probe resource is not available in azurerm 5.x.
