variable "service_lan_ip" {
  description = "Dedicated TrueNAS LAN address used by AdGuard Home and Caddy"
  type        = string
  default     = "192.168.0.2"
}

variable "duckdns_domain" {
  description = "DuckDNS hostname whose apex and service prefixes are rewritten locally"
  type        = string
}

variable "adguard_admin_username" {
  description = "AdGuard Home administrator username"
  type        = string
  sensitive   = true
}

variable "adguard_admin_password" {
  description = "AdGuard Home administrator password"
  type        = string
  sensitive   = true
}
