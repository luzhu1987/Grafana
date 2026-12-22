terraform {
  required_providers {
    grafana = {
      source = "grafana/grafana"
    }
  }
}

resource "grafana_dashboard" "hello_world" {
  config_json = jsonencode({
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
  })
}

output "dashboard_url" {
  value = grafana_dashboard.hello_world.url
}
