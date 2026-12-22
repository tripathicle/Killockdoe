# ============================================================
# FRONT DOOR VARIABLES
# ============================================================

variable "front_doors" {
  description = "Azure Front Door configuration."
  type = map(object({
    name                        = string
    resource_group_key          = string
    sku_name                    = optional(string, "Standard_AzureFrontDoor")
    sku_tier                    = optional(string, "Standard")
    frontend_endpoint_name      = string
    frontend_endpoint_host_name = string
    key_vault_certificate_id    = optional(string, null)
  }))
  validation {
    condition     = length(var.front_doors) > 0
    error_message = "At least one Front Door must be defined."
  }
  validation {
    condition     = alltrue([for key, fd in var.front_doors : contains(["Standard_AzureFrontDoor", "Premium_AzureFrontDoor"], fd.sku_name)])
    error_message = "Front Door sku_name must be 'Standard_AzureFrontDoor' or 'Premium_AzureFrontDoor'."
  }
  validation {
    condition     = alltrue([for key, fd in var.front_doors : can(regex("^.*\\.azurefd\\.net$", fd.frontend_endpoint_host_name))])
    error_message = "Front Door frontend_endpoint_host_name must end with '.azurefd.net'."
  }
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }"
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "tags" {
  description = "Common tags applied to all resources."
  type        = map(string)
  default     = {}
}
