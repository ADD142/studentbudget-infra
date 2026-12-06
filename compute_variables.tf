variable "web_image_name" {
  description = "Name of the web application image in ACR"
  type        = string
  default     = "studentbudget-web"
}

variable "web_image_tag" {
  description = "Tag of the web application image"
  type        = string
  default     = "monitoring-v2"
}

variable "report_image_name" {
  description = "Name of the report job image in ACR"
  type        = string
  default     = "studentbudget-report"
}

variable "report_image_tag" {
  description = "Tag of the report job image"
  type        = string
  default     = "latest"
}