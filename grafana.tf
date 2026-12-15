resource "docker_image" "grafana" {
  name = "grafana/grafana:13.3.3"
}

resource "docker_volume" "grafana" {
  name = "baseline-grafana-data"
}

resource "docker_container" "grafana" {
  name  = "baseline-grafana"
  image = docker_image.grafana.image_id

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

  ports {
    internal = 3000
    external = 3001
    ip       = "127.0.0.1"
  }
}