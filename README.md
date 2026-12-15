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
curl -I http://localhost:8081
```

## Configuration

The HTTP port can be changed without editing the Terraform code.

```bash
cp terraform.tfvars.example terraform.tfvars
```

Set `http_port` to an available port between 1024 and 65535.

Changing the published port requires Terraform to recreate
the container.

## Cleanup

```bash
terraform destroy
```