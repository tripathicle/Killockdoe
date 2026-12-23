variable "application_gateways" {
  description = "Map of Application Gateway key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku_name     = string
    sku_tier     = string
    min_capacity = optional(number, 2)
    max_capacity = optional(number, 10)
    zones        = list(string)

    gateway_ip_configuration_name  = string
    frontend_ip_configuration_name = string
    frontend_port_name             = string
    frontend_port                  = number
    http_listener_name             = string

    backend_pool_name          = string
    backend_ip_addresses       = list(string)
    backend_http_settings_name = string
    backend_http_settings_port = number
    probe_name                 = string
    probe_path                 = string

    request_routing_rule_name     = string
    request_routing_rule_priority = number

    waf_mode             = optional(string, "Prevention")
    waf_rule_set_version = optional(string, "3.2")
  }))

  validation {
    condition     = length(var.application_gateways) > 0
    error_message = "At least one Application Gateway must be defined."
  }

  validation {
    condition = alltrue([
      for key, agw in var.application_gateways :
      contains(["WAF_v2", "Standard_v2"], agw.sku_name)
    ])
    error_message = "sku_name must be 'WAF_v2' or 'Standard_v2'."
  }

  validation {
    condition = alltrue([
      for key, agw in var.application_gateways :
      contains(["Detection", "Prevention"], agw.waf_mode)
    ])
    error_message = "waf_mode must be 'Detection' or 'Prevention'."
  }

  validation {
    condition = alltrue([
      for key, agw in var.application_gateways :
      alltrue([
        for z in agw.zones :
        contains(["1", "2", "3"], z)
      ])
    ])
    error_message = "zones must contain only '1', '2', or '3'."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key, resource_group_name }."
  type = map(object({
    id                  = string
    name                = string
    address_prefixes    = list(string)
    vnet_key            = string
    resource_group_name = string
  }))
}

variable "public_ips" {
  description = "Map of public IP key -> { id, name, ip_address, fqdn, zones, sku }."
  type = map(object({
    id         = string
    name       = string
    ip_address = string
    fqdn       = string
    zones      = list(string)
    sku        = string
  }))
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}