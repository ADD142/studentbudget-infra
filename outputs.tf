output "resource_group_name" {
  description = "Name of the project resource group"
  value       = azurerm_resource_group.main.name
}

output "resource_group_id" {
  description = "ID of the project resource group"
  value       = azurerm_resource_group.main.id
}

output "location" {
  description = "Azure deployment region"
  value       = azurerm_resource_group.main.location
}

output "storage_account_name" {
  description = "Name of the storage account (Tables and Blob)"
  value       = azurerm_storage_account.main.name
}

output "storage_account_id" {
  description = "ID of the storage account"
  value       = azurerm_storage_account.main.id
}

output "vnet_name" {
  description = "Name of the virtual network"
  value       = azurerm_virtual_network.main.name
}

output "app_subnet_id" {
  description = "ID of the application subnet"
  value       = azurerm_subnet.app.id
}

output "functions_subnet_id" {
  description = "ID of the Functions subnet"
  value       = azurerm_subnet.functions.id
}

output "container_apps_subnet_id" {
  description = "ID of the Container Apps subnet"
  value       = azurerm_subnet.container_apps.id
}