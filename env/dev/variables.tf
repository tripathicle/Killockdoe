
# ============================================================
# PARENT VARIABLES — dev
# ============================================================

# ----------------------------------------------------------
# PROJECT & ENVIRONMENT
# ----------------------------------------------------------

variable "project_name" {
  description = "Project name used in resource naming and tagging."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name)) && length(var.project_name) <= 20
    error_message = "project_name must be lowercase alphanumeric with hyphens, max 20 chars."
  }
}

variable "environment" {
  description = "Deployment environment: dev | stage | prod."
  type        = string

  validation {
    condition     = contains(["dev", "stage", "prod"], var.environment)
    error_message = "environment must be one of: dev, stage, prod."
  }
}

variable "location" {
  description = "Primary Azure region."
  type        = string
  default     = "swedencentral"

  validation {
    condition     = length(trimspace(var.location)) > 0
    error_message = "location must not be empty."
  }
}

# ----------------------------------------------------------
# GOVERNANCE TAGS
# ----------------------------------------------------------

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for k, v in var.common_tags :
      length(trimspace(v)) > 0
    ])
    error_message = "All common tag values must be non-empty strings."
  }
}

# ----------------------------------------------------------
# RESOURCE GROUPS
# ----------------------------------------------------------

variable "resource_groups" {
  description = "Map of resource group key -> { name, location }."
  type = map(object({
    name     = string
    location = string
  }))

  validation {
    condition     = length(var.resource_groups) > 0
    error_message = "At least one Resource Group must be defined."
  }

  validation {
    condition = alltrue([
      for key, rg in var.resource_groups :
      can(regex("^[a-zA-Z0-9._-]+$", rg.name)) && length(rg.name) <= 90 && !endswith(rg.name, ".")
    ])
    error_message = "Resource Group names must be valid Azure RG names."
  }

  validation {
    condition     = contains(keys(var.resource_groups), "hub") && contains(keys(var.resource_groups), "spoke")
    error_message = "resource_groups must include both 'hub' and 'spoke' keys."
  }
}

variable "prevent_destroy" {
  description = "When true, Terraform refuses to destroy any Resource Group."
  type        = bool
  default     = true
}

# ----------------------------------------------------------
# STORAGE ACCOUNT
# ----------------------------------------------------------

variable "storage_accounts" {
  description = "Map of storage account key -> configuration."
  type = map(object({
    name                      = string
    resource_group_key        = string
    account_tier              = string
    account_replication_type  = string
    access_tier               = string
    min_tls_version           = string
    public_network_access     = string
    account_kind              = optional(string, "StorageV2")
    is_hns_enabled            = optional(bool, false)
    shared_access_key_enabled = optional(bool, true)
  }))

  validation {
    condition     = length(var.storage_accounts) > 0
    error_message = "At least one storage account must be defined."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      can(regex("^[a-z0-9]{3,24}$", sa.name))
    ])
    error_message = "Every storage account name must be 3-24 chars, lowercase alphanumeric only."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      sa.public_network_access == "Disabled"
    ])
    error_message = "public_network_access must be 'Disabled'."
  }
}

variable "storage_containers" {
  description = "Map of container key -> configuration."
  type = map(object({
    name                  = string
    storage_account_key   = string
    container_access_type = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, c in var.storage_containers :
      c.container_access_type == "private"
    ])
    error_message = "container_access_type must be 'private'."
  }
}

# ----------------------------------------------------------
# VNETS & SUBNETS
# ----------------------------------------------------------

variable "vnets" {
  description = "Map of VNet key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    address_space      = list(string)
  }))

  validation {
    condition     = length(var.vnets) > 0
    error_message = "At least one VNet must be defined."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      length(trimspace(vnet.name)) > 0 && length(vnet.name) <= 80
    ])
    error_message = "Every VNet must define a valid name."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      alltrue([for cidr in vnet.address_space : can(cidrhost(cidr, 0))])
    ])
    error_message = "Every VNet address_space entry must be a valid CIDR."
  }

  validation {
    condition     = contains(keys(var.vnets), "hub") && contains(keys(var.vnets), "spoke")
    error_message = "vnets must include both 'hub' and 'spoke' keys."
  }
}

