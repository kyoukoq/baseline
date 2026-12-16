provider "docker" {
  context = "rootless"
}

resource "docker_network" "baseline" {
  name = "baseline"
}

resource "docker_image" "caddy" {
  name = "caddy:2.11.9-alpine"
}

resource "docker_container" "caddy" {
  name    = "baseline-caddy"
  image   = docker_image.caddy.image_id
  restart = "unless-stopped"

  networks_advanced {
    name = docker_network.baseline.name
  }

  upload {
    file    = "/etc/caddy/Caddyfile"
    content = file("${path.module}/Caddyfile")
  }

  ports {
    internal = 80
    external = var.http_port
    ip       = "127.0.0.1"
  }
}
