# Alert 1: HTTP 5xx errors
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "http_errors" {
  name                = "alert-http-errors-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  description          = "More than 5 HTTP 5xx errors in 5 minutes"
  severity             = 1
  enabled              = true
  evaluation_frequency = "PT5M"
  window_duration      = "PT5M"

  scopes = [azurerm_log_analytics_workspace.main.id]

  criteria {
    query = <<-QUERY
      AppRequests
      | where toint(ResultCode) between (500 .. 599)
    QUERY

    time_aggregation_method = "Count"
    operator                = "GreaterThan"
    threshold               = 5

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.main.id]
  }

  tags = local.common_tags
}

# Alert 2: High response time
resource "azurerm_monitor_metric_alert" "response_time" {
  name                = "alert-response-time-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.main.name

  description = "Average response time exceeds 2 seconds"
  severity    = 2
  enabled     = true

  scopes      = [azurerm_application_insights.main.id]
  frequency   = "PT5M"
  window_size = "PT5M"

  criteria {
    metric_namespace = "Microsoft.Insights/components"
    metric_name      = "requests/duration"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 2000
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }

  tags = local.common_tags
}