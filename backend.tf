terraform {
  backend "azurerm" {
    resource_group_name  = "rg-studentbudget-tfstate"
    storage_account_name = "ststudentbudgettfstate"
    container_name       = "tfstate"
    key                  = "terraform.tfstate"
    use_azuread_auth     = true
    use_cli              = true
  }
}