variable "subnets" {
  description = "Map of subnet key -> configuration."
  type = map(object({
    name               = string
    vnet_key           = string
    resource_group_key = string
    address_prefixes   = list(string)

    private_endpoint_network_policies             = optional(string, "Disabled")
    private_link_service_network_policies_enabled = optional(bool, true)
    default_outbound_access_enabled               = optional(bool, true)
    service_endpoints                             = optional(list(string), [])

    delegations = optional(list(object({
      name         = string
      service_name = string
      actions      = list(string)
    })), [])
  }))

  validation {
    condition     = length(var.subnets) > 0
    error_message = "At least one subnet must be defined."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      alltrue([for cidr in subnet.address_prefixes : can(cidrhost(cidr, 0))])
    ])
    error_message = "Every address_prefixes entry must be a valid CIDR."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      contains(
        ["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"],
        subnet.private_endpoint_network_policies
      )
    ])
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled, or RouteTableEnabled."
  }
}

# ----------------------------------------------------------
# PUBLIC IPs
# ----------------------------------------------------------

variable "public_ips" {
  description = "Map of public IP key -> configuration."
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
    ip_tags                 = optional(map(string), null)
  }))

  validation {
    condition     = length(var.public_ips) > 0
    error_message = "At least one Public IP must be defined."
  }

  validation {
    condition = alltrue([
      for key, pip in var.public_ips :
      contains(["Standard", "StandardV2"], pip.sku) && pip.allocation_method == "Static"
    ])
    error_message = "Public IP must be Standard/StandardV2 with Static allocation."
  }
}

# ----------------------------------------------------------
# NSGs & ASSOCIATIONS
# ----------------------------------------------------------

variable "network_security_groups" {
  description = "Map of NSG key -> configuration."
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
}

variable "nsg_associations" {
  description = "Map of association key -> { subnet_key, nsg_key }."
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
# ROUTE TABLES & ASSOCIATIONS
# ----------------------------------------------------------

variable "route_tables" {
  description = "Map of route table key -> configuration."
  type = map(object({
    name                          = string
    resource_group_key            = string
    bgp_route_propagation_enabled = optional(bool, false)
    routes = map(object({
      route_key           = string
      address_prefix      = string
      next_hop_type       = string
      next_hop_ip_address = optional(string, null)
    }))
  }))

  validation {
    condition     = length(var.route_tables) > 0
    error_message = "At least one route table must be defined."
  }
}

variable "route_table_associations" {
  description = "Map of association key -> { subnet_key, route_table_key }."
  type = map(object({
    subnet_key      = string
    route_table_key = string
  }))

  validation {
    condition     = length(var.route_table_associations) > 0
    error_message = "At least one route table association must be defined."
  }
}

# ----------------------------------------------------------
# NETWORK INTERFACES
# ----------------------------------------------------------

variable "network_interfaces" {
  description = "Map of NIC key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    ip_configuration = object({
      name                          = string
      private_ip_address_allocation = string
      private_ip_address            = optional(string, null)
      public_ip_key                 = optional(string, "")
      primary                       = optional(bool, true)
    })
  }))

  validation {
    condition     = length(var.network_interfaces) > 0
    error_message = "At least one Network Interface must be defined."
  }
}

# ----------------------------------------------------------
# VNET PEERING
# ----------------------------------------------------------

variable "vnet_peerings" {
  description = "Map of peering key -> configuration."
  type = map(object({
    name                           = string
    source_vnet_key                = string
    source_vnet_resource_group_key = string
    remote_vnet_key                = string

    allow_virtual_network_access           = optional(bool, true)
    allow_forwarded_traffic                = optional(bool, true)
    allow_gateway_transit                  = optional(bool, false)
    use_remote_gateways                    = optional(bool, false)
    peer_complete_virtual_networks_enabled = optional(bool, true)
    only_ipv6_peering_enabled              = optional(bool, false)
  }))

  validation {
    condition     = length(var.vnet_peerings) > 0
    error_message = "At least one VNet peering must be defined."
  }

  validation {
    condition = alltrue([
      for key, peering in var.vnet_peerings :
      peering.source_vnet_key != peering.remote_vnet_key
    ])
    error_message = "source_vnet_key and remote_vnet_key must be different."
  }
}

