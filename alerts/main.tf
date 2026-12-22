terraform {
  required_providers {
    grafana = {
      source = "grafana/grafana"
    }
  }
}

variable "slack_contact_point" {
  type = string
}

variable "default_contact_point" {
  type = string
}

resource "grafana_folder" "heartbeat" {
  title = "Grafana Heartbeat"
}

resource "grafana_data_source" "heartbeat" {
  name = "Grafana Heartbeat TestData"
  type = "testdata"
}

resource "grafana_rule_group" "heartbeat" {
  name             = "Grafana Heartbeat"
  folder_uid       = grafana_folder.heartbeat.uid
  interval_seconds = 60

  rule {
    name           = "Grafana heartbeat"
    condition      = "C"
    for            = "0s"
    no_data_state  = "NoData"
    exec_err_state = "Error"

    labels = {
      heartbeat = "grafana"
    }

    annotations = {
      summary     = "Grafana heartbeat"
      description = "Grafana alerting is running and sending heartbeat notifications."
    }

    data {
      ref_id         = "A"
      datasource_uid = grafana_data_source.heartbeat.uid

      relative_time_range {
        from = 600
        to   = 0
      }

      model = jsonencode({
        refId         = "A"
        scenarioId    = "csv_metric_values"
        stringInput   = "1,1"
        intervalMs    = 1000
        maxDataPoints = 43200
      })
    }

    data {
      ref_id         = "B"
      datasource_uid = "__expr__"

      relative_time_range {
        from = 0
        to   = 0
      }

      model = jsonencode({
        refId      = "B"
        type       = "reduce"
        expression = "A"
        reducer    = "last"
      })
    }

    data {
      ref_id         = "C"
      datasource_uid = "__expr__"

      relative_time_range {
        from = 0
        to   = 0
      }

      model = jsonencode({
        refId      = "C"
        type       = "math"
        expression = "$B > 0"
      })
    }
  }
}

resource "grafana_notification_policy" "alerts" {
  contact_point = var.default_contact_point
  group_by      = ["grafana_folder", "alertname"]

  policy {
    contact_point   = var.slack_contact_point
    group_by        = ["alertname"]
    group_wait      = "10s"
    group_interval  = "5m"
    repeat_interval = "5m"

    matcher {
      label = "heartbeat"
      match = "="
      value = "grafana"
    }
  }
}
