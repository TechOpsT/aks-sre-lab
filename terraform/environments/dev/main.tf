terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
  subscription_id = var.subscription_id
}

module "monitoring" {
  source = "../../modules/monitoring"

  workspace_name = "${var.cluster_name}-logs"
  location       = var.location
  resource_group = var.resource_group
}

module "aks" {
  source = "../../modules/aks"

  resource_group             = var.resource_group
  location                   = var.location
  cluster_name               = var.cluster_name
  node_count                 = var.node_count
  vm_size                    = var.vm_size
  log_analytics_workspace_id = module.monitoring.workspace_id
}