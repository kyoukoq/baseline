provider "docker" {
  context = "rootless"
}

resource "docker_image" "caddy" {
  name = "caddy:2.11.9-alpine"
}

resource "docker_container" "caddy" {
  name  = "baseline-caddy"
  image = docker_image.caddy.image_id

  ports {
    internal = 80
    external = var.http_port
    ip       = "127.0.0.1"
  }
}