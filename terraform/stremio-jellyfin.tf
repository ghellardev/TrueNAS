# Standalone Stremio add-on for the existing Jellyfin library. This avoids
# Jellyfin's plugin settings page and keeps the add-on isolated from other apps.
resource "truenas_dataset" "stremio_jellyfin_config" {
  name          = "apps/stremio-jellyfin-config"
  share_type    = "APPS"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_filesystem_acl" "stremio_jellyfin_config" {
  path = "/mnt/apps/stremio-jellyfin-config"
  uid  = 1000
  gid  = 1000

  entries = jsonencode([
    { tag = "owner@", type = "ALLOW", perms = { BASIC = "FULL_CONTROL" }, flags = { BASIC = "INHERIT" } },
    { tag = "group@", type = "ALLOW", perms = { BASIC = "MODIFY" }, flags = { BASIC = "INHERIT" } },
    { tag = "everyone@", type = "ALLOW", perms = { BASIC = "READ" }, flags = { BASIC = "INHERIT" } }
  ])

  depends_on = [truenas_dataset.stremio_jellyfin_config]

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_app" "stremio_jellyfin" {
  name       = "stremio-jellyfin"
  custom_app = true
  running    = true

  depends_on = [
    truenas_filesystem_acl.stremio_jellyfin_config,
    truenas_app.jellyfin
  ]

  custom_compose_config_string = yamlencode({
    name = "stremio-jellyfin"
    services = {
      stremio-jellyfin = {
        image = "stremio-jellyfin:main"
        build = {
          context = "https://github.com/shaikhnedab/stremio-jellyfin.git#main"
        }
        container_name = "stremio-jellyfin"
        ports          = ["${var.truenas_lan_ip}:7000:7000/tcp"]
        volumes        = ["/mnt/apps/stremio-jellyfin-config:/app/config"]
        environment = {
          PORT        = "7000"
          CONFIG_PATH = "/app/config/config.json"
        }
        restart = "unless-stopped"
      }
    }
  })

  # Do not place MANAGE_KEY in Terraform state or the normal Compose config.
  custom_compose_config_string_wo = yamlencode({
    services = {
      stremio-jellyfin = {
        environment = {
          MANAGE_KEY = var.stremio_jellyfin_manage_key
        }
      }
    }
  })

  custom_compose_config_string_wo_version = 1
}
