locals {
  # The names of the secrets to pull from AKV
  akv_secrets_list = ["unifi", "pve"]

  akv = {
    secrets = {
      for key, value in {
        for key, secret in ephemeral.azurerm_key_vault_secret.akv_secrets : key => {
          json = try(jsondecode(secret.value), null)
          yaml = try(yamldecode(secret.value), null)
          csv  = try(csvdecode(secret.value), null)
        }
      } : key =>
        value.json != null ? value.json :
        value.yaml != null ? value.yaml :
        value.csv != null ? value.csv :
        ephemeral.azurerm_key_vault_secret.akv_secrets[key].value
    }
  }
}

data "azurerm_key_vault" "this" {
  name = var.akv_name
  resource_group_name = var.akv_resource_group
}

ephemeral "azurerm_key_vault_secret" "akv_secrets" {
  for_each = toset(local.akv_secrets_list)
  name = each.key
  key_vault_id = data.azurerm_key_vault.this.id
}
