variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "project" {
  description = "Project name"
  type        = string
  default     = "studentbudget"
}

variable "location" {
  description = "Azure deployment region"
  type        = string
  default     = "francecentral"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "prod"
}

variable "owner" {
  description = "Project owner"
  type        = string
  default     = "studentbudget-team"
}
