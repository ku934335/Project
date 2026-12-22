terraform {
  required_version = ">= 1.3"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }

  # Remote state: the tfstate file is kept in a storage account.
  # This storage account must already exist (you created one in your practice).
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"          # change to your state RG
    storage_account_name = "sttfstatehitech15983"      # change to your state storage account
    container_name       = "tfstate"
    key                  = "project.tfstate"
  }
}

provider "azurerm" {
  features {}
}
