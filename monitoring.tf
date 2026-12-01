resource "azurerm_log_analytics_workspace" "main" {
  name                = "law-${local.name_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  sku               = "PerGB2018"
  retention_in_days = 30
  daily_quota_gb    = 0.1

  tags = local.common_tags
}
resource "azurerm_application_insights" "main" {
  name                = "appi-${local.name_suffix}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  workspace_id     = azurerm_log_analytics_workspace.main.id
  application_type = "web"

  daily_data_cap_in_gb = 0.1

  tags = local.common_tags
}
resource "azurerm_monitor_action_group" "main" {
  name                = "ag-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  short_name          = "StudBudget"

  dynamic "email_receiver" {
    for_each = nonsensitive(var.budget_alert_emails)

    content {
      name                    = "member-${email_receiver.key}"
      email_address           = email_receiver.value
      use_common_alert_schema = true
    }
  }

  tags = local.common_tags
}