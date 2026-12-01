resource "azurerm_policy_definition" "required_tag" {
  name         = "audit-required-tag-${local.name_suffix}"
  policy_type  = "Custom"
  mode         = "Indexed"
  display_name = "Audit required resource tag"
  description  = "Audit resources missing a required tag."

  metadata = jsonencode({
    category = "Tags"
  })

  parameters = jsonencode({
    tagName = {
      type = "String"
      metadata = {
        displayName = "Tag name"
        description = "Name of the required tag."
      }
    }
  })

  policy_rule = jsonencode({
    if = {
      field  = "[concat('tags[', parameters('tagName'), ']')]"
      exists = "false"
    }
    then = {
      effect = "audit"
    }
  })
}

resource "azurerm_resource_group_policy_assignment" "required_tags" {
  for_each = toset(["owner", "project", "environment"])

  name                 = "audit-tag-${each.key}"
  resource_group_id    = azurerm_resource_group.main.id
  policy_definition_id = azurerm_policy_definition.required_tag.id
  display_name         = "Audit missing ${each.key} tag"

  parameters = jsonencode({
    tagName = {
      value = each.key
    }
  })
}