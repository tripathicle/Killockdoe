# ============================================================
# NSG VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "network_security_groups" {
  description = "Network Security Group configuration with documented rules."
  type = map(object({
    name               = string
    resource_group_key = string

    security_rules = map(object({
      name                         = string
      priority                     = number
      direction                    = string # Inbound | Outbound
      access                       = string # Allow | Deny
      protocol                     = string # Tcp | Udp | Asterisk (*)
      source_port_range            = optional(string, "*")
      destination_port_range       = optional(string, "*")
      source_address_prefix        = optional(string)
      destination_address_prefix   = optional(string)
      source_address_prefixes      = optional(list(string))
      destination_address_prefixes = optional(list(string))
      description                  = optional(string) # purpose of the rule
    }))
  }))
  validation {
    condition     = length(var.network_security_groups) > 0
    error_message = "At least one Network Security Group must be defined."
  }
  validation {
    condition     = alltrue([for nsg_key, nsg in var.network_security_groups : alltrue([for rule_key, rule in nsg.security_rules : rule.priority >= 100 && rule.priority <= 4096])])
    error_message = "NSG rule priority must be between 100 and 4096."
  }
  validation {
    condition     = alltrue([for nsg_key, nsg in var.network_security_groups : alltrue([for rule_key, rule in nsg.security_rules : contains(["Inbound", "Outbound"], rule.direction)])])
    error_message = "NSG rule direction must be 'Inbound' or 'Outbound'."
  }
  validation {
    condition     = alltrue([for nsg_key, nsg in var.network_security_groups : alltrue([for rule_key, rule in nsg.security_rules : contains(["Allow", "Deny"], rule.access)])])
    error_message = "NSG rule access must be 'Allow' or 'Deny'."
  }
  validation {
    condition     = alltrue([for nsg_key, nsg in var.network_security_groups : alltrue([for rule_key, rule in nsg.security_rules : contains(["Tcp", "Udp", "*"], rule.protocol)])])
    error_message = "NSG rule protocol must be 'Tcp', 'Udp', or '*'."
  }
  validation {
    condition     = alltrue([for nsg_key, nsg in var.network_security_groups : alltrue([for rule_key, rule in nsg.security_rules : length(trimspace(rule.description)) > 0])])
    error_message = "Every NSG rule must have a non-empty description documenting source/dest/port/protocol/purpose."
  }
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
