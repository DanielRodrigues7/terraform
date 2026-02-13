# Settings Block
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-state-kv"
    storage_account_name = "stateremote"
    container_name       = "terraform"
    key                  = "terraformdanielr2"
    access_key           = "xxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
  }
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}