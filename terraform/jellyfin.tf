# Jellyfin indexes the existing qBittorrent download dataset without write
# access. It runs as UID/GID 568, the owner used by the torrent dataset.
resource "truenas_dataset" "jellyfin_config" {
  name          = "apps/jellyfin-config"
  share_type    = "APPS"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_dataset" "jellyfin_cache" {
  name          = "apps/jellyfin-cache"
  share_type    = "APPS"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_filesystem_acl" "jellyfin_config" {
  path = "/mnt/apps/jellyfin-config"
  uid  = 568
  gid  = 568

  entries = jsonencode([
    { tag = "owner@", type = "ALLOW", perms = { BASIC = "FULL_CONTROL" }, flags = { BASIC = "INHERIT" } },
    { tag = "group@", type = "ALLOW", perms = { BASIC = "MODIFY" }, flags = { BASIC = "INHERIT" } },
    { tag = "everyone@", type = "ALLOW", perms = { BASIC = "READ" }, flags = { BASIC = "INHERIT" } }
  ])

  depends_on = [truenas_dataset.jellyfin_config]

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_filesystem_acl" "jellyfin_cache" {
  path = "/mnt/apps/jellyfin-cache"
  uid  = 568
  gid  = 568

  entries = jsonencode([
    { tag = "owner@", type = "ALLOW", perms = { BASIC = "FULL_CONTROL" }, flags = { BASIC = "INHERIT" } },
    { tag = "group@", type = "ALLOW", perms = { BASIC = "MODIFY" }, flags = { BASIC = "INHERIT" } },
    { tag = "everyone@", type = "ALLOW", perms = { BASIC = "READ" }, flags = { BASIC = "INHERIT" } }
  ])

  depends_on = [truenas_dataset.jellyfin_cache]

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_app" "jellyfin" {
  name       = "jellyfin"
  custom_app = true
  running    = true

  depends_on = [
    truenas_filesystem_acl.jellyfin_config,
    truenas_filesystem_acl.jellyfin_cache,
    truenas_dataset.torrent_downloads
  ]

  custom_compose_config_string = yamlencode({
    name = "jellyfin"
    services = {
      jellyfin = {
        image          = "jellyfin/jellyfin:10.11.11"
        container_name = "jellyfin"
        user           = "568:568"
        ports          = ["${var.truenas_lan_ip}:8096:8096/tcp"]
        volumes = [
          "/mnt/apps/jellyfin-config:/config",
          "/mnt/apps/jellyfin-cache:/cache",
          "/mnt/bulk/torrents:/media:ro"
        ]
        environment = {
          TZ = "Europe/Bucharest"
        }
        restart = "unless-stopped"
      }
    }
  })
}
