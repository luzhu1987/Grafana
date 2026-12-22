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

## GitHub Actions

The workflow in `.github/workflows/terraform.yml` runs formatting, initialization,
and validation on pull requests targeting `main`. It does not expose the Grafana
token to pull request jobs. On pushes to `main` (and manual runs on `main`), it
also runs `terraform plan`.

The `plan` job uses the GitHub Environment named `Stage`. Configure these under
**Settings > Environments > Stage**:

- Add the environment variable `GRAFANA_URL` with the Grafana base URL, including
  its scheme (for example, `https://grafana.example.com`).
- Add the environment secret `GRAFANA_TOKEN` with a Grafana service account token.

The workflow maps these values to the Terraform variables `grafana_url` and
`grafana_auth`. If Grafana is only reachable on a private network, use a
self-hosted runner that can access it.

The workflow intentionally does not run `terraform apply`. No remote state
backend is configured yet, so a GitHub-hosted runner cannot retain Terraform
state between runs. Choose and configure a remote backend before enabling
automated applies or relying on CI plans to track existing resources.
