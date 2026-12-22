# Hello World Grafana Dashboard

This Terraform configuration creates a Hello World dashboard, a Linux host
resources dashboard, and a Slack heartbeat alert. It does not create a Grafana
instance.

## Requirements

- Terraform 1.1 or later
- A reachable Grafana instance
- A Grafana service account token with permission to manage dashboards, data
  sources, folders, and alerting provisioning resources
- An existing Slack contact point and a default contact point in Grafana
- A Prometheus data source scraping Linux hosts with node_exporter for the host
  resources dashboard

## Project structure

- `main.tf` configures the provider, remote state, and child modules.
- Add dashboard resources to `.tf` files in `dashboards/`.
- `alerts/` configures the heartbeat alert and the notification policy.

Run Terraform from the project root, not from either subdirectory. Both modules
share the root provider and state. The root configuration includes a `moved`
block to migrate the existing Hello World dashboard's state address without
recreating it; review the plan before applying.

## Linux host resources dashboard

Select a Prometheus data source, job, and host at the top of the **Linux Host
Resources** dashboard. It shows CPU and memory utilization, disk read/write
throughput and IOPS by device, and network receive/transmit throughput and
bandwidth utilization by interface. The dashboard discovers jobs and hosts using
`node_uname_info`; the host list requires this metric to be collected.

Network utilization uses `node_network_speed_bytes` as the reported link speed.
Interfaces with missing or zero speed, including some virtual interfaces, have
no utilization data; throughput can still be displayed. The reported link speed
may differ from a provider's or network path's bandwidth limit. Read and write
disk series are shown per device; physical devices, partitions, and virtual
devices can overlap and should not be added together without checking the
storage topology.

## Heartbeat alert

The heartbeat uses a dedicated TestData data source and an always-firing rule.
Grafana evaluates it every minute and routes it to the existing Slack contact
point, with a five-minute repeat interval. The first message follows the group
wait; repeat delivery can be delayed by scheduling or delivery failures. The
rule's firing status is expected and indicates a heartbeat, not an incident.
The existing Slack contact point controls the message format.
After applying, confirm that the rule is firing and that two Slack messages
arrive approximately five minutes apart. Check the rule's evaluation errors,
notification policy, silences, and contact point if they do not arrive.

Terraform manages the **entire notification policy tree**, replacing any existing
tree. The configured default contact point receives other alerts; existing
routes, grouping, timings, and mute settings are not retained. Review and
recreate any required policies in `alerts/main.tf` before applying. Use Grafana
contact point names, not Slack channel names or webhook URLs.

The heartbeat only proves that alert evaluation and delivery were working when
the message was sent; it does not check every Grafana feature. Grafana cannot
send a notification if it is down. Use an independent external monitor that
alerts when heartbeats stop if downtime detection is required.

## Apply

For local runs, authenticate to Azure with an identity that can access the state
container (`Storage Blob Data Contributor`), then set the Grafana URL and token.
The CI workflow uses GitHub OIDC; for a local Azure CLI session, initialize the
same backend with CLI authentication. For PowerShell:

```powershell
az login
$env:TF_VAR_grafana_url = "https://grafana.example.com"
$env:TF_VAR_grafana_auth = "<service-account-token>"
$env:TF_VAR_grafana_slack_contact_point = "<existing-slack-contact-point-name>"
$env:TF_VAR_grafana_default_contact_point = "<existing-default-contact-point-name>"

terraform init -backend-config="use_oidc=false"
terraform plan
terraform apply
```

Terraform prints both dashboard URLs after the apply completes. To remove the
managed resources, run `terraform destroy`.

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
- Add `GRAFANA_SLACK_CONTACT_POINT` and `GRAFANA_DEFAULT_CONTACT_POINT` as
  environment variables with the names of the existing Grafana contact points.

The workflow maps these values to the corresponding Terraform variables. It
authenticates to Azure using GitHub OIDC; the federated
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
