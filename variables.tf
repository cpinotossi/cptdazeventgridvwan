# Variables for vWAN Hub with Spoke VNet and Event Grid monitoring

# Resource Prefix - used for all resources
variable "prefix" {
  description = "Prefix to use for all resource names"
  type        = string
  default     = "cptd"
}

# Service Principal credentials
variable "client_id" {
  description = "The Client ID (Application ID) of the Service Principal"
  type        = string
  sensitive   = true
}

variable "client_secret" {
  description = "The Client Secret of the Service Principal"
  type        = string
  sensitive   = true
}

variable "tenant_id" {
  description = "The Tenant ID of the Azure AD"
  type        = string
}

# Subscription IDs
variable "hub_subscription_id" {
  description = "The Subscription ID for the vWAN Hub"
  type        = string
}

variable "spoke_subscription_id" {
  description = "The Subscription ID for the Spoke VNet"
  type        = string
}

# Location
variable "location" {
  description = "Azure region for all resources"
  type        = string
  default     = "westeurope"
}
