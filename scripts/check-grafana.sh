#!/usr/bin/env bash
set -euo pipefail

password=$(openssl rand -hex 24)

id=$(docker run -d --network none \
  -e GF_SECURITY_ADMIN_PASSWORD="$password" \
  -v "$PWD/grafana-datasource.yml:/etc/grafana/provisioning/datasources/prometheus.yml:ro" \
  -v "$PWD/grafana-dashboards.yml:/etc/grafana/provisioning/dashboards/baseline.yml:ro" \
  -v "$PWD/dashboards:/etc/grafana/dashboards:ro" \
  grafana/grafana:13.3.3)

trap 'docker rm -fv "$id" >/dev/null' EXIT

echo "Waiting for Grafana..."

if ! docker exec "$id" curl -fs -o /dev/null \
  --retry 60 --retry-delay 1 --retry-connrefused \
  http://127.0.0.1:3000/api/health; then
  docker logs --tail 30 "$id"
  exit 1
fi

echo "Checking Prometheus data source..."

docker exec "$id" curl -fsS -u "admin:$password" -o /dev/null \
  http://127.0.0.1:3000/api/datasources/uid/baseline-prometheus

echo "Checking Baseline dashboard..."

docker exec "$id" curl -fsS -u "admin:$password" -o /dev/null \
  http://127.0.0.1:3000/apis/dashboard.grafana.app/v2/namespaces/default/dashboards/adtzzn8

echo "Grafana provisioning passed."