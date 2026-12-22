# Hello World Grafana Dashboard

This Terraform configuration creates a Grafana dashboard with one Markdown panel
that displays **Hello World**. It manages the dashboard only; it does not create
a Grafana instance.

## Requirements

- Terraform 1.1 or later
- A reachable Grafana instance
- A Grafana service account token with permission to create and update dashboards

## Project structure

- `main.tf` configures the provider, remote state, and child modules.
- Add dashboard resources to `.tf` files in `dashboards/`.
- Add alerting resources to `.tf` files in `alerts/`. No alerts are configured yet.

Run Terraform from the project root, not from either subdirectory. Both modules
share the root provider and state. The root configuration includes a `moved`
block to migrate the existing Hello World dashboard's state address without
recreating it; review the plan before applying.

## Apply

For local runs, authenticate to Azure with an identity that can access the state
container (`Storage Blob Data Contributor`), then set the Grafana URL and token.
The CI workflow uses GitHub OIDC; for a local Azure CLI session, initialize the
same backend with CLI authentication. For PowerShell:

```powershell
az login
$env:TF_VAR_grafana_url = "https://grafana.example.com"
$env:TF_VAR_grafana_auth = "<service-account-token>"

terraform init -backend-config="use_oidc=false"
terraform plan
terraform apply
```

Terraform prints the dashboard URL after the apply completes. To remove the
dashboard, run `terraform destroy`.

## GitHub Actions

The workflow in `.github/workflows/terraform.yml` runs formatting, initialization,
and validation on pull requests targeting `main`. It does not expose the Grafana
token to pull request jobs. On pushes to `main` (and manual runs on `main`), it
also runs `terraform plan`; pushes do not apply changes.

The `plan` job uses the GitHub Environment named `Stage`. Configure these under
**Settings > Environments > Stage**:

- Add the environment variable `GRAFANA_URL` with the Grafana base URL, including
  its scheme (for example, `https://grafana.example.com`).
- Add the environment variables `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and
  `AZURE_SUBSCRIPTION_ID` using the Azure identity details.
- Add the environment secret `GRAFANA_TOKEN` with a Grafana service account token.

The workflow maps these values to the Terraform variables `grafana_url` and
`grafana_auth`. It authenticates to Azure using GitHub OIDC; the federated
credential must trust this repository's `Stage` Environment. The Azure identity
needs the **Storage Blob Data Contributor** role on the state container. The
backend uses storage account `cairadsharedstorage`, container `grafana`, and
blob key `grafana/terraform.tfstate`. Ensure the runner can reach both Azure
Blob Storage and Grafana; use a self-hosted runner if either is private.

To apply, push the workflow changes to `main`, then open **Actions > Terraform >
Run workflow**, select `main`, and enable **Apply the generated Terraform plan**.
The workflow applies the plan generated in that same run. If the option is not
enabled, it only plans. An approval configured on the `Stage` environment happens
before the job starts, not between its plan and apply steps.
