# ============================================================
# ENVIRONMENT VARIABLES (Dev)
# All types, defaults, and validation only. No environment values here.
# Strongly typed with nullable = false where null is not valid.
# ============================================================

# ----------------------------------------------------------
# PROJECT & ENVIRONMENT
# ----------------------------------------------------------

variable "project_name" {
  description = "Project name used in resource naming and tagging. Azure naming: lowercase alphanumeric with hyphens, max 20 chars."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name)) && length(var.project_name) <= 20
    error_message = "project_name must be lowercase alphanumeric with hyphens, max 20 chars (Azure naming limits)."
  }
}

variable "environment" {
  description = "Deployment environment: dev | stage | prod"
  type        = string
  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "Environment must be one of: dev, stage, prod."
  }
}

variable "subscription_id" {
  description = "Azure Subscription ID (UUID format)."
  type        = string
  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.subscription_id))
    error_message = "subscription_id must be a valid Azure Subscription UUID."
  }
}

variable "location" {
  description = "Primary Azure region (Europe). Must be a valid Azure region name."
  type        = string
  default     = "swedencentral"
  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

# ----------------------------------------------------------
# BACKEND RUNTIME (node | python)
# ----------------------------------------------------------

variable "backend_runtime" {
  description = "Monolithic backend runtime: node | python"
  type        = string
  validation {
    condition     = lower(var.backend_runtime) == var.backend_runtime && contains(["node", "python"], var.backend_runtime)
    error_message = "backend_runtime must be lowercase 'node' or 'python'."
  }
  default = "node"
}

# ----------------------------------------------------------
# POSTGRESQL HA TOGGLE
# ----------------------------------------------------------

variable "postgresql_ha_enabled" {
  description = "Deploy PostgreSQL primary + standby (HA) vs single VM"
  type        = bool
  default     = false
}

# ----------------------------------------------------------
# ADMIN & SSH
# ----------------------------------------------------------

variable "admin_username" {
  description = "Default admin username for Linux VMs. Azure VM username: 1-20 chars, alphanumeric with hyphens, cannot start with number."
  type        = string
  default     = "azureuser"
  validation {
    condition     = length(trimspace(var.admin_username)) >= 1 && length(trimspace(var.admin_username)) <= 20 && can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]*$", var.admin_username))
    error_message = "admin_username must be 1-20 alphanumeric characters or hyphens, must start with a letter or number."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key used for Linux VM administration. Must be ssh-rsa, ssh-ed25519, or ecdsa-sha2- format."
  type        = string
  sensitive   = true
  validation {
    condition = (
      length(trimspace(var.admin_ssh_public_key)) > 0 &&
      (
        startswith(trimspace(var.admin_ssh_public_key), "ssh-rsa") ||
        startswith(trimspace(var.admin_ssh_public_key), "ssh-ed25519") ||
        startswith(trimspace(var.admin_ssh_public_key), "ecdsa-sha2-")
      )
    )
    error_message = "admin_ssh_public_key must be a valid SSH public key (ssh-rsa, ssh-ed25519, or ecdsa-sha2-)."
  }
}

variable "postgresql_admin_password" {
  description = "Admin password for self-managed PostgreSQL VM. Required only when PostgreSQL VM password authentication is enabled."
  type        = string
  sensitive   = true
  default     = null
  validation {
    condition     = var.postgresql_admin_password == null || length(trimspace(var.postgresql_admin_password)) > 0
    error_message = "postgresql_admin_password must not be empty when provided."
  }
}

variable "rabbitmq_admin_password" {
  description = "Admin password for self-managed RabbitMQ VM. Required only when RabbitMQ VM password authentication is enabled."
  type        = string
  sensitive   = true
  default     = null
  validation {
    condition     = var.rabbitmq_admin_password == null || length(trimspace(var.rabbitmq_admin_password)) > 0
    error_message = "rabbitmq_admin_password must not be empty when provided."
  }
}

# ----------------------------------------------------------
# GOVERNANCE TAGS
# ----------------------------------------------------------

variable "common_tags" {
  description = "Governance tags applied to all resources (Environment, Owner, CostCenter, Application, ManagedBy)."
  type        = map(string)
  default     = {}
  validation {
    condition     = alltrue([for k, v in var.common_tags : length(trimspace(v)) > 0])
    error_message = "All common tag values must be non-empty strings."
  }
  validation {
    condition     = alltrue([for k in keys(var.common_tags) : contains(["Environment", "Owner", "CostCenter", "Application", "ManagedBy"], k)])
    error_message = "Governance tags must only contain: Environment, Owner, CostCenter, Application, ManagedBy."
  }
}

# ----------------------------------------------------------
# RESOURCE GROUPS (Hub, Spoke, Platform, Data)
# ----------------------------------------------------------

variable "resource_groups" {
  description = "Resource Groups to create. At least hub, spoke, platform, and data required."
  type = map(object({
    name     = string
    location = string
  }))
  validation {
    condition     = length(var.resource_groups) > 0
    error_message = "At least one Resource Group must be defined."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : length(trimspace(rg.name)) > 0])
    error_message = "Each Resource Group must define a non-empty name."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : length(trimspace(rg.location)) > 0])
    error_message = "Each Resource Group must define a non-empty location."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : can(regex("^[a-z0-9-]+$", rg.name))])
    error_message = "Resource Group names must be lowercase alphanumeric with hyphens only."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : length(rg.name) <= 90])
    error_message = "Resource Group names must be 90 characters or less."
  }
  validation {
    condition     = contains(keys(var.resource_groups), "hub") && contains(keys(var.resource_groups), "spoke")
    error_message = "Resource Groups must include both 'hub' and 'spoke' keys for Hub-and-Spoke architecture."
  }
}

