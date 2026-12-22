terraform {
  required_version = ">= 1.0"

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
    use_cli              = false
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

resource "grafana_dashboard" "hello_world" {
  config_json = jsonencode({
    dashboard = {
      uid           = "hello-world"
      title         = "Hello World"
      schemaVersion = 39
      version       = 0
      panels = [
        {
          id    = 1
          title = "Hello World"
          type  = "text"
          gridPos = {
            h = 8
            w = 12
            x = 0
            y = 0
          }
          options = {
            mode    = "markdown"
            content = "# Hello World"
          }
        }
      ]
    }
    overwrite = true
  })
}

output "dashboard_url" {
  description = "URL of the created Grafana dashboard."
  value       = grafana_dashboard.hello_world.url
}
