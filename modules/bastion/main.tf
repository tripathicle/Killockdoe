# ============================================================
# AZURE BASTION MODULE — AzureRM 5.16.0
# ============================================================
# Deploys Azure Bastion in Hub AzureBastionSubnet.
# Public IP is consumed from module.public_ip (not created here).
#
# AzureRM 5.x notes:
#   - scale_units: 2-50, Standard/Premium only.
#   - zones: force-new, only in AZ-supported regions.
#   - Basic SKU does not support tunneling/shareable_link/
#     ip_connect/file_copy features.
# ============================================================

resource "azurerm_bastion_host" "this" {
  for_each = var.bastions

  name                = each.value.name
  location            = var.resource_groups[each.value.resource_group_key].location
  resource_group_name = var.resource_groups[each.value.resource_group_key].name

  sku         = each.value.sku
  scale_units = each.value.scale_units

  ip_configuration {
    name                 = "${each.value.name}-ip"
    subnet_id            = var.subnets[each.value.subnet_key].id
    public_ip_address_id = var.public_ips[each.value.public_ip_key].id
  }

  copy_paste_enabled     = each.value.copy_paste_enabled
  file_copy_enabled      = each.value.file_copy_enabled
  ip_connect_enabled     = each.value.ip_connect_enabled
  shareable_link_enabled = each.value.shareable_link_enabled
  tunneling_enabled      = each.value.tunneling_enabled

  tags = var.common_tags

  lifecycle {
    # ---- Subnet name guardrail ----
    precondition {
      condition     = var.subnets[each.value.subnet_key].name == "AzureBastionSubnet"
      error_message = "Azure Bastion must be deployed in a subnet named 'AzureBastionSubnet'."
    }

    # ---- SKU guardrail ----
    precondition {
      condition     = contains(["Standard", "Premium"], each.value.sku)
      error_message = "Bastion sku must be 'Standard' or 'Premium' for production."
    }

    # ---- Scale units guardrail ----
    precondition {
      condition     = each.value.scale_units >= 2 && each.value.scale_units <= 50
      error_message = "scale_units must be between 2 and 50."
    }

    # ---- Zones guardrail ----
    precondition {
      condition = alltrue([
        for z in each.value.zones :
        contains(["1", "2", "3"], z)
      ])
      error_message = "zones must contain only '1', '2', or '3'."
    }

    # ---- Reference integrity ----
    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.subnets), each.value.subnet_key)
      error_message = "subnet_key '${each.value.subnet_key}' does not exist."
    }

    precondition {
      condition     = contains(keys(var.public_ips), each.value.public_ip_key)
      error_message = "public_ip_key '${each.value.public_ip_key}' does not exist."
    }
  }
}