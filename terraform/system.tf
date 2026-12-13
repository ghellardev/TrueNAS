
# General TrueNAS system configuration

resource "truenas_system_general" "config" {
  timezone     = "Europe/Bucharest"
  ui_address   = [var.truenas_lan_ip]
  ui_port      = 8081
  ui_httpsport = 8443
}