# ----------------------------------------------------------
# LINUX VMs
# ----------------------------------------------------------

variable "virtual_machines" {
  description = "Map of Linux VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    zones              = list(string)
    os_type            = string
    size               = string
    admin_username     = string
    admin_ssh_key      = optional(string, null)
    admin_password     = optional(string, null)

    source_image_reference = object({
      publisher = string
      offer     = string
      sku       = string
      version   = string
    })

    os_disk = optional(object({
      caching              = optional(string, "ReadWrite")
      storage_account_type = optional(string, "StandardSSD_LRS")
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
}

# ----------------------------------------------------------
# CREDENTIALS / SSH
# ----------------------------------------------------------

variable "admin_username" {
  description = "Default admin username for Linux VMs."
  type        = string
  default     = "azureuser"

  validation {
    condition     = length(trimspace(var.admin_username)) >= 1 && length(trimspace(var.admin_username)) <= 20 && can(regex("^[a-zA-Z0-9][a-zA-Z0-9-]*$", var.admin_username))
    error_message = "admin_username must be 1-20 alphanumeric characters or hyphens."
  }
}

variable "admin_ssh_public_key" {
  description = "SSH public key for Linux VM administration."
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
    error_message = "admin_ssh_public_key must be a valid SSH public key."
  }
}

variable "postgresql_admin_password" {
  description = "Admin password for self-managed PostgreSQL VM."
  type        = string
  sensitive   = true
  default     = null

  validation {
    condition     = var.postgresql_admin_password == null || length(trimspace(var.postgresql_admin_password)) > 0
    error_message = "postgresql_admin_password must not be empty when provided."
  }
}

variable "rabbitmq_admin_password" {
  description = "Admin password for self-managed RabbitMQ VM."
  type        = string
  sensitive   = true
  default     = null

  validation {
    condition     = var.rabbitmq_admin_password == null || length(trimspace(var.rabbitmq_admin_password)) > 0
    error_message = "rabbitmq_admin_password must not be empty when provided."
  }
}

# ----------------------------------------------------------
# AZURE FIREWALL
# ----------------------------------------------------------

variable "firewalls" {
  description = "Map of firewall key -> configuration."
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

  # NOTE: firewall_policy_id validation is intentionally in
  # modules/firewall/variables.tf (child module) — parent tfvars has
  # firewall_policy_id = null, injected via merge in main.tf.
}

# ----------------------------------------------------------
# AZURE FIREWALL POLICY
# ----------------------------------------------------------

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
}

# ----------------------------------------------------------
# AZURE BASTION
# ----------------------------------------------------------

variable "bastions" {
  description = "Map of Bastion key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku         = optional(string, "Standard")
    scale_units = optional(number, 2)
    zones       = optional(list(string), ["1", "2", "3"])

    copy_paste_enabled     = optional(bool, true)
    file_copy_enabled      = optional(bool, true)
    ip_connect_enabled     = optional(bool, true)
    shareable_link_enabled = optional(bool, false)
    tunneling_enabled      = optional(bool, true)
  }))

  validation {
    condition     = length(var.bastions) > 0
    error_message = "At least one Bastion must be defined."
  }
}

# ----------------------------------------------------------
# APPLICATION GATEWAY (WAF_v2)
# ----------------------------------------------------------

