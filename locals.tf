locals {
  name_suffix = "${var.project}-${var.environment}"

  resource_group_name = "rg-${local.name_suffix}"

  common_tags = {
    owner       = var.owner
    project     = var.project
    environment = var.environment
  }
}
