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
