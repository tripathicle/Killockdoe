# ============================================================
# PUBLIC IP MODULE — INPUT VARIABLES
# ============================================================

variable "public_ips" {
  description = "Map of public IP key -> configuration. Keys are logical identifiers (agw, bastion, firewall)."
  type = map(object({
    name               = string
    resource_group_key = string
    allocation_method  = string
    sku                = string
    zones              = list(string)

    sku_tier                = optional(string, "Regional")
    ip_version              = optional(string, "IPv4")
    idle_timeout_in_minutes = optional(number, 4)
    domain_name_label       = optional(string, null)

    ddos_protection_mode    = optional(string, "VirtualNetworkInherited")
    ddos_protection_plan_id = optional(string, null)

    ip_tags = optional(map(string), null)
  }))

  validation {
    condition     = length(var.public_ips) > 0
    error_message = "At least one Public IP must be defined."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      contains(["Standard", "StandardV2"], pip.sku)
    ])
    error_message = "Public IP SKU must be 'Standard' or 'StandardV2'. Basic SKU was retired on Sept 30, 2025."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      pip.allocation_method == "Static"
    ])
    error_message = "allocation_method must be 'Static'. Dynamic allocation is not available for new public IPs."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      alltrue([
        for z in pip.zones :
        contains(["1", "2", "3"], z)
      ])
    ])
    error_message = "zones must contain only '1', '2', or '3'."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      contains(["Regional", "Global"], pip.sku_tier)
    ])
    error_message = "sku_tier must be 'Regional' or 'Global'."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      contains(["IPv4", "IPv6"], pip.ip_version)
    ])
    error_message = "ip_version must be 'IPv4' or 'IPv6'."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      contains(["Disabled", "Enabled", "VirtualNetworkInherited"], pip.ddos_protection_mode)
    ])
    error_message = "ddos_protection_mode must be 'Disabled', 'Enabled', or 'VirtualNetworkInherited'."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      pip.idle_timeout_in_minutes >= 4 && pip.idle_timeout_in_minutes <= 30
    ])
    error_message = "idle_timeout_in_minutes must be between 4 and 30."
  }
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }. Consumed from module.resource_group output."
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