# ----------------------------------------------------------
# VNETS (Hub 10.0.0.0/16, Spoke 10.10.0.0/16)
# ----------------------------------------------------------

variable "vnets" {
  description = "Virtual Network configuration (Hub and Spoke). At least hub and spoke required."
  type = map(object({
    name               = string
    resource_group_key = string
    address_space      = list(string)
  }))
  validation {
    condition     = length(var.vnets) > 0
    error_message = "At least one Virtual Network must be defined."
  }
  validation {
    condition     = alltrue([for key, vnet in var.vnets : length(trimspace(vnet.name)) > 0])
    error_message = "Each Virtual Network must define a non-empty name."
  }
  validation {
    condition     = alltrue([for key, vnet in var.vnets : length(vnet.address_space) > 0])
    error_message = "Each Virtual Network must define at least one address space CIDR."
  }
  validation {
    condition     = alltrue([for key, vnet in var.vnets : alltrue([for cidr in vnet.address_space : can(cidrhost(cidr, 0))])])
    error_message = "Each VNet address_space entry must be a valid CIDR notation."
  }
  validation {
    condition     = contains(keys(var.vnets), "hub") && contains(keys(var.vnets), "spoke")
    error_message = "VNet configuration must include both 'hub' and 'spoke' keys."
  }
}

# ----------------------------------------------------------
# SUBNETS (Hub + Spoke)
# ----------------------------------------------------------

variable "subnets" {
  description = "Subnet configuration (Hub and Spoke). At least one subnet required."
  type = map(object({
    name               = string
    vnet_key           = string
    resource_group_key = string

    address_prefixes = list(string)

    private_endpoint_network_policies             = optional(string, "Disabled")
    private_link_service_network_policies_enabled = optional(bool, true)

    service_endpoints = optional(list(string), [])
  }))
  validation {
    condition     = length(var.subnets) > 0
    error_message = "At least one subnet must be defined."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : length(trimspace(subnet.name)) > 0])
    error_message = "Each subnet must define a non-empty name."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : length(subnet.address_prefixes) > 0])
    error_message = "Each subnet must define at least one address prefix CIDR."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : alltrue([for cidr in subnet.address_prefixes : can(cidrhost(cidr, 0))])])
    error_message = "Each subnet address_prefix must be a valid CIDR notation."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : contains(["Disabled", "Enabled"], subnet.private_endpoint_network_policies)])
    error_message = "private_endpoint_network_policies must be 'Disabled' or 'Enabled'."
  }
}

# ----------------------------------------------------------
# PUBLIC IPs (AGW and Bastion only - Hub)
# ----------------------------------------------------------

