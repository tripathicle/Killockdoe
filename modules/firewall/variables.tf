# ============================================================
# FIREWALL VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "firewalls" {
  description = "Azure Firewall configuration (Hub). At least one required."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string # Must be AzureFirewallSubnet
    public_ip_key      = string
    sku_name           = optional(string, "AZFW_VNet")
    sku_tier           = optional(string, "Standard")
    firewall_policy_id = optional(string, null) # Required for Premium tier
  }))
  validation {
    condition     = length(var.firewalls) > 0
    error_message = "At least one Azure Firewall must be defined."
  }
  validation {
    condition     = alltrue([for key, fw in var.firewalls : contains(["AZFW_VNet"], fw.sku_name)])
    error_message = "Azure Firewall sku_name must be 'AZFW_VNet'."
  }
  validation {
    condition     = alltrue([for key, fw in var.firewalls : contains(["Standard", "Premium"], fw.sku_tier)])
    error_message = "Azure Firewall sku_tier must be 'Standard' or 'Premium'."
  }
  validation {
    condition     = alltrue([for key, fw in var.firewalls : fw.sku_tier != "Premium" || length(trimspace(fw.firewall_policy_id)) > 0])
    error_message = "Azure Firewall Premium requires a firewall_policy_id."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "public_ips" {
  description = "Map of public IP key -> { id, ip_address }"
  type = map(object({
    id         = string
    ip_address = string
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
