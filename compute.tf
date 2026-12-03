# -----------------------------------------------------------------------------
# Compute — StudentBudget Cloud
#
# - Azure Container Registry : héberge l'image Docker de l'application Flask.
# - App Service Plan Linux    : partagé par la Web App et la Function App.
# - Web App for Containers    : exécute l'image Flask depuis ACR.
# - Function App (Python)     : génère les rapports CSV mensuels.
#
# Les identités managées (security.tf) servent à tirer l'image depuis ACR
# et à accéder au stockage des données sans secret.
# -----------------------------------------------------------------------------

# --- Azure Container Registry -------------------------------------------------

resource "azurerm_container_registry" "main" {
  # Nom alphanumérique uniquement, unique mondialement : acrstudentbudgetprod
  name                = "acr${var.project}${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"

  # Pas de compte admin : l'authentification passe par Entra ID / identité managée.
  admin_enabled = false

  tags = local.common_tags
}

# La Web App tire l'image avec son identité managée (rôle AcrPull).
resource "azurerm_role_assignment" "web_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.web.principal_id
}

# --- App Service Plan ---------------------------------------------------------

resource "azurerm_service_plan" "main" {
  name                = "asp-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  os_type             = "Linux"
  sku_name            = var.app_service_sku

  tags = local.common_tags
}

# --- Web App (Flask conteneurisé) --------------------------------------------

resource "azurerm_linux_web_app" "web" {
  name                = "app-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  service_plan_id     = azurerm_service_plan.main.id
  https_only          = true

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.web.id]
  }

  site_config {
    always_on           = true
    ftps_state          = "Disabled"
    minimum_tls_version = "1.2"
    http2_enabled       = true

    health_check_path                 = "/health"
    health_check_eviction_time_in_min = 5

    container_registry_use_managed_identity       = true
    container_registry_managed_identity_client_id = azurerm_user_assigned_identity.web.client_id

    application_stack {
      docker_image_name   = "${var.web_image_name}:${var.web_image_tag}"
      docker_registry_url = "https://${azurerm_container_registry.main.login_server}"
    }
  }

  app_settings = {
    WEBSITES_PORT                         = "8000"
    AZURE_CLIENT_ID                       = azurerm_user_assigned_identity.web.client_id
    APPLICATIONINSIGHTS_CONNECTION_STRING = azurerm_application_insights.main.connection_string
    STORAGE_ACCOUNT_NAME                  = var.data_storage_account_name
    # Sans compte de stockage, l'application tourne en mémoire avec des données fictives.
    SEED_DEMO = var.data_storage_account_name == "" ? "1" : "0"
  }

  tags = local.common_tags

  depends_on = [azurerm_role_assignment.web_acr_pull]
}

# --- Function App (rapports CSV) ---------------------------------------------

# Stockage technique requis par le runtime Azure Functions (AzureWebJobsStorage).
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

resource "azurerm_linux_function_app" "report" {
  name                = "func-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  service_plan_id     = azurerm_service_plan.main.id
  https_only          = true

  storage_account_name       = azurerm_storage_account.function.name
  storage_account_access_key = azurerm_storage_account.function.primary_access_key

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.function.id]
  }

  site_config {
    always_on           = true
    ftps_state          = "Disabled"
    minimum_tls_version = "1.2"

    application_insights_connection_string = azurerm_application_insights.main.connection_string

    application_stack {
      python_version = "3.12"
    }
  }

  app_settings = {
    AZURE_CLIENT_ID      = azurerm_user_assigned_identity.function.client_id
    STORAGE_ACCOUNT_NAME = var.data_storage_account_name
    REPORTS_CONTAINER    = "reports"
  }

  tags = local.common_tags
}

# --- Accès aux données (Table + Blob) ----------------------------------------
# Activé dès que le compte de stockage des données (partie Storage) est fourni
# via la variable data_storage_account_name.

data "azurerm_storage_account" "data" {
  count = var.data_storage_account_name == "" ? 0 : 1

  name                = var.data_storage_account_name
  resource_group_name = azurerm_resource_group.main.name
}

locals {
  data_role_assignments = { for key, value in {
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
  } : key => value if var.data_storage_account_name != "" }
}

resource "azurerm_role_assignment" "data" {
  for_each = local.data_role_assignments

  scope                = data.azurerm_storage_account.data[0].id
  role_definition_name = each.value.role
  principal_id         = each.value.principal_id
}

# --- Supervision : journaux de la Web App vers Log Analytics -----------------

resource "azurerm_monitor_diagnostic_setting" "web" {
  name                       = "diag-app-${local.name_suffix}"
  target_resource_id         = azurerm_linux_web_app.web.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "AppServiceHTTPLogs"
  }

  enabled_log {
    category = "AppServiceConsoleLogs"
  }

  enabled_log {
    category = "AppServiceAppLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}