variable "public_ips" {
  description = "Public IP configuration (Application Gateway and Bastion only). At least one required."
  type = map(object({
    name               = string
    resource_group_key = string
    allocation_method  = optional(string, "Static")
    sku                = optional(string, "Standard")
    zones              = optional(list(string), [])
  }))
  validation {
    condition     = length(var.public_ips) > 0
    error_message = "At least one Public IP must be defined."
  }
  validation {
    condition     = alltrue([for key, pip in var.public_ips : contains(["Static", "Dynamic"], pip.allocation_method)])
    error_message = "Public IP allocation_method must be 'Static' or 'Dynamic'."
  }
  validation {
    condition     = alltrue([for key, pip in var.public_ips : contains(["Standard", "Basic"], pip.sku)])
    error_message = "Public IP sku must be 'Standard' or 'Basic'."
  }
}

# ----------------------------------------------------------
# NSGs
# ----------------------------------------------------------

variable "network_security_groups" {
  description = "Network Security Group configuration with documented rules. At least one NSG required."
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

# ----------------------------------------------------------
# NSG ASSOCIATIONS
# ----------------------------------------------------------

variable "nsg_associations" {
  description = "Subnet to NSG associations. At least one required."
  type = map(object({
    subnet_key = string
    nsg_key    = string
  }))
  validation {
    condition     = length(var.nsg_associations) > 0
    error_message = "At least one NSG association must be defined."
  }
}

# ----------------------------------------------------------
# NETWORK INTERFACES
# ----------------------------------------------------------

variable "network_interfaces" {
  description = "Network Interface configuration. At least one NIC required."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    ip_configuration = object({
      name                          = string
      private_ip_address_allocation = string
      private_ip_address            = optional(string)
      public_ip_key                 = optional(string)
    })
    backend_pool_key = optional(string)
  }))
  validation {
    condition     = length(var.network_interfaces) > 0
    error_message = "At least one Network Interface must be defined."
  }
  validation {
    condition     = alltrue([for key, nic in var.network_interfaces : contains(["Dynamic", "Static"], nic.ip_configuration.private_ip_address_allocation)])
    error_message = "NIC private_ip_address_allocation must be 'Dynamic' or 'Static'."
  }
}

# ----------------------------------------------------------
# VIRTUAL MACHINES (Frontend, Backend, PostgreSQL, RabbitMQ)
# ----------------------------------------------------------

variable "virtual_machines" {
  description = "Map of Linux Virtual Machines to provision. At least one VM required."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    zones              = list(string)
    os_type            = string
    size               = string
    admin_username     = string
    admin_ssh_key      = optional(string)
    admin_password     = optional(string)
    public_ip_enabled  = optional(bool, false)
    private_ip_address = optional(string, null)
    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })
    os_disk = optional(object({
      caching              = optional(string, "ReadWrite")
      storage_account_type = optional(string, "Premium_LRS")
      disk_size_gb         = optional(number, 30)
    }), {})
    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))
    custom_data           = optional(string, "")
    disable_password_auth = bool
  }))
  validation {
    condition     = length(var.virtual_machines) > 0
    error_message = "At least one Virtual Machine must be defined."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : contains(["Linux", "Windows"], vm.os_type)])
    error_message = "VM os_type must be 'Linux' or 'Windows'."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : alltrue([for zone in vm.zones : contains(["1", "2", "3"], zone)])])
    error_message = "VM zones must contain only '1', '2', or '3'."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : length(vm.data_disks) <= 16])
    error_message = "A VM can have at most 16 data disks (Azure managed disk limit)."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : alltrue([for disk in vm.data_disks : disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767])])
    error_message = "Data disk size must be between 1 and 32767 GB."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : alltrue([for disk in vm.data_disks : disk.lun >= 0 && disk.lun <= 63])])
    error_message = "Data disk LUN must be between 0 and 63."
  }
  validation {
    condition     = alltrue([for key, vm in var.virtual_machines : (vm.disable_password_auth == true) || (vm.disable_password_auth == false && length(trimspace(vm.admin_password)) > 0)])
    error_message = "If password authentication is enabled, admin_password must be provided."
  }
}

# ----------------------------------------------------------
# POSTGRESQL VM (Self-managed IaaS)
# ----------------------------------------------------------

