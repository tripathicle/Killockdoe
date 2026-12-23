# ============================================================
# AZURE FIREWALL MODULE — INPUT VARIABLES
# ============================================================

variable "firewalls" {
  description = "Map of firewall key -> configuration. Keys are logical identifiers (e.g. hub_fw)."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku_name           = optional(string, "AZFW_VNet")
    sku_tier           = optional(string, "Standard")
    firewall_policy_id = optional(string, null)

    private_ip_ranges = optional(list(string), null)
    zones             = optional(list(string), [])

    dns_proxy_enabled = optional(bool, false)
    dns_servers       = optional(list(string), null)
  }))

  validation {
    condition     = length(var.firewalls) > 0
    error_message = "At least one Azure Firewall must be defined."
  }

  validation {
    condition = alltrue([
      for key, fw in var.firewalls :
      length(trimspace(fw.name)) > 0
    ])
    error_message = "Every firewall must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for key, fw in var.firewalls :
      contains(["AZFW_VNet", "AZFW_Hub"], fw.sku_name)
    ])
    error_message = "sku_name must be 'AZFW_VNet' or 'AZFW_Hub'."
  }

  validation {
    condition = alltrue([
      for key, fw in var.firewalls :
      contains(["Standard", "Premium"], fw.sku_tier)
    ])
    error_message = "sku_tier must be 'Standard' or 'Premium'."
  }

  validation {
    condition = alltrue([
      for key, fw in var.firewalls :
      fw.sku_tier != "Premium" ||
      (fw.firewall_policy_id != null && length(trimspace(fw.firewall_policy_id)) > 0)
    ])
    error_message = "Azure Firewall Premium requires a firewall_policy_id."
  }

  validation {
    condition = alltrue([
      for key, fw in var.firewalls :
      alltrue([
        for z in fw.zones :
        contains(["1", "2", "3"], z)
      ])
    ])
    error_message = "zones must contain only '1', '2', or '3'."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key, resource_group_name }. Consumed from module.subnet output."
  type = map(object({
    id                  = string
    name                = string
    address_prefixes    = list(string)
    vnet_key            = string
    resource_group_name = string
  }))
}

variable "public_ips" {
  description = "Map of public IP key -> { id, name, ip_address, fqdn, zones, sku }. Consumed from module.public_ip output."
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