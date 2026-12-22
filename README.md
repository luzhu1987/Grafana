# Hello World Grafana Dashboard

This Terraform configuration creates a Grafana dashboard with one Markdown panel
that displays **Hello World**. It manages the dashboard only; it does not create
a Grafana instance.

## Requirements

- Terraform 1.0 or later
- A reachable Grafana instance
- A Grafana service account token with permission to create and update dashboards

## Apply

Set the Grafana URL and token as Terraform input variables. For PowerShell:

```powershell
$env:TF_VAR_grafana_url = "https://grafana.example.com"
$env:TF_VAR_grafana_auth = "<service-account-token>"

terraform init
terraform plan
terraform apply
```

Terraform prints the dashboard URL after the apply completes. To remove the
dashboard, run `terraform destroy`.
