resource "docker_image" "grafana" {
  name = "grafana/grafana:13.3.3"
}

resource "docker_volume" "grafana" {
  name = "baseline-grafana-data"
}

resource "docker_container" "grafana" {
  name    = "baseline-grafana"
  image   = docker_image.grafana.image_id
  restart = "unless-stopped"

  networks_advanced {
    name = docker_network.baseline.name
  }

  volumes {
    volume_name    = docker_volume.grafana.name
    container_path = "/var/lib/grafana"
  }

  upload {
    file    = "/etc/grafana/provisioning/datasources/prometheus.yml"
    content = file("${path.module}/grafana-datasource.yml")
  }

  upload {
    file    = "/etc/grafana/provisioning/dashboards/baseline.yml"
    content = file("${path.module}/grafana-dashboards.yml")
  }

  upload {
    file    = "/etc/grafana/dashboards/baseline-service-overview.json"
    content = file("${path.module}/dashboards/baseline-service-overview.json")
  }

  ports {
    internal = 3000
    external = 3001
    ip       = "127.0.0.1"
  }
}