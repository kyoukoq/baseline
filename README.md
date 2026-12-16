# Baseline

[![Terraform CI](https://github.com/kyoukoq/baseline/actions/workflows/terraform.yml/badge.svg?branch=main&event=push)](https://github.com/kyoukoq/baseline/actions/workflows/terraform.yml)

I built Baseline to practice deploying and monitoring a small HTTP service locally.
Terraform runs Caddy, Prometheus and Grafana in Docker. I keep the monitoring
configuration and dashboard in Git so I can rebuild the stack without setting
up Grafana by hand.

![Grafana dashboard showing Caddy traffic, response times and a 10% HTTP error rate](docs/images/grafana-overview.jpg)

I sent 200 requests to Caddy. Of those, 180 returned `200 OK` and 20 returned
`404 Not Found`. That gave me a 10% error rate to check against the dashboard.

The **Total Requests** panel shows 204 because Prometheus uses `increase()`
to estimate the count across the selected time range.

## Local setup

I run Baseline on Ubuntu 24.04 in WSL2 with rootless Docker. All three
containers share the `baseline` network. Published ports bind to `127.0.0.1`.

| Service | Default URL | What to check |
| --- | --- | --- |
| Caddy | [127.0.0.1:8081/health](http://127.0.0.1:8081/health) | HTTP health check |
| Prometheus | [127.0.0.1:9091/targets](http://127.0.0.1:9091/targets) | Caddy scrape status |
| Grafana | [127.0.0.1:3001](http://127.0.0.1:3001/d/adtzzn8/baseline-service-overview) | Baseline - Service Overview |

## Getting started

You need Terraform 1.12 or later in the 1.x series, Docker with a working
`rootless` context, Git, Bash and curl.

```bash
git clone https://github.com/kyoukoq/baseline.git
cd baseline
docker --context rootless info
terraform init
terraform validate
terraform plan
terraform apply
```

Check the health endpoint from the project root.

```bash
curl -i "$(terraform output -raw caddy_url)/health"
```

Expect `200 OK` with the body `ok`. The root path returns `Baseline`.
Other paths return `404 Not Found`.

## Monitoring

Prometheus scrapes `http://baseline-caddy:9180/metrics` every 15 seconds
over the Docker network. Caddy's metrics port stays internal.

![Prometheus showing the Caddy target as UP](docs/images/prometheus-targets.jpg)

An `UP` target means Prometheus can collect metrics from Caddy.
I check `/health` separately to verify the HTTP response.

### Generate test traffic

Run this loop in Bash to send every tenth request to a missing path.
It prints the number of responses for each status code.

```bash
url=$(terraform output -raw caddy_url)
for i in {1..200}; do
  path=/health
  if (( i % 10 == 0 )); then
    path=/missing
  fi
  curl -sS -o /dev/null -w '%{http_code}\n' "$url$path"
  sleep 0.2
done | sort | uniq -c
```

Expected output

```text
    180 200
     20 404
```

### Grafana dashboard

[Sign in to Grafana](https://grafana.com/docs/grafana/latest/setup-grafana/sign-in-to-grafana/)
and open **Baseline - Service Overview**. The dashboard refreshes every
15 seconds and shows the last 30 minutes by default.

The seven panels cover scrape status, total requests, HTTP error rate,
P95 latency, requests per second, HTTP status codes and response time.

Select the test interval to compare the graph with the terminal output.
Other requests in the same window can change the error rate. If there
is no traffic, the error rate and latency panels may show no data.

In my test, all requests fell into Caddy's first histogram bucket
(0–5 ms). The P95 and P99 values are estimates within that bucket.

### Dashboard provisioning

Terraform copies the provisioning files and dashboard JSON into the
Grafana container. On startup, Grafana connects to Prometheus and loads
`dashboards/baseline-service-overview.json`.

Grafana stores UI changes in the `baseline-grafana-data` volume.
To keep those changes in Git, export the dashboard as V2 Resource JSON
and update the file in `dashboards/`.

## CI and testing

[GitHub Actions](.github/workflows/terraform.yml) runs on pull requests
targeting `main` and on every push to `main`. The `terraform` job must
pass before I can merge a pull request.

| Check | What it verifies |
| --- | --- |
| Terraform | Formatting, provider initialization and configuration validity |
| Caddy | Caddyfile validation using `caddy validate` |
| Prometheus | Configuration validation using `promtool check config` |
| Grafana | Provisioning of the Prometheus data source and dashboard through the Grafana API |

Terraform runs with the backend disabled during initialization and uses
the committed dependency lock file. The workflow never runs
`terraform apply`.

### Grafana smoke test

I wrote a [Bash script](scripts/check-grafana.sh) that starts a temporary
Grafana container using the same image version and provisioning files
as the Terraform deployment.

The script waits for Grafana to become ready, checks that the Prometheus
data source exists and retrieves the dashboard by its UID. It removes
the container when the test finishes, including when a check fails.

The container runs with `--network none`, so the test covers provisioning
only. I verify live metrics separately in the running stack.

To run the test locally, start Docker and run the following command
from the project root with Bash and OpenSSL installed.

```bash
DOCKER_CONTEXT=rootless bash scripts/check-grafana.sh
```

Expected output

```text
Waiting for Grafana...
Checking Prometheus data source...
Checking Baseline dashboard...
Grafana provisioning passed.
```

### Testing failure scenarios

I deliberately introduced two configuration errors in
[PR #5](https://github.com/kyoukoq/baseline/pull/5) to check whether
the pipeline would catch them.

| Test | Result |
| --- | --- |
| Misspelled `scrape_interval` in `prometheus.yml` | Prometheus rejected the unknown field and the Grafana step was skipped |
| Changed the Grafana dashboard provisioning path | Grafana started successfully, but the dashboard API returned `404` |

Both configurations passed `terraform validate`. The additional service
checks caught the errors and branch protection blocked the merge.

I reverted each change, reran the checks and merged the pull request
once all checks passed.

## Configuration

To change Caddy's default port, copy the example file if you don't
already have a `terraform.tfvars` file.

```bash
cp -i terraform.tfvars.example terraform.tfvars
```

Set `http_port` to an available port between 1024 and 65535.
Run `terraform plan` to review the change, then `terraform apply`
to recreate the Caddy container with the new port.

### Container restart policies

After restarting WSL, I had to start the Baseline containers manually.
In [PR #7](https://github.com/kyoukoq/baseline/pull/7), I set
`restart = "unless-stopped"` for Caddy, Prometheus and Grafana in Terraform.
Terraform updated all three containers in place. Their IDs stayed the same.

I chose [`unless-stopped`](https://docs.docker.com/engine/containers/start-containers-automatically/)
so Docker brings running services back after a daemon restart and leaves
manually stopped containers offline.

| What I tested | What happened |
| --- | --- |
| Stopped the Caddy process with `docker exec baseline-caddy caddy stop` | Docker restarted the container and `/health` returned `200 OK`. |
| Ran `docker stop baseline-caddy` | Caddy stayed stopped. Prometheus showed `DOWN` until I started Caddy again. |
| Restarted an isolated rootless Docker daemon with two Caddy containers | The running container came back. The one I had stopped manually stayed stopped. |

You can check the current restart policies with `docker inspect`.

```bash
docker --context rootless inspect \
  --format '{{.Name}} {{.State.Status}} {{.HostConfig.RestartPolicy.Name}}' \
  baseline-caddy baseline-prometheus baseline-grafana
```

## Outputs

Terraform exposes the Caddy container name, ID and local URL.

```bash
terraform output
terraform output -raw caddy_url
```

## Cleanup

```bash
terraform destroy
```

This also removes the Grafana volume. Export any dashboard changes
you want to keep before confirming.

## Next steps

- Automate host setup with Ansible.
- Automate deployment and verify the health endpoint after each release.