output "caddy_url" {
  description = "Local URL for Caddy."
  value       = "http://${docker_container.caddy.ports[0].ip}:${docker_container.caddy.ports[0].external}"
}

output "container_name" {
  description = "Name of the Caddy container."
  value       = docker_container.caddy.name
}

output "container_id" {
  description = "Docker ID of the Caddy container."
  value       = docker_container.caddy.id
}
