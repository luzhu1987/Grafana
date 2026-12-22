locals {
  prometheus_datasource = {
    type = "prometheus"
    uid  = "$prometheus"
  }

  linux_host_panels = [
    {
      title       = "CPU utilization"
      description = "Percentage of CPU time not spent idle, averaged across all CPUs."
      unit        = "percent"
      targets = [
        {
          refId        = "A"
          legendFormat = "CPU"
          expr         = "100 * (1 - avg(rate(node_cpu_seconds_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\",mode=\"idle\"}[$__rate_interval])))"
        }
      ]
    },
    {
      title       = "Memory utilization"
      description = "Percentage of memory unavailable for new applications, using MemAvailable."
      unit        = "percent"
      targets = [
        {
          refId        = "A"
          legendFormat = "Memory"
          expr         = "100 * (1 - node_memory_MemAvailable_bytes{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"} / node_memory_MemTotal_bytes{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"})"
        }
      ]
    },
    {
      title       = "Disk throughput"
      description = "Bytes read and written per second for each reported block device."
      unit        = "Bps"
      targets = [
        {
          refId        = "A"
          legendFormat = "{{device}} read"
          expr         = "rate(node_disk_read_bytes_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval])"
        },
        {
          refId        = "B"
          legendFormat = "{{device}} write"
          expr         = "rate(node_disk_written_bytes_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval])"
        }
      ]
    },
    {
      title       = "Disk IOPS"
      description = "Read and write operations per second for each reported block device."
      unit        = "iops"
      targets = [
        {
          refId        = "A"
          legendFormat = "{{device}} read"
          expr         = "rate(node_disk_reads_completed_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval])"
        },
        {
          refId        = "B"
          legendFormat = "{{device}} write"
          expr         = "rate(node_disk_writes_completed_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval])"
        }
      ]
    },
    {
      title       = "Network throughput"
      description = "Receive and transmit rates per interface, in bits per second."
      unit        = "bps"
      targets = [
        {
          refId        = "A"
          legendFormat = "{{device}} receive"
          expr         = "8 * rate(node_network_receive_bytes_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval])"
        },
        {
          refId        = "B"
          legendFormat = "{{device}} transmit"
          expr         = "8 * rate(node_network_transmit_bytes_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval])"
        }
      ]
    },
    {
      title       = "Network bandwidth utilization"
      description = "Receive and transmit rates separately as percentages of the reported interface speed. Interfaces without a positive speed have no data."
      unit        = "percent"
      targets = [
        {
          refId        = "A"
          legendFormat = "{{device}} receive"
          expr         = "100 * rate(node_network_receive_bytes_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval]) / on(job, instance, device) (node_network_speed_bytes{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"} > 0)"
        },
        {
          refId        = "B"
          legendFormat = "{{device}} transmit"
          expr         = "100 * rate(node_network_transmit_bytes_total{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"}[$__rate_interval]) / on(job, instance, device) (node_network_speed_bytes{job=~\"$${job:regex}\",instance=~\"$${instance:regex}\"} > 0)"
        }
      ]
    }
  ]
}

resource "grafana_dashboard" "linux_host" {
  config_json = jsonencode({
    uid           = "linux-host-resources"
    title         = "Linux Host Resources"
    description   = "CPU, memory, disk I/O, and network metrics from node_exporter."
    schemaVersion = 39
    version       = 0
    refresh       = "1m"
    time = {
      from = "now-6h"
      to   = "now"
    }
    templating = {
      list = [
        {
          name    = "prometheus"
          label   = "Prometheus"
          type    = "datasource"
          query   = "prometheus"
          refresh = 1
        },
        {
          name       = "job"
          label      = "Job"
          type       = "query"
          datasource = local.prometheus_datasource
          query      = "label_values(node_uname_info, job)"
          refresh    = 1
          sort       = 1
        },
        {
          name       = "instance"
          label      = "Host"
          type       = "query"
          datasource = local.prometheus_datasource
          query      = "label_values(node_uname_info{job=~\"$${job:regex}\"}, instance)"
          refresh    = 1
          sort       = 1
        }
      ]
    }
    panels = [
      for index, panel in local.linux_host_panels : {
        id          = index + 1
        title       = panel.title
        description = panel.description
        type        = "timeseries"
        datasource  = local.prometheus_datasource
        gridPos = {
          h = 8
          w = 12
          x = (index % 2) * 12
          y = floor(index / 2) * 8
        }
        fieldConfig = {
          defaults = {
            unit = panel.unit
            min  = 0
          }
          overrides = []
        }
        targets = [
          for target in panel.targets : merge(target, {
            datasource = local.prometheus_datasource
            range      = true
          })
        ]
      }
    ]
  })
}

output "linux_host_dashboard_url" {
  value = grafana_dashboard.linux_host.url
}
