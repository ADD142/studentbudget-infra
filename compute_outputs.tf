output "acr_login_server" {
  description = "Login server of the Azure Container Registry"
  value       = azurerm_container_registry.main.login_server
}

output "acr_name" {
  description = "Name of the Azure Container Registry"
  value       = azurerm_container_registry.main.name
}

output "web_app_name" {
  description = "Name of the Flask Container App"
  value       = azurerm_container_app.web.name
}

output "web_app_url" {
  description = "Public HTTPS URL of StudentBudget"
  value       = "https://${azurerm_container_app.web.ingress[0].fqdn}"
}

output "report_job_name" {
  description = "Name of the scheduled report generation job"
  value       = azurerm_container_app_job.report.name
}

output "container_apps_environment_name" {
  description = "Name of the Container Apps Environment"
  value       = azurerm_container_app_environment.main.name
}