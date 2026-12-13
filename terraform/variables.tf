# Declare Terraform input variables here.


variable "truenas_endpoint" {
  description = "TrueNAS API WebSocket endpoint"
  type        = string
  sensitive   = true
}

variable "truenas_api_key" {
  description = "TrueNAS API key"
  type        = string
  sensitive   = true
}

variable "smb_user_password" {
  description = "Password for the dedicated SMB file access account"
  type        = string
  sensitive   = true
}

variable "truenas_insecure" {
  description = "Whether to skip TLS certificate validation"
  type        = bool
  default     = true
}

variable "truenas_hostname" {
  description = "Hostname of the TrueNAS server"
  type        = string
  default     = "truenas"
}

variable "ups_monitor_password" {
  description = "NUT monitor password"
  type        = string
  sensitive   = true
  default     = "tesTPassw0rd"
}

variable "immich_db_password" {
  description = "Immich PostgreSQL password"
  type        = string
  sensitive   = true
}

variable "nordvpn_wireguard_private_key" {
  description = "NordVPN WireGuard private key from a manual WireGuard configuration file"
  type        = string
  sensitive   = true
}

variable "qbittorrent_webui_password" {
  description = "Local qBittorrent Web UI password"
  type        = string
  sensitive   = true
}

variable "truenas_lan_ip" {
  description = "TrueNAS LAN address used for direct application port bindings"
  type        = string
  default     = "192.168.0.174"
}

variable "home_lan_subnet" {
  description = "Home LAN subnet allowed to access services through Gluetun"
  type        = string
  default     = "192.168.0.0/24"
}

variable "service_lan_ip" {
  description = "Dedicated TrueNAS LAN alias used by AdGuard Home and Caddy"
  type        = string
  default     = "192.168.0.2"
}

variable "duckdns_domain" {
  description = "DuckDNS hostname used for the publicly trusted service-prefix certificate"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[.]duckdns[.]org$", var.duckdns_domain))
    error_message = "Use the full DuckDNS hostname, such as media-name.duckdns.org."
  }
}

variable "duckdns_api_token" {
  description = "DuckDNS API token used only by Caddy's DNS-01 certificate challenge"
  type        = string
  sensitive   = true
}

variable "stremio_jellyfin_manage_key" {
  description = "Password protecting the Stremio-Jellyfin add-on management page"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.stremio_jellyfin_manage_key) >= 32
    error_message = "Use a randomly generated Stremio-Jellyfin management key at least 32 characters long."
  }
}

variable "truenas_ipv4_gateway" {
  description = "IPv4 default gateway for the TrueNAS LAN interface"
  type        = string
  default     = "192.168.0.1"
}
