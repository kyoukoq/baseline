resource "docker_image" "prometheus" {
  name = "prom/prometheus:v3.13.7"
}

resource "docker_container" "prometheus" {
  name    = "baseline-prometheus"
  image   = docker_image.prometheus.image_id
  restart = "unless-stopped"

  networks_advanced {
    name = docker_network.baseline.name
  }

  upload {
    file    = "/etc/prometheus/prometheus.yml"
    content = file("${path.module}/prometheus.yml")
  }

  ports {
    internal = 9090
    external = 9091
    ip       = "127.0.0.1"
  }
}