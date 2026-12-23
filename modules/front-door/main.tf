# ============================================================
# FRONT DOOR MODULE — AzureRM 5.16.0
# ============================================================
# Azure Front Door Standard/Premium via azurerm_cdn_frontdoor_*.
# Origin host_name MUST be the real backend FQDN (e.g. AGW public
# IP or custom hostname), never the Front Door endpoint itself.
# ============================================================

resource "azurerm_cdn_frontdoor_profile" "this" {
  for_each = var.front_doors

  name                = each.value.name
  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  sku_name            = each.value.sku_name
  tags                = var.common_tags
}

resource "azurerm_cdn_frontdoor_endpoint" "this" {
  for_each = var.front_doors

  name                     = each.value.frontend_endpoint_name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this[each.key].id
  tags                     = var.common_tags
}

resource "azurerm_cdn_frontdoor_origin_group" "this" {
  for_each = var.front_doors

  name                     = "origin-group-${each.key}"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.this[each.key].id

  load_balancing {
    sample_size                        = 4
    successful_samples_required        = 3
    additional_latency_in_milliseconds = 50
  }

  health_probe {
    protocol            = each.value.origin_health_probe_protocol
    interval_in_seconds = each.value.origin_health_probe_interval
    path                = each.value.origin_health_probe_path
    request_type        = "HEAD"
  }
}

resource "azurerm_cdn_frontdoor_origin" "this" {
  for_each = var.front_doors

  name                          = "origin-${each.key}"
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.this[each.key].id

  # Real backend FQDN (AGW public IP or custom hostname)
  host_name          = each.value.origin_host_name
  origin_host_header = try(each.value.origin_host_header, each.value.origin_host_name)

  http_port  = each.value.origin_http_port
  https_port = each.value.origin_https_port

  certificate_name_check_enabled = each.value.origin_certificate_check
  enabled                        = true
  priority                       = 1
  weight                         = 100
}

resource "azurerm_cdn_frontdoor_route" "this" {
  for_each = var.front_doors

  name                          = "route-${each.key}"
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.this[each.key].id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.this[each.key].id

  cdn_frontdoor_origin_ids = [
    azurerm_cdn_frontdoor_origin.this[each.key].id
  ]

  enabled                = true
  forwarding_protocol    = each.value.forwarding_protocol
  https_redirect_enabled = each.value.https_redirect_enabled
  link_to_default_domain = true
  supported_protocols    = each.value.supported_protocols
  patterns_to_match      = ["/*"]

  lifecycle {
    precondition {
      condition = (
        !each.value.https_redirect_enabled ||
        contains(each.value.supported_protocols, "Http")
      )
      error_message = "https_redirect_enabled = true requires 'Http' in supported_protocols."
    }
  }
}