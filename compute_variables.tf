variable "app_service_sku" {
  description = "SKU of the App Service Plan shared by the Web App and the Function App"
  type        = string
  default     = "B1"
}

variable "web_image_name" {
  description = "Name of the web application image in Azure Container Registry"
  type        = string
  default     = "studentbudget-web"
}

variable "web_image_tag" {
  description = "Tag of the web application image to deploy"
  type        = string
  default     = "latest"
}

variable "data_storage_account_name" {
  description = "Name of the storage account holding application data (Table + Blob). Empty = in-memory demo mode."
  type        = string
  default     = ""
}
