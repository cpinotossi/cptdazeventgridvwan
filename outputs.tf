# Outputs for vWAN Hub with Spoke VNet and Event Grid monitoring

# vWAN Resources
output "vwan_id" {
  description = "The ID of the Virtual WAN"
  value       = azurerm_virtual_wan.vwan.id
}

output "vwan_hub_id" {
  description = "The ID of the Virtual WAN Hub"
  value       = azurerm_virtual_hub.hub.id
}

output "vwan_hub_name" {
  description = "The name of the Virtual WAN Hub"
  value       = azurerm_virtual_hub.hub.name
}

output "spoke_vnet_id" {
  description = "The ID of the Spoke VNet"
  value       = azurerm_virtual_network.spoke_vnet.id
}

output "hub_connection_id" {
  description = "The ID of the Hub Virtual Network Connection"
  value       = azurerm_virtual_hub_connection.spoke_connection.id
}

# Event Grid - Hub Subscription
output "hub_eventgrid_system_topic_id" {
  description = "The ID of the Event Grid System Topic in Hub subscription"
  value       = azurerm_eventgrid_system_topic.hub_rg_topic.id
}

output "hub_servicebus_namespace" {
  description = "The Service Bus namespace in Hub subscription for hub connection events"
  value       = azurerm_servicebus_namespace.hub_servicebus.name
}

output "hub_servicebus_queue" {
  description = "The Service Bus queue in Hub subscription for hub connection events"
  value       = azurerm_servicebus_queue.hub_connection_events.name
}

# Event Grid - Spoke Subscription
output "spoke_eventgrid_system_topic_id" {
  description = "The ID of the Event Grid System Topic in Spoke subscription"
  value       = azurerm_eventgrid_system_topic.spoke_rg_topic.id
}

output "spoke_servicebus_namespace" {
  description = "The Service Bus namespace in Spoke subscription for spoke VNet events"
  value       = azurerm_servicebus_namespace.spoke_servicebus.name
}

output "spoke_servicebus_queue" {
  description = "The Service Bus queue in Spoke subscription for spoke VNet events"
  value       = azurerm_servicebus_queue.spoke_vnet_events.name
}

# Resource Groups
output "hub_resource_group_name" {
  description = "The name of the Hub Resource Group"
  value       = azurerm_resource_group.hub_rg.name
}

output "spoke_resource_group_name" {
  description = "The name of the Spoke Resource Group"
  value       = azurerm_resource_group.spoke_rg.name
}

# Subscription IDs
output "hub_subscription_id" {
  description = "The Subscription ID for the Hub"
  value       = var.hub_subscription_id
}

output "spoke_subscription_id" {
  description = "The Subscription ID for the Spoke"
  value       = var.spoke_subscription_id
}
