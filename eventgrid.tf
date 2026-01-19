# Event Grid configuration to monitor vWAN Hub connections and Spoke VNet changes
# Using Service Bus instead of Storage Queues to avoid key-based authentication policy restrictions
#
# IMPORTANT: Understanding where events fire
# ==========================================
# 
# 1. Hub Virtual Network Connection deletion:
#    - Resource: Microsoft.Network/virtualHubs/hubVirtualNetworkConnections
#    - Location: Lives under the vWAN Hub in the HUB subscription
#    - Event Grid needed: HUB subscription (monitors hub resource group)
#
# 2. Spoke VNet deletion:
#    - Resource: Microsoft.Network/virtualNetworks
#    - Location: Lives in the SPOKE subscription
#    - Event Grid needed: SPOKE subscription (monitors spoke resource group)

#==============================================================================
# HUB SUBSCRIPTION - Event Grid for vWAN Hub Connection monitoring
#==============================================================================

# Service Bus Namespace in Hub subscription for Event Grid events
resource "azurerm_servicebus_namespace" "hub_servicebus" {
  provider            = azurerm.hub
  name                = "sb-${var.prefix}-hub-events"
  location            = azurerm_resource_group.hub_rg.location
  resource_group_name = azurerm_resource_group.hub_rg.name
  sku                 = "Standard"

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Service Bus Queue in Hub subscription to receive hub connection events
resource "azurerm_servicebus_queue" "hub_connection_events" {
  provider     = azurerm.hub
  name         = "${var.prefix}-vwan-events"
  namespace_id = azurerm_servicebus_namespace.hub_servicebus.id

  enable_partitioning = false
  max_size_in_megabytes = 1024
}

# Role assignment: Allow Event Grid to send to Hub Service Bus
# NOTE: Created manually via Azure CLI (SP doesn't have role assignment permissions)
# Principal ID: f2cb72f5-bb1b-432e-95df-22edfabe9b3c
# resource "azurerm_role_assignment" "eventgrid_hub_servicebus_sender" {
#   provider             = azurerm.hub
#   scope                = azurerm_servicebus_namespace.hub_servicebus.id
#   role_definition_name = "Azure Service Bus Data Sender"
#   principal_id         = azurerm_eventgrid_system_topic.hub_rg_topic.identity[0].principal_id
#
#   depends_on = [azurerm_eventgrid_system_topic.hub_rg_topic]
# }

# Event Grid System Topic for Hub Resource Group
resource "azurerm_eventgrid_system_topic" "hub_rg_topic" {
  provider               = azurerm.hub
  name                   = "evgt-${var.prefix}-hub"
  resource_group_name    = azurerm_resource_group.hub_rg.name
  location               = "global"
  source_arm_resource_id = azurerm_resource_group.hub_rg.id
  topic_type             = "Microsoft.Resources.ResourceGroups"

  identity {
    type = "SystemAssigned"
  }

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Event Subscription for Hub - filters for vWAN hub connection events
resource "azurerm_eventgrid_system_topic_event_subscription" "hub_connection_delete" {
  provider            = azurerm.hub
  name                = "sub-${var.prefix}-vwan-events"
  system_topic        = azurerm_eventgrid_system_topic.hub_rg_topic.name
  resource_group_name = azurerm_resource_group.hub_rg.name

  # Use identity-based delivery to Service Bus
  delivery_identity {
    type = "SystemAssigned"
  }

  service_bus_queue_endpoint_id = azurerm_servicebus_queue.hub_connection_events.id

  included_event_types = [
    "Microsoft.Resources.ResourceWriteSuccess",
    "Microsoft.Resources.ResourceDeleteSuccess",
    "Microsoft.Resources.ResourceActionSuccess"
  ]

  advanced_filter {
    string_contains {
      key    = "subject"
      values = ["hubVirtualNetworkConnections", "virtualHubs"]
    }
  }

  retry_policy {
    max_delivery_attempts = 30
    event_time_to_live    = 1440
  }

  depends_on = [
    azurerm_servicebus_queue.hub_connection_events,
    azurerm_eventgrid_system_topic.hub_rg_topic
  ]
}

#==============================================================================
# SPOKE SUBSCRIPTION - Event Grid for Spoke VNet monitoring
#==============================================================================

# Service Bus Namespace in Spoke subscription for Event Grid events
resource "azurerm_servicebus_namespace" "spoke_servicebus" {
  provider            = azurerm.spoke
  name                = "sb-${var.prefix}-spoke-events"
  location            = azurerm_resource_group.spoke_rg.location
  resource_group_name = azurerm_resource_group.spoke_rg.name
  sku                 = "Standard"

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Service Bus Queue in Spoke subscription to receive spoke VNet events
resource "azurerm_servicebus_queue" "spoke_vnet_events" {
  provider     = azurerm.spoke
  name         = "${var.prefix}-spoke-events"
  namespace_id = azurerm_servicebus_namespace.spoke_servicebus.id

  enable_partitioning = false
  max_size_in_megabytes = 1024
}

# Role assignment: Allow Event Grid to send to Spoke Service Bus
# NOTE: Created manually via Azure CLI (SP doesn't have role assignment permissions)
# Principal ID: c749fe55-6aca-40bc-a3d9-1c0c74bd7a0a
# resource "azurerm_role_assignment" "eventgrid_spoke_servicebus_sender" {
#   provider             = azurerm.spoke
#   scope                = azurerm_servicebus_namespace.spoke_servicebus.id
#   role_definition_name = "Azure Service Bus Data Sender"
#   principal_id         = azurerm_eventgrid_system_topic.spoke_rg_topic.identity[0].principal_id
#
#   depends_on = [azurerm_eventgrid_system_topic.spoke_rg_topic]
# }

# Event Grid System Topic for Spoke Resource Group
resource "azurerm_eventgrid_system_topic" "spoke_rg_topic" {
  provider               = azurerm.spoke
  name                   = "evgt-${var.prefix}-spoke"
  resource_group_name    = azurerm_resource_group.spoke_rg.name
  location               = "global"
  source_arm_resource_id = azurerm_resource_group.spoke_rg.id
  topic_type             = "Microsoft.Resources.ResourceGroups"

  identity {
    type = "SystemAssigned"
  }

  tags = {
    environment = "demo"
    prefix      = var.prefix
  }
}

# Event Subscription for Spoke - monitors VNet changes/deletion
resource "azurerm_eventgrid_system_topic_event_subscription" "spoke_vnet_delete" {
  provider            = azurerm.spoke
  name                = "sub-${var.prefix}-spoke-events"
  system_topic        = azurerm_eventgrid_system_topic.spoke_rg_topic.name
  resource_group_name = azurerm_resource_group.spoke_rg.name

  # Use identity-based delivery to Service Bus
  delivery_identity {
    type = "SystemAssigned"
  }

  service_bus_queue_endpoint_id = azurerm_servicebus_queue.spoke_vnet_events.id

  included_event_types = [
    "Microsoft.Resources.ResourceWriteSuccess",
    "Microsoft.Resources.ResourceDeleteSuccess",
    "Microsoft.Resources.ResourceActionSuccess"
  ]

  advanced_filter {
    string_contains {
      key    = "subject"
      values = ["virtualNetworks"]
    }
  }

  retry_policy {
    max_delivery_attempts = 30
    event_time_to_live    = 1440
  }

  depends_on = [
    azurerm_servicebus_queue.spoke_vnet_events,
    azurerm_eventgrid_system_topic.spoke_rg_topic
  ]
}
