terraform {
  backend "azurerm" {
    use_cli = true
    use_azuread_auth = true
    container_name = "tfstate"
  }
  required_providers {
    unifi = {
      source  = "filipowm/unifi"
      version = "1.1.0"
    }
    proxmox = {
      source  = "telmate/proxmox"
      version = "3.0.2-rc10"
    }
    talos = {
      source  = "siderolabs/talos"
      version = "0.12.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.16.0"
    }
  }
}

provider "azurerm" {
  use_oidc = true
  features {
    enhanced_validation {
      preflight_enabled = true
    }
  }
}

provider "proxmox" {
  pm_api_url          = local.akv.secrets.pve.url
  pm_tls_insecure     = true
  pm_api_token_id     = local.akv.secrets.pve.token_id
  pm_api_token_secret = local.akv.secrets.pve.token_secret
}

provider "unifi" {
  api_key        = local.akv.secrets.unifi.api_key
  api_url        = local.akv.secrets.unifi.api_url
  allow_insecure = true
}