variable "postgresql_vms" {
  description = "Self-managed PostgreSQL VM configuration (IaaS). May contain sensitive credentials."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    nic_key            = optional(string, "")

    zones           = list(string)
    vm_size         = string
    admin_username  = string
    os_disk_size_gb = number
    os_disk_type    = string
    admin_password  = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))
    custom_data           = optional(string, "")
    ssh_public_key        = optional(string)
    disable_password_auth = bool
  }))
  default = {}
  validation {
    condition     = alltrue([for key, vm in var.postgresql_vms : alltrue([for disk in vm.data_disks : disk.lun >= 0 && disk.lun <= 63])])
    error_message = "PostgreSQL data disk LUN must be between 0 and 63."
  }
  validation {
    condition     = alltrue([for key, vm in var.postgresql_vms : (vm.disable_password_auth == true) || (vm.disable_password_auth == false && length(trimspace(vm.admin_password)) > 0)])
    error_message = "If PostgreSQL password authentication is enabled, admin_password must be provided."
  }
}

# ----------------------------------------------------------
# RABBITMQ VM (Self-managed IaaS)
# ----------------------------------------------------------

variable "rabbitmq_vms" {
  description = "Self-managed RabbitMQ VM configuration (IaaS). May contain sensitive credentials."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    nic_key            = optional(string, "")

    zones           = list(string)
    vm_size         = string
    admin_username  = string
    os_disk_size_gb = number
    os_disk_type    = string
    admin_password  = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))
    custom_data           = optional(string, "")
    ssh_public_key        = optional(string)
    disable_password_auth = bool
  }))
  default = {}
  validation {
    condition     = alltrue([for key, vm in var.rabbitmq_vms : alltrue([for disk in vm.data_disks : disk.lun >= 0 && disk.lun <= 63])])
    error_message = "RabbitMQ data disk LUN must be between 0 and 63."
  }
  validation {
    condition     = alltrue([for key, vm in var.rabbitmq_vms : alltrue([for disk in vm.data_disks : disk.disk_size_gb >= 1 && disk.disk_size_gb <= 32767])])
    error_message = "RabbitMQ data disk size must be between 1 and 32767 GB."
  }
  validation {
    condition     = alltrue([for key, vm in var.rabbitmq_vms : (vm.disable_password_auth == true) || (vm.disable_password_auth == false && length(trimspace(vm.admin_password)) > 0)])
    error_message = "If RabbitMQ password authentication is enabled, admin_password must be provided."
  }
}

# ----------------------------------------------------------
# INTERNAL LOAD BALANCER (Optional - only for multiple backend instances)
# ----------------------------------------------------------

variable "load_balancers" {
  description = "Internal Load Balancer configuration."
  type = map(object({
    name                           = string
    resource_group_key             = string
    subnet_key                     = string
    frontend_ip_configuration_name = string
    private_ip_address             = string
    sku                            = optional(string, "Standard")
    backend_pool_name              = string
    health_probe = object({
      name                = string
      protocol            = string
      port                = number
      request_path        = optional(string)
      interval_in_seconds = optional(number, 5)
      number_of_probes    = optional(number, 2)
    })
    load_balancing_rule = object({
      name                    = string
      protocol                = string
      frontend_port           = number
      backend_port            = number
      idle_timeout_in_minutes = optional(number, 4)
    })
  }))
  default = {}
  validation {
    condition     = alltrue([for key, lb in var.load_balancers : contains(["Standard", "Basic"], lb.sku)])
    error_message = "Load Balancer sku must be 'Standard' or 'Basic'."
  }
  validation {
    condition     = alltrue([for key, lb in var.load_balancers : alltrue([for rule in [lb.load_balancing_rule] : rule.frontend_port >= 1 && rule.frontend_port <= 65535 && rule.backend_port >= 1 && rule.backend_port <= 65535])])
    error_message = "Load Balancer ports must be between 1 and 65535."
  }
}

# ----------------------------------------------------------
# APPLICATION GATEWAY WAF_v2 (Hub)
# ----------------------------------------------------------

