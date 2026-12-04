resource "azurerm_portal_dashboard" "main" {
  name                = "dashboard-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  dashboard_properties = templatefile(
    "${path.module}/dashboard.json.tftpl",
    {
      app_insights_id = azurerm_application_insights.main.id
    }
  )

  tags = local.common_tags
}