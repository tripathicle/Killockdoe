# ============================================================
# AZURE FIREWALL POLICY MODULE — INPUT VARIABLES
# ============================================================

variable "firewall_policies" {
  description = "Map of Firewall Policy key -> configuration."
  type = map(object({
    name                     = string
    resource_group_key       = string
    sku_tier                 = string
    threat_intelligence_mode = optional(string, "Alert")
    dns_proxy_enabled        = optional(bool, true)
    dns_proxy_ip_addresses   = optional(list(string), [])
    idps_mode                = optional(string, "Deny")
    idps_private_traffic     = optional(bool, false)
    tls_inspection_enabled   = optional(bool, false)
  }))

  validation {
    condition     = length(var.firewall_policies) > 0
    error_message = "At least one Firewall Policy must be defined."
  }

  validation {
    condition = alltrue([
      for key, fp in var.firewall_policies :
      contains(["Premium"], fp.sku_tier)
    ])
    error_message = "Firewall Policy sku_tier must be 'Premium'."
  }

  validation {
    condition = alltrue([
      for key, fp in var.firewall_policies :
      contains(["Alert", "Deny", "Off"], fp.threat_intelligence_mode)
    ])
    error_message = "threat_intelligence_mode must be 'Alert', 'Deny', or 'Off'."
  }

  validation {
    condition = alltrue([
      for key, fp in var.firewall_policies :
      contains(["Deny", "Alert"], fp.idps_mode)
    ])
    error_message = "idps_mode must be 'Deny' or 'Alert'."
  }
}

variable "firewall_policy_network_rule_collection_groups" {
  description = "Map of Network rule collection group key -> configuration."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number

    rule_collections = list(object({
      name     = string
      priority = number
      action   = string

      rules = list(object({
        name                  = string
        description           = optional(string, "")
        protocols             = list(string)
        source_addresses      = optional(list(string), [])
        destination_addresses = optional(list(string), [])
        destination_ports     = list(string)
      }))
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, rcg in var.firewall_policy_network_rule_collection_groups :
      rcg.priority >= 100 && rcg.priority <= 65000
    ])
    error_message = "Network rule collection group priority must be between 100 and 65000."
  }
}

variable "firewall_policy_application_rule_collection_groups" {
  description = "Map of Application rule collection group key -> configuration."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number

    rule_collections = list(object({
      name     = string
      priority = number
      action   = string

      rules = list(object({
        name              = string
        description       = optional(string, "")
        source_addresses  = optional(list(string), [])
        destination_fqdns = optional(list(string), [])
        protocols = list(object({
          protocol_type = string
          port          = string
        }))
      }))
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, rcg in var.firewall_policy_application_rule_collection_groups :
      rcg.priority >= 100 && rcg.priority <= 65000
    ])
    error_message = "Application rule collection group priority must be between 100 and 65000."
  }
}

variable "firewall_policy_nat_rule_collection_groups" {
  description = "Map of NAT rule collection group key -> configuration."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number

    rule_collections = list(object({
      name     = string
      priority = number
      action   = string

      rules = list(object({
        name                = string
        description         = optional(string, "")
        source_addresses    = optional(list(string), [])
        destination_address = string
        destination_ports   = list(string)
        translated_address  = string
        translated_port     = string
        protocols           = list(string)
      }))
    }))
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, rcg in var.firewall_policy_nat_rule_collection_groups :
      rcg.priority >= 100 && rcg.priority <= 65000
    ])
    error_message = "NAT rule collection group priority must be between 100 and 65000."
  }

  validation {
    condition = alltrue([
      for key, rcg in var.firewall_policy_nat_rule_collection_groups :
      alltrue([
        for rc in rcg.rule_collections :
        alltrue([
          for r in rc.rules :
          length(trimspace(r.translated_address)) > 0 && length(trimspace(r.translated_port)) > 0
        ])
      ])
    ])
    error_message = "NAT rules must define non-empty translated_address and translated_port."
  }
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