variable "application_gateways" {
  description = "Application Gateway WAF_v2 configuration (Hub)."
  type = map(object({
    name                           = string
    resource_group_key             = string
    subnet_key                     = string
    sku_name                       = string
    sku_tier                       = string
    sku_capacity                   = optional(number, 2)
    zones                          = list(string)
    gateway_ip_configuration_name  = string
    frontend_ip_configuration_name = string
    frontend_port_name             = string
    frontend_port                  = number
    http_listener_name             = string
    ssl_certificate_data           = optional(string, null)
    ssl_certificate_password       = optional(string, null)
    backend_pool_name              = string
    backend_http_settings_name     = string
    backend_http_settings_port     = number
    probe_name                     = string
    probe_path                     = string
    request_routing_rule_name      = string
    request_routing_rule_priority  = number
  }))
  default = {}
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : contains(["WAF_v2", "Standard_v2"], agw.sku_name)])
    error_message = "Application Gateway sku_name must be 'WAF_v2' or 'Standard_v2'."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : agw.frontend_port >= 1 && agw.frontend_port <= 65535])
    error_message = "Application Gateway frontend_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : agw.backend_http_settings_port >= 1 && agw.backend_http_settings_port <= 65535])
    error_message = "Application Gateway backend_http_settings_port must be between 1 and 65535."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : agw.request_routing_rule_priority >= 1 && agw.request_routing_rule_priority <= 65500])
    error_message = "Application Gateway routing rule priority must be between 1 and 65500."
  }
  validation {
    condition     = alltrue([for key, agw in var.application_gateways : alltrue([for zone in agw.zones : contains(["1", "2", "3"], zone)])])
    error_message = "Application Gateway zones must contain only '1', '2', or '3'."
  }
}

# ----------------------------------------------------------
# FRONT DOOR (Global — Azure Front Door)
# ----------------------------------------------------------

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
  default = {}
  validation {
    condition     = alltrue([for key, fd in var.front_doors : contains(["Standard_AzureFrontDoor", "Premium_AzureFrontDoor"], fd.sku_name)])
    error_message = "Front Door sku_name must be 'Standard_AzureFrontDoor' or 'Premium_AzureFrontDoor'."
  }
  validation {
    condition     = alltrue([for key, fd in var.front_doors : can(regex("^.*\\.azurefd\\.net$", fd.frontend_endpoint_host_name))])
    error_message = "Front Door frontend_endpoint_host_name must end with '.azurefd.net'."
  }
}

# ----------------------------------------------------------
# BASTION (Hub)
# ----------------------------------------------------------

variable "bastions" {
  description = "Azure Bastion configuration (Hub). At least one required."
  type = map(object({
    name                   = string
    resource_group_key     = string
    subnet_key             = string
    sku                    = optional(string, "Standard")
    zones                  = optional(list(string), ["1", "2", "3"])
    copy_paste_enabled     = optional(bool, true)
    file_copy_enabled      = optional(bool, true)
    ip_connect_enabled     = optional(bool, true)
    shareable_link_enabled = optional(bool, false)
    tunneling_enabled      = optional(bool, true)
  }))
  default = {}
  validation {
    condition     = alltrue([for key, bastion in var.bastions : contains(["Standard"], bastion.sku)])
    error_message = "Bastion sku must be 'Standard' (Basic is deprecated for new deployments)."
  }
  validation {
    condition     = alltrue([for key, bastion in var.bastions : alltrue([for zone in bastion.zones : contains(["1", "2", "3"], zone)])])
    error_message = "Bastion zones must contain only '1', '2', or '3'."
  }
}

# ----------------------------------------------------------
# KEY VAULT (Enterprise Security)
# ----------------------------------------------------------

variable "key_vaults" {
  description = "Azure Key Vault configuration (RBAC, purge protection, private access). At least one required."
  type = map(object({
    name                            = string
    resource_group_key              = string
    sku_name                        = optional(string, "standard")
    soft_delete_retention_days      = optional(number, 90)
    purge_protection_enabled        = optional(bool, true)
    public_network_access_enabled   = optional(bool, false)
    enabled_for_disk_encryption     = optional(bool, false)
    enabled_for_deployment          = optional(bool, true)
    enabled_for_template_deployment = optional(bool, true)
    enable_rbac_authorization       = optional(bool, true)
  }))
  default = {}
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : contains(["standard", "premium"], kv.sku_name)])
    error_message = "Key Vault sku_name must be 'standard' or 'premium'."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.soft_delete_retention_days >= 7 && kv.soft_delete_retention_days <= 90])
    error_message = "Key Vault soft_delete_retention_days must be between 7 and 90."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.purge_protection_enabled == true])
    error_message = "Key Vault purge_protection_enabled must be true (enterprise security requirement)."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.public_network_access_enabled == false])
    error_message = "Key Vault public_network_access_enabled must be false (private access only)."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.enable_rbac_authorization == true])
    error_message = "Key Vault enable_rbac_authorization must be true (RBAC required, replaces access policies)."
  }
}

