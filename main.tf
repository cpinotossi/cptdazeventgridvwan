# Main Terraform configuration for vWAN Hub with Spoke VNet connection and Event Grid monitoring

terraform {
  required_version = ">= 1.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

# Provider for Hub Subscription (vWAN)
provider "azurerm" {
  alias           = "hub"
  subscription_id = var.hub_subscription_id
  client_id       = var.client_id
  client_secret   = var.client_secret
  tenant_id       = var.tenant_id
  features {}
}

# Provider for Spoke Subscription (VNet)
provider "azurerm" {
  alias           = "spoke"
  subscription_id = var.spoke_subscription_id
  client_id       = var.client_id
  client_secret   = var.client_secret
  tenant_id       = var.tenant_id
  features {}
}

# Resource Group for vWAN Hub
resource "azurerm_resource_group" "hub_rg" {
  provider = azurerm.hub
  name     = "rg-${var.prefix}-vwan-hub"
  location = var.location

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Resource Group for Spoke VNet
resource "azurerm_resource_group" "spoke_rg" {
  provider = azurerm.spoke
  name     = "rg-${var.prefix}-spoke"
  location = var.location

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Virtual WAN
resource "azurerm_virtual_wan" "vwan" {
  provider            = azurerm.hub
  name                = "vwan-${var.prefix}"
  resource_group_name = azurerm_resource_group.hub_rg.name
  location            = azurerm_resource_group.hub_rg.location

  disable_vpn_encryption         = false
  allow_branch_to_branch_traffic = true
  type                           = "Standard"

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Virtual WAN Hub
resource "azurerm_virtual_hub" "hub" {
  provider            = azurerm.hub
  name                = "vhub-${var.prefix}-${var.location}"
  resource_group_name = azurerm_resource_group.hub_rg.name
  location            = azurerm_resource_group.hub_rg.location
  virtual_wan_id      = azurerm_virtual_wan.vwan.id
  address_prefix      = "10.0.0.0/23"

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Spoke VNet in different subscription
resource "azurerm_virtual_network" "spoke_vnet" {
  provider            = azurerm.spoke
  name                = "vnet-${var.prefix}-spoke"
  address_space       = ["10.1.0.0/16"]
  location            = azurerm_resource_group.spoke_rg.location
  resource_group_name = azurerm_resource_group.spoke_rg.name

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Subnet in Spoke VNet
resource "azurerm_subnet" "spoke_subnet" {
  provider             = azurerm.spoke
  name                 = "snet-${var.prefix}-default"
  resource_group_name  = azurerm_resource_group.spoke_rg.name
  virtual_network_name = azurerm_virtual_network.spoke_vnet.name
  address_prefixes     = ["10.1.0.0/24"]
}

# Hub Virtual Network Connection (connects spoke VNet to vWAN Hub)
# NOTE: This resource lives in the HUB subscription, under the virtual hub
resource "azurerm_virtual_hub_connection" "spoke_connection" {
  provider                  = azurerm.hub
  name                      = "conn-${var.prefix}-spoke"
  virtual_hub_id            = azurerm_virtual_hub.hub.id
  remote_virtual_network_id = azurerm_virtual_network.spoke_vnet.id
  internet_security_enabled = false
}
