# --- Azure Container Registry ---

resource "azurerm_container_registry" "main" {
  name                = "acr${var.project}${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.common_tags
}

# --- ACR access through managed identities ---

resource "azurerm_role_assignment" "web_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.web.principal_id
}

resource "azurerm_role_assignment" "function_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.function.principal_id
}

# --- Container Apps Environment ---

resource "azurerm_container_app_environment" "main" {
  name                       = "cae-${local.name_suffix}"
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  infrastructure_subnet_id       = azurerm_subnet.container_apps.id
  internal_load_balancer_enabled = false

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }

  tags = local.common_tags
}

# --- Flask Container App ---

resource "azurerm_container_app" "web" {
  name                         = "app-${local.name_suffix}"
  container_app_environment_id = azurerm_container_app_environment.main.id
  resource_group_name          = azurerm_resource_group.main.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }

  registry {
    server   = azurerm_container_registry.main.login_server
    identity = azurerm_user_assigned_identity.web.id
  }

  secret {
    name                = "flask-secret-key"
    identity            = azurerm_user_assigned_identity.web.id
    key_vault_secret_id = "${azurerm_key_vault.main.vault_uri}secrets/flask-secret-key"
  }

  ingress {
    external_enabled           = true
    target_port                = 8000
    transport                  = "auto"
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = 0
    max_replicas = 2

    container {
      name   = "studentbudget-web"
      image  = "${azurerm_container_registry.main.login_server}/${var.web_image_name}:${var.web_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.web.client_id
      }

      env {
        name  = "STORAGE_ACCOUNT_NAME"
        value = azurerm_storage_account.main.name
      }

      env {
        name  = "APPLICATIONINSIGHTS_CONNECTION_STRING"
        value = azurerm_application_insights.main.connection_string
      }

      env {
        name        = "SECRET_KEY"
        secret_name = "flask-secret-key"
      }

      liveness_probe {
        transport = "HTTP"
        port      = 8000
        path      = "/health"
      }

      readiness_probe {
        transport = "HTTP"
        port      = 8000
        path      = "/health"
      }
    }
  }

  tags = local.common_tags

  depends_on = [
    azurerm_role_assignment.web_acr_pull,
    azurerm_role_assignment.web_keyvault_secrets_user,
    azurerm_role_assignment.data
  ]
}

# --- Scheduled report generation job ---

resource "azurerm_container_app_job" "report" {
  name                         = "job-${local.name_suffix}"
  location                     = azurerm_resource_group.main.location
  resource_group_name          = azurerm_resource_group.main.name
  container_app_environment_id = azurerm_container_app_environment.main.id
  workload_profile_name        = "Consumption"

  replica_timeout_in_seconds = 300
  replica_retry_limit        = 1

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.function.id]
  }

  registry {
    server   = azurerm_container_registry.main.login_server
    identity = azurerm_user_assigned_identity.function.id
  }

  schedule_trigger_config {
    cron_expression          = "0 6 1 * *"
    parallelism              = 1
    replica_completion_count = 1
  }

  template {
    container {
      name   = "studentbudget-report"
      image  = "${azurerm_container_registry.main.login_server}/${var.report_image_name}:${var.report_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.function.client_id
      }

      env {
        name  = "STORAGE_ACCOUNT_NAME"
        value = azurerm_storage_account.main.name
      }

      env {
        name  = "REPORTS_CONTAINER"
        value = azurerm_storage_container.reports.name
      }
    }
  }

  tags = local.common_tags

  depends_on = [
    azurerm_role_assignment.function_acr_pull,
    azurerm_role_assignment.data
  ]
}

# --- Existing data access permissions ---

locals {
  data_role_assignments = {
    web_tables = {
      principal_id = azurerm_user_assigned_identity.web.principal_id
      role         = "Storage Table Data Contributor"
    }
    function_tables = {
      principal_id = azurerm_user_assigned_identity.function.principal_id
      role         = "Storage Table Data Reader"
    }
    function_blobs = {
      principal_id = azurerm_user_assigned_identity.function.principal_id
      role         = "Storage Blob Data Contributor"
    }
  }
}

resource "azurerm_role_assignment" "data" {
  for_each = local.data_role_assignments

  scope                = azurerm_storage_account.main.id
  role_definition_name = each.value.role
  principal_id         = each.value.principal_id
}

# --- Legacy Function storage temporarily retained ---

resource "azurerm_storage_account" "function" {
  name                     = "st${var.project}fn${var.environment}"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false

  tags = local.common_tags
}