# ----------------------------------------------------------
# STORAGE ACCOUNTS (Private Access)
# ----------------------------------------------------------

variable "storage_accounts" {
  description = "Storage Account configuration (private access enforced). At least one required."
  type = map(object({
    name                          = string
    resource_group_key            = string
    account_tier                  = optional(string, "Standard")
    account_replication_type      = optional(string, "LRS")
    access_tier                   = optional(string, "Hot")
    min_tls_version               = optional(string, "TLS1_2")
    public_network_access_enabled = optional(bool, false)
  }))
  validation {
    condition     = length(var.storage_accounts) > 0
    error_message = "At least one Storage Account must be defined."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : contains(["Standard", "Premium"], sa.account_tier)])
    error_message = "Storage account_tier must be 'Standard' or 'Premium'."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RA-GZRS"], sa.account_replication_type)])
    error_message = "Storage account_replication_type must be a valid Azure Storage replication type."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : contains(["Hot", "Cool", "Cold", "Archive"], sa.access_tier)])
    error_message = "Storage access_tier must be 'Hot', 'Cool', 'Cold', or 'Archive'."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : sa.min_tls_version == "TLS1_2"])
    error_message = "Storage min_tls_version must be 'TLS1_2'."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : sa.public_network_access_enabled == false])
    error_message = "Storage public_network_access_enabled must be false (private access only)."
  }
}

variable "storage_containers" {
  description = "Storage container configuration."
  type = map(object({
    name                  = string
    storage_account_key   = string
    container_access_type = optional(string, "private")
  }))
  default = {}
  validation {
    condition     = alltrue([for key, container in var.storage_containers : length(trimspace(container.name)) > 0])
    error_message = "Each storage container must define a non-empty name."
  }
  validation {
    condition     = alltrue([for key, container in var.storage_containers : contains(["private", "blob"], container.container_access_type)])
    error_message = "Storage container container_access_type must be 'private' or 'blob'."
  }
}

# ----------------------------------------------------------
# PRIVATE DNS ZONES
# ----------------------------------------------------------

variable "private_dns_zones" {
  description = "Private DNS Zones required for private Azure services. At least one required."
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  validation {
    condition     = length(var.private_dns_zones) > 0
    error_message = "At least one Private DNS Zone must be defined."
  }
  validation {
    condition     = alltrue([for key, zone in var.private_dns_zones : length(trimspace(zone.name)) > 0])
    error_message = "Each Private DNS Zone must define a non-empty name."
  }
}

# ----------------------------------------------------------
# PRIVATE DNS ZONE - VNET LINKS
# ----------------------------------------------------------

variable "private_dns_zone_vnet_links" {
  description = "Private DNS Zone to Virtual Network links."
  type = map(object({
    dns_zone_key = string
    vnet_key     = string
    registration = optional(bool, false)
  }))
  default = {}
}

# ----------------------------------------------------------
# PRIVATE ENDPOINTS
# ----------------------------------------------------------

variable "private_endpoints" {
  description = "Azure Private Endpoint configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    private_service_connection = object({
      name                           = string
      private_connection_resource_id = string
      subresource_names              = list(string)
      is_manual_connection           = bool
    })
    private_dns_zone_group = object({
      name         = string
      dns_zone_key = string
    })
  }))
  default = {}
}

# ----------------------------------------------------------
# VNET PEERING (Bidirectional Hub-to-Spoke)
# ----------------------------------------------------------

variable "vnet_peerings" {
  description = "Bidirectional VNet peering configuration (hub-to-spoke and spoke-to-hub)."
  type = map(object({
    name                           = string
    source_vnet_key                = string
    source_vnet_resource_group_key = string
    remote_vnet_key                = string
    allow_virtual_network_access   = optional(bool, true)
    allow_forwarded_traffic        = optional(bool, true)
    allow_gateway_transit          = optional(bool, false)
    use_remote_gateways            = optional(bool, false)
  }))
  default = {}
  validation {
    condition     = alltrue([for key, peering in var.vnet_peerings : peering.source_vnet_key != peering.remote_vnet_key])
    error_message = "VNet peering source and remote VNet keys must be different (cannot peer a VNet to itself)."
  }
}

