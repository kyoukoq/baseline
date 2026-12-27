#!/usr/bin/env bash
# Run with --plan, --health or --apply from the Baseline repository.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

fail() { echo "Error: $*" >&2; exit 1; }

require_green_main() {
  [[ $(git branch --show-current) == main ]] || fail "Switch to main first."
  local dirty sha remote result
  dirty=$(git status --porcelain)
  [[ -z $dirty ]] || fail "Commit or set aside local changes first."
  sha=$(git rev-parse HEAD)
  remote=$(gh api 'repos/{owner}/{repo}/commits/main' --jq '.sha')
  [[ $sha == "$remote" ]] || fail "Local main differs from GitHub main."
  result=$(gh run list --workflow terraform.yml --event push --branch main \
    --commit "$sha" --limit 1 --json conclusion --jq '.[0].conclusion')
  [[ $result == success ]] || fail "No successful main CI run for $sha. Check GitHub Actions."
  echo "CI passed for $sha"
}

check_health() {
  local url
  url=$(terraform output -raw caddy_url)
  local -a options=(-fsS --max-time 5 --retry 15 --retry-connrefused --retry-delay 1)
  echo "Checking Caddy..."
  [[ $(curl "${options[@]}" "$url/health") == ok ]] || fail "Caddy health check failed."
  echo "Checking Prometheus..."
  curl "${options[@]}" -o /dev/null http://127.0.0.1:9091/-/ready
  echo "Checking Grafana..."
  curl "${options[@]}" http://127.0.0.1:3001/api/health |
    python3 -c 'import json, sys; sys.exit(json.load(sys.stdin).get("database") != "ok")' ||
    fail "Grafana health check failed."
  echo "All three health checks passed."
}

case "${1:-}" in
  --plan) ;;
  --health) check_health; exit 0 ;;
  --apply) require_green_main ;;
  *) fail "Usage: bash scripts/deploy.sh --plan | --health | --apply" ;;
esac

docker --context rootless info --format 'Docker Engine {{.ServerVersion}}'
terraform init -input=false -lockfile=readonly
terraform validate
if [[ $1 == --plan ]]; then
  terraform plan -input=false
else
  # Terraform presents the plan and asks for approval when there are changes.
  terraform apply
  check_health
fi
