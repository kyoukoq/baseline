variable "http_port" {
  description = "Host port for Caddy HTTP traffic"
  type        = number
  default     = 8081
  validation {
    condition = (
      var.http_port >= 1024 &&
      var.http_port <= 65535 &&
      floor(var.http_port) == var.http_port
    )
    error_message = "http_port must be a whole number between 1024 and 65535"
  }
}