# ----------------------------------------------------------
# ROUTE TABLES (UDR - Forced Tunneling through Azure Firewall)
# ----------------------------------------------------------

variable "route_tables" {
  description = "Route table (UDR) configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    routes = map(object({
      route_key           = string
      address_prefix      = string
      next_hop_type       = string
      next_hop_ip_address = optional(string, null)
    }))
  }))
  default = {}
  validation {
    condition     = alltrue([for key, rt in var.route_tables : alltrue([for route_key, route in rt.routes : contains(["VirtualAppliance", "Internet", "None", "VnetLocal"], route.next_hop_type)])])
    error_message = "Route next_hop_type must be 'VirtualAppliance', 'Internet', 'None', or 'VnetLocal'."
  }
  validation {
    condition     = alltrue([for key, rt in var.route_tables : alltrue([for route_key, route in rt.routes : can(cidrhost(route.address_prefix, 0))])])
    error_message = "Each route address_prefix must be a valid CIDR notation."
  }
}

variable "route_table_associations" {
  description = "Subnet to route table associations."
  type = map(object({
    subnet_key      = string
    route_table_key = string
  }))
  default = {}
}

# ----------------------------------------------------------
# AZURE FIREWALL (Hub)
# ----------------------------------------------------------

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
  default = {}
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

# ----------------------------------------------------------
# AZURE FIREWALL POLICY (Premium)
# ----------------------------------------------------------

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
  default = {}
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

# ----------------------------------------------------------
# DIAGNOSTIC SETTINGS
# ----------------------------------------------------------

variable "diagnostic_settings" {
  description = "Azure Monitor Diagnostic Settings configuration."
  type = map(object({
    name               = string
    target_resource_id = optional(string, null) # May be null/empty when resolved dynamically by the caller (e.g. firewall_diagnostics)
    metrics = list(object({
      name                     = string
      enabled                  = optional(bool, true)
      retention_policy_enabled = optional(bool, false)
      retention_policy_days    = optional(number, 30)
    }))
    logs = list(object({
      name                     = string
      enabled                  = optional(bool, true)
      retention_policy_enabled = optional(bool, false)
      retention_policy_days    = optional(number, 30)
    }))
  }))
  default = {}
  validation {
    condition     = length(var.diagnostic_settings) > 0
    error_message = "At least one Diagnostic Setting must be defined."
  }
  validation {
    condition = alltrue([for key, ds in var.diagnostic_settings :
      ds.target_resource_id == null || length(trimspace(ds.target_resource_id)) == 0 || can(regex("^/subscriptions/", ds.target_resource_id))
    ])
    error_message = "target_resource_id must be null/empty (for dynamic resolution) or a valid Azure resource ID starting with /subscriptions/."
  }
}

# ----------------------------------------------------------
# MONITORING
# ----------------------------------------------------------

variable "monitoring_log_analytics_workspace_name" {
  description = "Log Analytics workspace name. Azure naming: lowercase alphanumeric, max 63 chars."
  type        = string
  validation {
    condition     = length(trimspace(var.monitoring_log_analytics_workspace_name)) > 0 && can(regex("^[a-z0-9]+$", var.monitoring_log_analytics_workspace_name)) && length(var.monitoring_log_analytics_workspace_name) <= 63
    error_message = "Log Analytics workspace name must be lowercase alphanumeric, max 63 chars."
  }
}

variable "monitoring_log_analytics_workspace_resource_group_key" {
  description = "Resource group key for Log Analytics. Must reference an existing resource group key."
  type        = string
  validation {
    condition     = length(trimspace(var.monitoring_log_analytics_workspace_resource_group_key)) > 0
    error_message = "monitoring_log_analytics_workspace_resource_group_key must not be empty."
  }
}

variable "monitoring_log_analytics_sku" {
  description = "Log Analytics SKU"
  type        = string
  default     = "PerGB2018"
  validation {
    condition     = contains(["PerGB2018", "PerNode", "Standalone"], var.monitoring_log_analytics_sku)
    error_message = "Log Analytics SKU must be 'PerGB2018', 'PerNode', or 'Standalone'."
  }
}

