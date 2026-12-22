# ============================================================
# APPLICATION GATEWAY VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "application_gateways" {
  description = "Application Gateway WAF_v2 configuration (Hub)."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string # snet-hub-agw

    sku_name     = string # WAF_v2
    sku_tier     = string # WAF_v2
    sku_capacity = optional(number, 2)
    zones        = list(string) # ["1", "2", "3"]

    gateway_ip_configuration_name  = string
    frontend_ip_configuration_name = string
    frontend_port_name             = string
    frontend_port                  = number # 443
    http_listener_name             = string

    ssl_certificate_data     = optional(string, null) # Base64-encoded PFX certificate data
    ssl_certificate_password = optional(string, null) # Password for the PFX certificate

    backend_pool_name          = string
    backend_http_settings_name = string
    backend_http_settings_port = number # 80
    probe_name                 = string
    probe_path                 = string # /healthz

    request_routing_rule_name     = string
    request_routing_rule_priority = number # 100
  }))
  validation {
    condition     = length(var.application_gateways) > 0
    error_message = "At least one Application Gateway must be defined."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : contains(["WAF_v2", "Standard_v2"], agw.sku_name)])
    error_message = "Application Gateway sku_name must be 'WAF_v2' or 'Standard_v2'."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : agw.frontend_port >= 1 && agw.frontend_port <= 65535])
    error_message = "Application Gateway frontend_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : agw.backend_http_settings_port >= 1 && agw.backend_http_settings_port <= 65535])
    error_message = "Application Gateway backend_http_settings_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : agw.request_routing_rule_priority >= 1 && agw.request_routing_rule_priority <= 65500])
    error_message = "Application Gateway routing rule priority must be between 1 and 65500."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : alltrue([for zone in agw.zones : contains(["1", "2", "3"], zone)])])
    error_message = "Application Gateway zones must contain only '1', '2', or '3'."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}
