# Keep DuckDNS's public A record synchronized with the current WAN IPv4.
# This is separate from Caddy's DNS-01 TXT updates for TLS certificates.
resource "truenas_app" "duckdns" {
  name       = "duckdns"
  custom_app = true
  running    = true

  custom_compose_config_string = yamlencode({
    name = "duckdns"
    services = {
      duckdns = {
        image          = "lscr.io/linuxserver/duckdns:latest"
        container_name = "duckdns"
        environment = {
          PUID       = "568"
          PGID       = "568"
          TZ         = "Europe/Bucharest"
          SUBDOMAINS = trimsuffix(var.duckdns_domain, ".duckdns.org")
          LOG_FILE   = "false"
        }
        restart = "unless-stopped"
      }
    }
  })

  # Keep the DuckDNS token out of normal Compose configuration and Terraform state.
  custom_compose_config_string_wo = yamlencode({
    services = {
      duckdns = {
        environment = {
          TOKEN = var.duckdns_api_token
        }
      }
    }
  })

  custom_compose_config_string_wo_version = 1
}