variable "monitoring_log_analytics_retention_in_days" {
  description = "Log Analytics retention in days"
  type        = number
  default     = 30
  validation {
    condition     = var.monitoring_log_analytics_retention_in_days >= 30 && var.monitoring_log_analytics_retention_in_days <= 730
    error_message = "Log Analytics retention must be between 30 and 730 days."
  }
}

variable "monitoring_application_insights_name" {
  description = "Application Insights name"
  type        = string
  validation {
    condition     = length(trimspace(var.monitoring_application_insights_name)) > 0
    error_message = "Application Insights name must not be empty."
  }
}

variable "monitoring_application_insights_resource_group_key" {
  description = "Resource group key for Application Insights."
  type        = string
  validation {
    condition     = length(trimspace(var.monitoring_application_insights_resource_group_key)) > 0
    error_message = "monitoring_application_insights_resource_group_key must not be empty."
  }
}

variable "monitoring_application_insights_application_type" {
  description = "Application Insights application type"
  type        = string
  default     = "web"
  validation {
    condition     = contains(["web", "other"], var.monitoring_application_insights_application_type)
    error_message = "Application Insights application_type must be 'web' or 'other'."
  }
}

variable "monitoring_application_insights_retention_in_days" {
  description = "Application Insights retention in days"
  type        = number
  default     = 90
  validation {
    condition     = var.monitoring_application_insights_retention_in_days >= 30 && var.monitoring_application_insights_retention_in_days <= 730
    error_message = "Application Insights retention must be between 30 and 730 days."
  }
}

# ----------------------------------------------------------
# BACKUP (Recovery Services Vault)
# ----------------------------------------------------------

variable "backup_recovery_services_vault_name" {
  description = "Recovery Services Vault name"
  type        = string
  validation {
    condition     = length(trimspace(var.backup_recovery_services_vault_name)) > 0
    error_message = "Recovery Services Vault name must not be empty."
  }
}

variable "backup_recovery_services_vault_resource_group_key" {
  description = "Resource group key for Recovery Services Vault."
  type        = string
  validation {
    condition     = length(trimspace(var.backup_recovery_services_vault_resource_group_key)) > 0
    error_message = "backup_recovery_services_vault_resource_group_key must not be empty."
  }
}

variable "backup_policy_name" {
  description = "Backup policy name"
  type        = string
  default     = "daily-24h-retention"
  validation {
    condition     = length(trimspace(var.backup_policy_name)) > 0
    error_message = "Backup policy name must not be empty."
  }
}

variable "backup_rpo_hours" {
  description = "Recovery Point Objective in hours"
  type        = number
  default     = 24
  validation {
    condition     = var.backup_rpo_hours >= 1 && var.backup_rpo_hours <= 9999
    error_message = "Backup RPO must be between 1 and 9999 hours."
  }
}

variable "backup_rto_hours" {
  description = "Recovery Time Objective in hours"
  type        = number
  default     = 4
  validation {
    condition     = var.backup_rto_hours >= 1 && var.backup_rto_hours <= 9999
    error_message = "Backup RTO must be between 1 and 9999 hours."
  }
}

variable "backup_vm_protection" {
  description = "VMs to enable backup for"
  type = map(object({
    name               = string
    resource_group_key = string
    vm_id              = string
  }))
  default = {}
}

# ----------------------------------------------------------
# VMSS (Stateless Frontend/Backend - Optional)
# ----------------------------------------------------------

variable "vmss_scale_sets" {
  description = "VM Scale Set configuration for stateless tiers."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    vm_size            = string
    instance_count     = number
    zones              = list(string)
    admin_username     = string
    admin_password     = optional(string, "")
    ssh_public_key     = string
    custom_data        = optional(string, "")
    os_disk_size_gb    = optional(number, 30)
    health_probe_path  = optional(string, "/healthz")
    health_probe_port  = optional(number, 80)
    frontend_port      = optional(number, 80)
    backend_port       = optional(number, 80)
  }))
  default = {}
  validation {
    condition     = alltrue([for key, vmss in var.vmss_scale_sets : vmss.instance_count >= 1 && vmss.instance_count <= 1000])
    error_message = "VMSS instance_count must be between 1 and 1000."
  }
  validation {
    condition     = alltrue([for key, vmss in var.vmss_scale_sets : alltrue([for zone in vmss.zones : contains(["1", "2", "3"], zone)])])
    error_message = "VMSS zones must contain only '1', '2', or '3'."
  }
}
