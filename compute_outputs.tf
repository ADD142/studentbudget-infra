output "acr_login_server" {
  description = "Login server of the Azure Container Registry"
  value       = azurerm_container_registry.main.login_server
}

output "acr_name" {
  description = "Name of the Azure Container Registry"
  value       = azurerm_container_registry.main.name
}

output "web_app_name" {
  description = "Name of the Flask Web App"
  value       = azurerm_linux_web_app.web.name
}

output "web_app_url" {
  description = "Public URL of the Flask Web App"
  value       = "https://${azurerm_linux_web_app.web.default_hostname}"
}

output "function_app_name" {
  description = "Name of the report Function App"
  value       = azurerm_linux_function_app.report.name
}