variable "application_gateways" {
  description = "Map of Application Gateway key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku_name     = string
    sku_tier     = string
    min_capacity = optional(number, 2)
    max_capacity = optional(number, 10)
    zones        = list(string)

    gateway_ip_configuration_name  = string
    frontend_ip_configuration_name = string
    frontend_port_name             = string
    frontend_port                  = number
    http_listener_name             = string

    backend_pool_name          = string
    backend_ip_addresses       = list(string)
    backend_http_settings_name = string
    backend_http_settings_port = number
    probe_name                 = string
    probe_path                 = string

    request_routing_rule_name     = string
    request_routing_rule_priority = number

    waf_mode             = optional(string, "Prevention")
    waf_rule_set_version = optional(string, "3.2")
  }))

  validation {
    condition     = length(var.application_gateways) > 0
    error_message = "At least one Application Gateway must be defined."
  }

  validation {
    condition = alltrue([
      for key, agw in var.application_gateways :
      contains(["WAF_v2", "Standard_v2"], agw.sku_name)
    ])
    error_message = "Application Gateway sku_name must be 'WAF_v2' or 'Standard_v2'."
  }

  validation {
    condition = alltrue([
      for key, agw in var.application_gateways :
      contains(["Detection", "Prevention"], agw.waf_mode)
    ])
    error_message = "waf_mode must be 'Detection' or 'Prevention'."
  }
}

# ----------------------------------------------------------
# KEY VAULT
# ----------------------------------------------------------

variable "key_vaults" {
  description = "Map of Key Vault key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string

    sku_name = optional(string, "standard")

    soft_delete_retention_days    = optional(number, 90)
    purge_protection_enabled      = optional(bool, true)
    public_network_access_enabled = optional(bool, false)

    enabled_for_disk_encryption     = optional(bool, false)
    enabled_for_deployment          = optional(bool, true)
    enabled_for_template_deployment = optional(bool, true)

    rbac_authorization_enabled = optional(bool, true)
  }))

  validation {
    condition     = length(var.key_vaults) > 0
    error_message = "At least one Key Vault must be defined."
  }
}

# ----------------------------------------------------------
# PRIVATE ENDPOINTS & PRIVATE DNS
# ----------------------------------------------------------

variable "private_endpoints" {
  description = "Map of Private Endpoint key -> configuration."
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

variable "private_dns_zones" {
  description = "Map of Private DNS Zone key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
  }))

  validation {
    condition     = length(var.private_dns_zones) > 0
    error_message = "At least one Private DNS Zone must be defined."
  }
}

variable "private_dns_zone_vnet_links" {
  description = "Map of Private DNS Zone VNet Link key -> configuration."
  type = map(object({
    dns_zone_key = string
    vnet_key     = string
    registration = optional(bool, false)
  }))
  default = {}
}

# ----------------------------------------------------------
# DIAGNOSTIC SETTINGS
# ----------------------------------------------------------

variable "diagnostic_settings" {
  description = "Map of Diagnostic Setting key -> configuration."
  type = map(object({
    name                           = string
    target_resource_id             = optional(string, null)
    log_analytics_destination_type = optional(string, "Dedicated")

    metrics = list(object({
      category = string
    }))

    logs = list(object({
      category       = optional(string, null)
      category_group = optional(string, null)
    }))
  }))
  default = {}

  validation {
    condition     = length(var.diagnostic_settings) > 0
    error_message = "At least one Diagnostic Setting must be defined."
  }

  validation {
    condition = alltrue([
      for key, ds in var.diagnostic_settings :
      contains(["Dedicated", "AzureDiagnostics"], ds.log_analytics_destination_type)
    ])
    error_message = "log_analytics_destination_type must be 'Dedicated' or 'AzureDiagnostics'."
  }

  validation {
    condition = alltrue([
      for key, ds in var.diagnostic_settings :
      alltrue([
        for log in ds.logs :
        try(log.category, null) != null || try(log.category_group, null) != null
      ])
    ])
    error_message = "Each log entry must define either category or category_group."
  }
}

# ----------------------------------------------------------
# MONITORING
# ----------------------------------------------------------

variable "monitoring_log_analytics_workspace_name" {
  type = string
}

variable "monitoring_log_analytics_workspace_resource_group_key" {
  type = string
}

variable "monitoring_log_analytics_sku" {
  type    = string
  default = "PerGB2018"
}

