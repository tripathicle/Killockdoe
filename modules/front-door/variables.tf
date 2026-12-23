# ============================================================
# FRONT DOOR MODULE — INPUT VARIABLES
# ============================================================

variable "front_doors" {
  description = "Map of Front Door key -> configuration."
  type = map(object({
    name                   = string
    resource_group_key     = string
    sku_name               = optional(string, "Standard_AzureFrontDoor")
    frontend_endpoint_name = string

    # --- Origin (real backend) ---
    origin_host_name         = string
    origin_host_header       = optional(string, null)
    origin_http_port         = optional(number, 80)
    origin_https_port        = optional(number, 443)
    origin_certificate_check = optional(bool, false)

    # --- Health probe ---
    origin_health_probe_protocol = optional(string, "Http")
    origin_health_probe_interval = optional(number, 30)
    origin_health_probe_path     = optional(string, "/healthz")

    # --- Route ---
    supported_protocols    = optional(list(string), ["Http", "Https"])
    forwarding_protocol    = optional(string, "HttpsOnly")
    https_redirect_enabled = optional(bool, true)
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, fd in var.front_doors :
      contains(["Standard_AzureFrontDoor", "Premium_AzureFrontDoor"], fd.sku_name)
    ])
    error_message = "sku_name must be 'Standard_AzureFrontDoor' or 'Premium_AzureFrontDoor'."
  }

  validation {
    condition = alltrue([
      for key, fd in var.front_doors :
      can(regex("^[a-z0-9][a-z0-9-]{1,60}[a-z0-9]$", fd.frontend_endpoint_name))
    ])
    error_message = "frontend_endpoint_name must be lowercase alphanumeric/hyphen, 3-62 chars."
  }

  validation {
    condition = alltrue([
      for key, fd in var.front_doors :
      contains([30, 255], fd.origin_health_probe_interval)
    ])
    error_message = "origin_health_probe_interval must be 30 or 255 (Azure Front Door limit)."
  }

  validation {
    condition = alltrue([
      for key, fd in var.front_doors :
      contains(["Http", "Https"], fd.origin_health_probe_protocol)
    ])
    error_message = "origin_health_probe_protocol must be 'Http' or 'Https'."
  }

  validation {
    condition = alltrue([
      for key, fd in var.front_doors :
      contains(["HttpOnly", "HttpsOnly", "MatchRequest"], fd.forwarding_protocol)
    ])
    error_message = "forwarding_protocol must be 'HttpOnly', 'HttpsOnly', or 'MatchRequest'."
  }

  validation {
    condition = alltrue([
      for key, fd in var.front_doors :
      length(fd.supported_protocols) > 0 &&
      alltrue([for p in fd.supported_protocols : contains(["Http", "Https"], p)])
    ])
    error_message = "supported_protocols must be non-empty subset of [\"Http\", \"Https\"]."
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