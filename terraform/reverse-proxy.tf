# Caddy reverse proxy. The routes are home-LAN-only. home.arpa names use
# Caddy's private CA; DuckDNS service prefixes use a DNS-validated public cert.

resource "truenas_dataset" "caddy" {
  name          = "apps/caddy"
  share_type    = "APPS"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_app" "caddy" {
  name       = "caddy"
  custom_app = true
  running    = true

  depends_on = [
    truenas_network_interface.lan,
    truenas_dataset.caddy
  ]

  custom_compose_config_string = yamlencode({
    name = "caddy"
    services = {
      caddy = {
        image          = "caddy:2.11.9-builder"
        container_name = "caddy"
        entrypoint     = ["/bin/sh", "-ec"]
        command = [
          "binary=/config/caddy-2.11.9-duckdns-0.5.0\nif [ ! -x \"$$binary\" ]; then xcaddy build v2.11.9 --with github.com/caddy-dns/duckdns@v0.5.0 --output \"$$binary\"; fi\ncat > /tmp/Caddyfile <<'CADDYFILE'\n${replace(file("${path.module}/Caddyfile"), "__DUCKDNS_DOMAIN__", var.duckdns_domain)}\nCADDYFILE\nexec \"$$binary\" run --config /tmp/Caddyfile --adapter caddyfile"
        ]
        ports = [
          "${var.service_lan_ip}:80:80/tcp",
          "${var.service_lan_ip}:443:443/tcp",
          "${var.service_lan_ip}:443:443/udp",
          "${var.service_lan_ip}:9443:9443/tcp"
        ]
        volumes = [
          "/mnt/apps/caddy/data:/data",
          "/mnt/apps/caddy/config:/config"
        ]
        environment = {
          TZ = "Europe/Bucharest"
        }
        restart = "unless-stopped"
      }
    }
  })

  custom_compose_config_string_wo = yamlencode({
    services = {
      caddy = {
        environment = {
          DUCKDNS_API_TOKEN = var.duckdns_api_token
        }
      }
    }
  })

  custom_compose_config_string_wo_version = 1
}
