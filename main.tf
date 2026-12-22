terraform {
  required_version = ">= 1.1"

  required_providers {
    grafana = {
      source  = "grafana/grafana"
      version = "~> 3.0"
    }
  }

  backend "azurerm" {
    storage_account_name = "cairadsharedstorage"
    container_name       = "grafana"
    key                  = "grafana/terraform.tfstate"
    use_azuread_auth     = true
    use_oidc             = true
  }
}

variable "grafana_url" {
  description = "Base URL of the Grafana instance."
  type        = string
}

variable "grafana_auth" {
  description = "Grafana service account token with permission to manage dashboards."
  type        = string
  sensitive   = true
}

provider "grafana" {
  url  = var.grafana_url
  auth = var.grafana_auth
}

module "dashboards" {
  source = "./dashboards"
}

module "alerts" {
  source = "./alerts"
}

moved {
  from = grafana_dashboard.hello_world
  to   = module.dashboards.grafana_dashboard.hello_world
}

output "dashboard_url" {
  description = "URL of the created Grafana dashboard."
  value       = module.dashboards.dashboard_url
}
