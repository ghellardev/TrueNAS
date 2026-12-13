provider "adguard" {
  # Connect to AdGuard's admin API directly; the setup wizard maps container
  # port 80 to host port 3001. This does not depend on Caddy being available.
  host     = "${var.service_lan_ip}:3001"
  username = var.adguard_admin_username
  password = var.adguard_admin_password
  scheme   = "http"
  timeout  = 10
}
