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
  description = "Grafana service account token with permission to manage dashboards and alerting."
  type        = string
  sensitive   = true
}

variable "grafana_slack_contact_point" {
  description = "Name of an existing Grafana Slack contact point for heartbeat notifications."
  type        = string

  validation {
    condition     = length(trimspace(var.grafana_slack_contact_point)) > 0
    error_message = "The Slack contact point name must not be empty."
  }
}

variable "grafana_default_contact_point" {
  description = "Name of an existing Grafana contact point for other alerts."
  type        = string

  validation {
    condition     = length(trimspace(var.grafana_default_contact_point)) > 0
    error_message = "The default contact point name must not be empty."
  }
}

provider "grafana" {
  url  = var.grafana_url
  auth = var.grafana_auth
}

module "dashboards" {
  source = "./dashboards"
}

module "alerts" {
  source                = "./alerts"
  slack_contact_point   = var.grafana_slack_contact_point
  default_contact_point = var.grafana_default_contact_point
}

moved {
  from = grafana_dashboard.hello_world
  to   = module.dashboards.grafana_dashboard.hello_world
}

output "dashboard_url" {
  description = "URL of the created Grafana dashboard."
  value       = module.dashboards.dashboard_url
}

output "linux_host_dashboard_url" {
  description = "URL of the Linux host resources dashboard."
  value       = module.dashboards.linux_host_dashboard_url
}
