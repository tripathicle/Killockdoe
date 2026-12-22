# ============================================================
# AZURE FIREWALL POLICY VARIABLES (Premium)
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "firewall_policies" {
  description = "Azure Firewall Premium Policy configuration."
  type = map(object({
    name                                    = string
    resource_group_key                      = string
    sku_tier                                = string # Premium
    threat_intelligence_mode                = optional(string, "Alert")
    dns_proxy_enabled                       = optional(bool, true)
    dns_proxy_ip_addresses                  = optional(list(string), [])
    idps_mode                               = optional(string, "Deny")
    idps_private_traffic                    = optional(bool, false)
    tls_inspection_enabled                  = optional(bool, false)
    tls_inspection_cert_key_vault_secret_id = optional(string, null)
  }))
  validation {
    condition     = length(var.firewall_policies) > 0
    error_message = "At least one Firewall Policy must be defined."
  }
  validation {
    condition     = alltrue([for key, fp in var.firewall_policies : contains(["Premium"], fp.sku_tier)])
    error_message = "Firewall Policy sku_tier must be 'Premium'."
  }
  validation {
    condition     = alltrue([for key, fp in var.firewall_policies : contains(["Alert", "Deny", "Off"], fp.threat_intelligence_mode)])
    error_message = "Threat intelligence mode must be 'Alert', 'Deny', or 'Off'."
  }
  validation {
    condition     = alltrue([for key, fp in var.firewall_policies : contains(["Deny", "Alert"], fp.idps_mode)])
    error_message = "IDPS mode must be 'Deny' or 'Alert'."
  }
}

variable "firewall_policy_network_rule_collection_groups" {
  description = "Network rule collection groups for Firewall Policy."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number
    action             = string # Allow | Deny
    rule_collections = list(object({
      name                     = string
      action                   = string # Allow | Deny
      description              = optional(string, "")
      source_ip_addresses      = optional(list(string), [])
      destination_ip_addresses = optional(list(string), [])
      destination_fqdns        = optional(list(string), [])
      destination_urls         = optional(list(string), [])
      protocols = list(object({
        protocol_type = string # TCP | UDP | ICMP | Any
        port          = string
      }))
    }))
  }))
  default = {}
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_network_rule_collection_groups : rcg.priority >= 100 && rcg.priority <= 65000])
    error_message = "Network rule collection group priority must be between 100 and 65000."
  }
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_network_rule_collection_groups : contains(["Allow", "Deny"], rcg.action)])
    error_message = "Network rule collection group action must be 'Allow' or 'Deny'."
  }
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_network_rule_collection_groups : alltrue([for rc in rcg.rule_collections : contains(["TCP", "UDP", "ICMP", "Any"], rc.protocols[0].protocol_type)])])
    error_message = "Network rule protocol type must be 'TCP', 'UDP', 'ICMP', or 'Any'."
  }
}

variable "firewall_policy_application_rule_collection_groups" {
  description = "Application rule collection groups for Firewall Policy."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number
    action             = string # Allow | Deny
    rule_collections = list(object({
      name                = string
      action              = string # Allow | Deny
      description         = optional(string, "")
      source_ip_addresses = optional(list(string), [])
      destination_fqdns   = optional(list(string), [])
      destination_urls    = optional(list(string), [])
      protocols = list(object({
        protocol_type = string # HTTP | HTTPS
        port          = string
      }))
    }))
  }))
  default = {}
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_application_rule_collection_groups : rcg.priority >= 100 && rcg.priority <= 65000])
    error_message = "Application rule collection group priority must be between 100 and 65000."
  }
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_application_rule_collection_groups : contains(["Allow", "Deny"], rcg.action)])
    error_message = "Application rule collection group action must be 'Allow' or 'Deny'."
  }
}

variable "firewall_policy_nat_rule_collection_groups" {
  description = "NAT rule collection groups for Firewall Policy (DNAT/SNAT)."
  type = map(object({
    name               = string
    policy_key         = string
    resource_group_key = string
    priority           = number
    action             = string # Dnat | Snat
    rule_collections = list(object({
      name                     = string
      action                   = string # Dnat | Snat
      description              = optional(string, "")
      source_ip_addresses      = optional(list(string), [])
      destination_ip_addresses = optional(list(string), [])
      destination_ports        = optional(list(string), [])
      translated_address       = string
      translated_port          = string
      protocols = list(object({
        protocol_type = string # TCP | UDP | Any
        port          = string
      }))
    }))
  }))
  default = {}
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_nat_rule_collection_groups : rcg.priority >= 100 && rcg.priority <= 65000])
    error_message = "NAT rule collection group priority must be between 100 and 65000."
  }
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_nat_rule_collection_groups : contains(["Dnat", "Snat"], rcg.action)])
    error_message = "NAT rule collection group action must be 'Dnat' or 'Snat'."
  }
  validation {
    condition     = alltrue([for key, rcg in var.firewall_policy_nat_rule_collection_groups : alltrue([for rc in rcg.rule_collections : length(trimspace(rc.translated_address)) > 0 && length(trimspace(rc.translated_port)) > 0])])
    error_message = "NAT rule collections must define translated_address and translated_port (no unrestricted DNAT)."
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
