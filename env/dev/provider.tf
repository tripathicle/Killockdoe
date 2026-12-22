terraform {
  required_version = ">= 1.17.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "shubham-tripathi-nextops"
    storage_account_name = "shubhamtripathinextops"
    container_name       = "tfstate"
    key                  = "workload/dev.tfstate"
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }

  subscription_id = "fca0e055-bc04-44df-90cb-46709aecbd70"
}