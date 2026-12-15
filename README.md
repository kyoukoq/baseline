# Baseline

A personal DevOps project focused on building reproducible
local infrastructure using Infrastructure as Code.

## Goals

- Provision infrastructure with Terraform
- Automate system configuration with Ansible
- Run containerized services with Docker
- Implement monitoring with Prometheus and Grafana
- Automate infrastructure validation with GitHub Actions

## Local setup

I'm running Baseline on Ubuntu 24.04 through WSL2 with Docker
in rootless mode.

Terraform manages the Caddy image and container. The web server
is available at http://localhost:8081 by default.

## Getting started

Make sure Docker is running and the `rootless` context is available.

```bash
terraform init
terraform plan
terraform apply
```

Check if the server is responding:

```bash
curl -I "$(terraform output -raw caddy_url)"
```

## Configuration

The HTTP port can be changed without editing the Terraform code.

```bash
cp terraform.tfvars.example terraform.tfvars
```

Set `http_port` to an available port between 1024 and 65535.

Changing the published port requires Terraform to recreate
the container.

## Outputs

Terraform exposes the container name, ID and local URL after deployment.

```bash
terraform output
```

Individual values can also be retrieved for use in scripts.

```bash
terraform output -raw caddy_url
```

## Cleanup

```bash
terraform destroy
```