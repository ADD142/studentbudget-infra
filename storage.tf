resource "azurerm_storage_account" "main" {
  name                            = "st${replace(local.name_suffix, "-", "")}"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  tags = local.common_tags
}

resource "azurerm_storage_table" "expenses" {
  name                 = "expenses"
  storage_account_name = azurerm_storage_account.main.name
}

resource "azurerm_storage_table" "budgets" {
  name                 = "budgets"
  storage_account_name = azurerm_storage_account.main.name
}

resource "azurerm_storage_container" "reports" {
  name                  = "reports"
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = "private"
}

resource "azurerm_storage_management_policy" "reports" {
  storage_account_id = azurerm_storage_account.main.id

  rule {
    name    = "cleanup-old-reports"
    enabled = true

    filters {
      prefix_match = ["reports/"]
      blob_types   = ["blockBlob"]
    }

    actions {
      base_blob {
        tier_to_cool_after_days_since_modification_greater_than = 30
        delete_after_days_since_modification_greater_than       = 365
      }
    }
  }
}