variable "monitoring_log_analytics_retention_in_days" {
  type    = number
  default = 30
}

variable "monitoring_application_insights_name" {
  type = string
}

variable "monitoring_application_insights_resource_group_key" {
  type = string
}

variable "monitoring_application_insights_application_type" {
  type    = string
  default = "web"
}

variable "monitoring_application_insights_retention_in_days" {
  type    = number
  default = 90
}

# ----------------------------------------------------------
# BACKUP
# ----------------------------------------------------------

variable "backup_recovery_services_vault_name" {
  type = string
}

variable "backup_recovery_services_vault_resource_group_key" {
  type = string
}

variable "backup_policy_name" {
  type    = string
  default = "daily-24h-retention"
}

variable "backup_policy_type" {
  type    = string
  default = "V1"
}

variable "backup_timezone" {
  type    = string
  default = "Central European Standard Time"
}

variable "backup_frequency" {
  type    = string
  default = "Daily"
}

variable "backup_time" {
  type    = string
  default = "01:00"
}

variable "backup_weekdays" {
  type    = list(string)
  default = ["Sunday"]
}

variable "backup_week_of_month" {
  type    = string
  default = "First"
}

variable "backup_month" {
  type    = string
  default = "January"
}

variable "backup_retention_daily_count" {
  type    = number
  default = 30
}

variable "backup_retention_weekly_count" {
  type    = number
  default = 4
}

variable "backup_retention_monthly_count" {
  type    = number
  default = 0
}

variable "backup_retention_yearly_count" {
  type    = number
  default = 0
}

variable "vm_backup_protection" {
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  default = {}
}

# ----------------------------------------------------------
# POSTGRESQL VM
# ----------------------------------------------------------

variable "postgresql_vms" {
  description = "Map of PostgreSQL VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    vm_size            = string
    admin_username     = string
    os_disk_size_gb    = number
    os_disk_type       = string
    admin_password     = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    ssh_public_key        = optional(string, null)
    disable_password_auth = bool
  }))
  default = {}
}

# ----------------------------------------------------------
# RABBITMQ VM
# ----------------------------------------------------------

variable "rabbitmq_vms" {
  description = "Map of RabbitMQ VM key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    nic_key            = string
    vm_size            = string
    admin_username     = string
    os_disk_size_gb    = number
    os_disk_type       = string
    admin_password     = optional(string, null)

    data_disks = list(object({
      name          = string
      disk_size_gb  = number
      lun           = number
      caching       = string
      create_option = string
    }))

    custom_data           = optional(string, "")
    ssh_public_key        = optional(string, null)
    disable_password_auth = bool
  }))
  default = {}
}

# ----------------------------------------------------------
# FRONT DOOR
# ----------------------------------------------------------

variable "front_doors" {
  description = "Map of Front Door key -> configuration."
  type = map(object({
    name                   = string
    resource_group_key     = string
    sku_name               = optional(string, "Standard_AzureFrontDoor")
    frontend_endpoint_name = string

    origin_host_name         = string
    origin_host_header       = optional(string, null)
    origin_http_port         = optional(number, 80)
    origin_https_port        = optional(number, 443)
    origin_certificate_check = optional(bool, false)

    origin_health_probe_protocol = optional(string, "Http")
    origin_health_probe_interval = optional(number, 30)
    origin_health_probe_path     = optional(string, "/healthz")

    supported_protocols    = optional(list(string), ["Http", "Https"])
    forwarding_protocol    = optional(string, "HttpsOnly")
    https_redirect_enabled = optional(bool, true)
  }))
  default = {}
}

# ----------------------------------------------------------
# LOAD BALANCER
# ----------------------------------------------------------

variable "load_balancers" {
  description = "Map of Load Balancer key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    frontend_ip_configuration_name = string
    private_ip_address             = optional(string, null)
    zones                          = optional(list(string), [])

    sku = optional(string, "Standard")

    backend_pool_name = string

    health_probe = object({
      name                = string
      protocol            = string
      port                = number
      request_path        = optional(string, null)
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
}



