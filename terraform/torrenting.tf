# Torrent data is kept separate from the existing Immich library.
resource "truenas_dataset" "torrent_downloads" {
  name          = "bulk/torrents"
  share_type    = "APPS"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_dataset" "qbittorrent_config" {
  name          = "apps/qbittorrent-config"
  share_type    = "APPS"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

# Manage the dataset's existing NFSv4 ACL directly instead of changing Unix
# mode bits on top of an inherited non-trivial ACL.
resource "truenas_filesystem_acl" "torrent_downloads" {
  path = "/mnt/bulk/torrents"
  uid  = 568
  gid  = 568

  entries = jsonencode([
    { tag = "owner@", type = "ALLOW", perms = { BASIC = "FULL_CONTROL" }, flags = { BASIC = "INHERIT" } },
    { tag = "group@", type = "ALLOW", perms = { BASIC = "MODIFY" }, flags = { BASIC = "INHERIT" } },
    { tag = "everyone@", type = "ALLOW", perms = { BASIC = "READ" }, flags = { BASIC = "INHERIT" } }
  ])

  depends_on = [
    truenas_dataset.torrent_downloads
  ]

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_app" "torrent_vpn" {
  name       = "torrent-vpn"
  custom_app = true
  running    = true

  depends_on = [
    truenas_dataset.torrent_downloads,
    truenas_dataset.qbittorrent_config,
    truenas_filesystem_acl.torrent_downloads
  ]

  custom_compose_config_string = <<-YAML
    name: torrent-vpn

    services:
      gluetun:
        image: qmcgaw/gluetun:v3.41.0
        container_name: gluetun
        cap_add:
          - NET_ADMIN
        devices:
          - /dev/net/tun:/dev/net/tun
        healthcheck:
          test: ["CMD", "/gluetun-entrypoint", "healthcheck"]
          interval: 10s
          timeout: 5s
          retries: 6
          start_period: 90s
        ports:
          - "${var.truenas_lan_ip}:8080:8080/tcp"
        environment:
          VPN_SERVICE_PROVIDER: nordvpn
          VPN_TYPE: wireguard
          FIREWALL: "on"
          FIREWALL_INPUT_PORTS: "8080"
          FIREWALL_OUTBOUND_SUBNETS: "${var.home_lan_subnet}"
          TZ: Europe/Bucharest
        restart: unless-stopped

      qbittorrent-config-init:
        image: alpine:3.22
        container_name: qbittorrent-config-init
        user: "0:0"
        environment:
          QBITTORRENT_WEBUI_PASSWORD: ""
        volumes:
          - /mnt/apps/qbittorrent-config:/config
        entrypoint: ["/bin/sh", "-ec"]
        command:
          - |
            mkdir -p /config/qBittorrent
            if [ ! -f /config/qBittorrent/qBittorrent.conf ]; then
              cat > /config/qBittorrent/qBittorrent.conf <<'QBTCONF'
            [BitTorrent]
            Session\DefaultSavePath=/downloads/
            Session\GlobalMaxRatio=0
            Session\TempPath=/downloads/incomplete/
            Session\TempPathEnabled=true
            Session\ShareLimitAction=Stop

            [LegalNotice]
            Accepted=true

            [Preferences]
            Downloads\SavePath=/downloads/
            Downloads\TempPath=/downloads/incomplete/
            Downloads\TempPathEnabled=true
            QBTCONF
              apk add --no-cache python3 >/dev/null
              python3 - <<'PY'
            import base64
            import hashlib
            import os
            import secrets

            password = os.environ["QBITTORRENT_WEBUI_PASSWORD"].encode()
            salt_bytes = secrets.token_bytes(16)
            hash_bytes = hashlib.pbkdf2_hmac("sha512", password, salt_bytes, 100000)
            salt = base64.b64encode(salt_bytes).decode()
            hashed = base64.b64encode(hash_bytes).decode()
            with open("/config/qBittorrent/qBittorrent.conf", "a", encoding="utf-8") as config:
                config.write("WebUI" + chr(92) + "Username=admin\n")
                config.write("WebUI" + chr(92) + "Password_PBKDF2=\"@ByteArray(" + salt + ":" + hashed + ")\"\n")
            PY
            fi
            chown -R 568:568 /config/qBittorrent
        restart: "no"

      qbittorrent:
        image: lscr.io/linuxserver/qbittorrent:5.3.0
        container_name: qbittorrent
        network_mode: "service:gluetun"
        depends_on:
          gluetun:
            condition: service_healthy
          qbittorrent-config-init:
            condition: service_completed_successfully
        environment:
          PUID: "568"
          PGID: "568"
          UMASK: "002"
          TZ: Europe/Bucharest
          WEBUI_PORT: "8080"
          TORRENTING_PORT: "6881"
        volumes:
          - /mnt/apps/qbittorrent-config:/config
          - /mnt/bulk/torrents:/downloads
        restart: unless-stopped
  YAML

  # NordVPN's WireGuard private key and qBittorrent's Web UI password are
  # written through the provider's write-only Compose field.
  custom_compose_config_string_wo = yamlencode({
    services = {
      gluetun = {
        environment = {
          WIREGUARD_PRIVATE_KEY = var.nordvpn_wireguard_private_key
        }
      }
      qbittorrent-config-init = {
        environment = {
          QBITTORRENT_WEBUI_PASSWORD = var.qbittorrent_webui_password
        }
      }
    }
  })

  custom_compose_config_string_wo_version = 1
}
