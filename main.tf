############################################################
# AKS (Azure) - equivalent of your AWS EKS main.tf
#
# AWS                         ->  Azure
# aws_iam_role (cluster)      ->  azurerm_user_assigned_identity + role assignment
# aws_iam_role (node)         ->  kubelet identity (created automatically by AKS)
# data.aws_vpc / subnets      ->  data.azurerm_virtual_network / data.azurerm_subnet
# aws_eks_cluster             ->  azurerm_kubernetes_cluster
# aws_eks_node_group          ->  default_node_pool (inside the cluster resource)
#
# Before running:  az login
############################################################

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

############################################################
# Variables
############################################################

variable "subscription_id" {
  type    = string
  default = "0632d31e-6347-4ce8-a65a-02232b37df35"
}

variable "resource_group_name" {
  type    = string
  default = "newgrp"
}

variable "vnet_name" {
  type    = string
  default = "vnet-centralindia-1"
}

variable "public_subnet_name" {
  type    = string
  default = "snet-centralindia-1"
}

variable "private_subnet_name" {
  type    = string
  default = "private-subnet"
}

variable "cluster_name" {
  type    = string
  default = "my-aks-cluster"
}

variable "kubernetes_version" {
  description = "null = AKS default supported version"
  type        = string
  default     = null
}

variable "private_cluster_enabled" {
  description = "false = API server has a public endpoint (kubectl works from your laptop)"
  type        = bool
  default     = false
}

# ---- Node pool (same sizing idea as your EKS node group: min 1, desired 2, max 3)
variable "node_vm_size" {
  description = "Check quota in Central India first: az vm list-usage -l centralindia -o table"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "node_min_count" {
  type    = number
  default = 1
}

variable "node_desired_count" {
  type    = number
  default = 2
}

variable "node_max_count" {
  type    = number
  default = 3
}

variable "node_os_disk_size_gb" {
  type    = number
  default = 30
}

# ---- Networking
# These ranges must NOT overlap with your VNet address space or any peered network.
variable "service_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "dns_service_ip" {
  description = "Must be inside service_cidr"
  type        = string
  default     = "10.0.0.10"
}

variable "pod_cidr" {
  description = "Used by Azure CNI Overlay (pods do not use your subnet IPs)"
  type        = string
  default     = "192.168.0.0/16"
}

variable "outbound_type" {
  description = "loadBalancer (default, AKS creates egress public IP) or userAssignedNATGateway (if a NAT Gateway is already attached to the private subnet)"
  type        = string
  default     = "loadBalancer"
}

variable "create_network_role_assignment" {
  description = "true needs Owner / User Access Administrator on the subnets. Set false if an admin will assign Network Contributor manually."
  type        = bool
  default     = true
}

variable "tags" {
  type = map(string)
  default = {
    Name = "my-aks-cluster"
  }
}

############################################################
# Existing Azure resources (NOT created, only read)
############################################################

data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

data "azurerm_virtual_network" "vnet" {
  name                = var.vnet_name
  resource_group_name = data.azurerm_resource_group.rg.name
}

data "azurerm_subnet" "public" {
  name                 = var.public_subnet_name
  virtual_network_name = data.azurerm_virtual_network.vnet.name
  resource_group_name  = data.azurerm_resource_group.rg.name
}

data "azurerm_subnet" "private" {
  name                 = var.private_subnet_name
  virtual_network_name = data.azurerm_virtual_network.vnet.name
  resource_group_name  = data.azurerm_resource_group.rg.name
}

############################################################
# Identity + permissions (the "IAM role" part)
############################################################

resource "azurerm_user_assigned_identity" "aks" {
  name                = "${var.cluster_name}-identity"
  location            = data.azurerm_virtual_network.vnet.location
  resource_group_name = data.azurerm_resource_group.rg.name
  tags                = var.tags
}

locals {
  subnet_ids = {
    public  = data.azurerm_subnet.public.id
    private = data.azurerm_subnet.private.id
  }
}

# AKS needs permission to join nodes / load balancers to your existing subnets
resource "azurerm_role_assignment" "aks_network" {
  for_each             = var.create_network_role_assignment ? local.subnet_ids : {}
  scope                = each.value
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
}

# Azure role assignments take a little time to propagate
resource "time_sleep" "wait_for_rbac" {
  depends_on      = [azurerm_role_assignment.aks_network]
  create_duration = "60s"
}

############################################################
# AKS cluster + node pool
############################################################

resource "azurerm_kubernetes_cluster" "aks" {
  name                    = var.cluster_name
  location                = data.azurerm_virtual_network.vnet.location
  resource_group_name     = data.azurerm_resource_group.rg.name
  dns_prefix              = var.cluster_name
  kubernetes_version      = var.kubernetes_version
  sku_tier                = "Free"
  private_cluster_enabled = var.private_cluster_enabled

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }

  # Worker nodes live in the PRIVATE subnet
  default_node_pool {
    name                 = "system"
    vm_size              = var.node_vm_size
    vnet_subnet_id       = data.azurerm_subnet.private.id
    type                 = "VirtualMachineScaleSets"
    auto_scaling_enabled = true
    node_count           = var.node_desired_count
    min_count            = var.node_min_count
    max_count            = var.node_max_count
    os_disk_size_gb      = var.node_os_disk_size_gb
    os_disk_type         = "Managed"

    upgrade_settings {
      max_surge = "10%"
    }

    tags = var.tags
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    load_balancer_sku   = "standard"
    outbound_type       = var.outbound_type
    service_cidr        = var.service_cidr
    dns_service_ip      = var.dns_service_ip
    pod_cidr            = var.pod_cidr
  }

  tags = var.tags

  # autoscaler changes node_count by itself - don't fight it
  lifecycle {
    ignore_changes = [default_node_pool[0].node_count]
  }

  depends_on = [time_sleep.wait_for_rbac]
}

############################################################
# Outputs
############################################################

output "cluster_name" {
  value = azurerm_kubernetes_cluster.aks.name
}

output "node_resource_group" {
  value = azurerm_kubernetes_cluster.aks.node_resource_group
}

output "get_credentials_command" {
  value = "az aks get-credentials --resource-group ${data.azurerm_resource_group.rg.name} --name ${azurerm_kubernetes_cluster.aks.name}"
}

output "kube_config" {
  value     = azurerm_kubernetes_cluster.aks.kube_config_raw
  sensitive = true
}