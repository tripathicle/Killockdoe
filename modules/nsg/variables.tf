# ============================================================
# NSG MODULE — INPUT VARIABLES
# ============================================================

variable "network_security_groups" {
  description = "Map of NSG key -> configuration. Keys are logical identifiers used by nsg-association."
  type = map(object({
    name               = string
    resource_group_key = string

    security_rules = map(object({
      name                         = string
      priority                     = number
      direction                    = string
      access                       = string
      protocol                     = string
      source_port_range            = optional(string, "*")
      destination_port_range       = optional(string, "*")
      source_address_prefix        = optional(string, null)
      destination_address_prefix   = optional(string, null)
      source_address_prefixes      = optional(list(string), null)
      destination_address_prefixes = optional(list(string), null)
      description                  = string
    }))
  }))

  validation {
    condition     = length(var.network_security_groups) > 0
    error_message = "At least one Network Security Group must be defined."
  }

  validation {
    condition = alltrue([
      for nsg_key, nsg in var.network_security_groups :
      length(trimspace(nsg.name)) > 0
    ])
    error_message = "Every NSG must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for nsg_key, nsg in var.network_security_groups :
      alltrue([
        for rule_key, rule in nsg.security_rules :
        rule.priority >= 100 && rule.priority <= 4096
      ])
    ])
    error_message = "Every NSG rule priority must be between 100 and 4096."
  }

  validation {
    condition = alltrue([
      for nsg_key, nsg in var.network_security_groups :
      alltrue([
        for rule_key, rule in nsg.security_rules :
        length(trimspace(rule.description)) > 0
      ])
    ])
    error_message = "Every NSG rule must have a non-empty description."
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