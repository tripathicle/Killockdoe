# ============================================================
# APPLICATION GATEWAY WAF_v2 MODULE — AzureRM 5.16.0
# ============================================================
# Deploys WAF_v2 Application Gateway in Hub snet-hub-agw.
# Public IP is consumed from module.public_ip (not created here).
# WAF Policy is a separate resource (azurerm_web_application_firewall_policy).
# Autoscaling enabled by default for production.
# ============================================================

resource "azurerm_web_application_firewall_policy" "this" {
  for_each = var.application_gateways

  name                = "${each.value.name}-waf-policy"
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  location            = var.resource_groups[each.value.resource_group_key].location

  policy_settings {
    enabled                     = true
    mode                        = each.value.waf_mode
    request_body_check          = true
    max_request_body_size_in_kb = 128
    file_upload_limit_in_mb     = 100
  }

  managed_rules {
    managed_rule_set {
      type    = "OWASP"
      version = each.value.waf_rule_set_version
    }
  }

  tags = var.common_tags
}

resource "azurerm_application_gateway" "this" {
  for_each = var.application_gateways

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  sku {
    name = each.value.sku_name
    tier = each.value.sku_tier
  }

  autoscale_configuration {
    min_capacity = each.value.min_capacity
    max_capacity = each.value.max_capacity
  }

  zones = each.value.zones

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
    public_ip_address_id = var.public_ips[each.value.public_ip_key].id
  }

  backend_address_pool {
    name         = each.value.backend_pool_name
    ip_addresses = each.value.backend_ip_addresses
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
    name                                      = each.value.probe_name
    protocol                                  = "Http"
    path                                      = each.value.probe_path
    interval                                  = 30
    unhealthy_threshold                       = 3
    timeout                                   = 5
    pick_host_name_from_backend_http_settings = true
    match {
      status_code = ["200"]
    }
  }

  http_listener {
    name                           = each.value.http_listener_name
    frontend_ip_configuration_name = each.value.frontend_ip_configuration_name
    frontend_port_name             = each.value.frontend_port_name
    protocol                       = "Http"
  }

  request_routing_rule {
    name                       = each.value.request_routing_rule_name
    rule_type                  = "Basic"
    http_listener_name         = each.value.http_listener_name
    backend_address_pool_name  = each.value.backend_pool_name
    backend_http_settings_name = each.value.backend_http_settings_name
    priority                   = each.value.request_routing_rule_priority
  }

  firewall_policy_id                = azurerm_web_application_firewall_policy.this[each.key].id
  force_firewall_policy_association = true

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(["WAF_v2", "Standard_v2"], each.value.sku_name)
      error_message = "sku_name must be 'WAF_v2' or 'Standard_v2'."
    }

    precondition {
      condition     = var.subnets[each.value.subnet_key].name == "snet-hub-agw"
      error_message = "Application Gateway must be deployed in subnet 'snet-hub-agw'."
    }

    precondition {
      condition     = length(each.value.backend_ip_addresses) > 0
      error_message = "backend_ip_addresses must not be empty."
    }

    precondition {
      condition     = each.value.min_capacity >= 2 && each.value.max_capacity >= each.value.min_capacity
      error_message = "min_capacity must be >= 2 and max_capacity >= min_capacity."
    }

    precondition {
      condition     = contains(keys(var.public_ips), each.value.public_ip_key)
      error_message = "public_ip_key '${each.value.public_ip_key}' does not exist."
    }
  }
}