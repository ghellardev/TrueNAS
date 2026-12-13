# SMB shares and storage for user-accessible files.

resource "truenas_user" "nas_files" {
  username             = "nasfiles"
  full_name            = "NAS File Access"
  group_create         = true
  home                 = "/var/empty"
  shell                = "/usr/sbin/nologin"
  smb                  = true
  ssh_password_enabled = false
  password             = var.smb_user_password
  password_wo_version  = 1
}

resource "truenas_dataset" "personal_files" {
  name          = "bulk/files"
  share_type    = "SMB"
  acltype       = "nfsv4"
  compression   = "LZ4"
  force_destroy = false

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_filesystem_acl" "personal_files" {
  path = "/mnt/bulk/files"
  uid  = truenas_user.nas_files.uid
  gid  = truenas_user.nas_files.group

  entries = jsonencode([
    { tag = "owner@", type = "ALLOW", perms = { BASIC = "FULL_CONTROL" }, flags = { BASIC = "INHERIT" } },
    { tag = "group@", type = "ALLOW", perms = { BASIC = "MODIFY" }, flags = { BASIC = "INHERIT" } }
  ])

  depends_on = [truenas_dataset.personal_files]

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_smb_share" "personal_files" {
  name    = "files"
  path    = "/mnt/bulk/files"
  enabled = true
  ro      = false
  comment = "Personal files"

  depends_on = [truenas_filesystem_acl.personal_files]
}

resource "truenas_smb_share" "torrent_downloads" {
  name    = "downloads"
  path    = "/mnt/bulk/torrents"
  enabled = true
  ro      = true
  comment = "Read-only access to qBittorrent downloads"
}
