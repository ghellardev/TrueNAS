# 10 — Jellyfin library and Stremio

## Deployment status — 2026-12-13

Terraform deploys Jellyfin and the Stremio-Jellyfin add-on as separate TrueNAS custom apps. Their app and dataset resources are present in state. Jellyfin is configured to index the qBittorrent download dataset at `/mnt/bulk/torrents`, mounted inside Jellyfin as `/media` in read-only mode. Jellyfin configuration and cache live in their own datasets. It does not share Gluetun's network namespace; only qBittorrent uses the NordVPN tunnel. A running flag in TrueNAS state does not establish application health or completed first-run setup.

## Access

- Direct home-network access: `http://192.168.0.174:8096`
- Caddy HTTPS name: `https://jellyfin.home.arpa`
- Publicly trusted HTTPS name for Jellyfin: `https://jellyfin.<duckdns-hostname>`.
- Publicly trusted HTTPS name for the Stremio add-on: `https://stremio.<duckdns-hostname>`.
- Caddy and AdGuard changes use the existing service address, `192.168.0.2`.

The Caddy routes are LAN-only. No router port-forward is needed. The direct IP URL uses HTTP; the DuckDNS prefix names use a publicly trusted certificate. The `jellyfin.home.arpa` alias still uses Caddy's private certificate authority.

## Initial setup

1. Open Jellyfin at `http://192.168.0.174:8096` and confirm its first-run wizard is complete. Create a Jellyfin user and add a Movies or Shows library pointing at `/media` (or use a mixed library if the existing files are a mix).
3. Let Jellyfin scan the current downloads. Media names and folder structure affect metadata matching; organize future downloads into Movies and Shows categories when convenient. Do not move files that are currently active in qBittorrent.
4. Terraform deploys a standalone Stremio-Jellyfin add-on at `https://stremio.<duckdns-hostname>/configure` (the older `:9443` URL remains available). Enter the Jellyfin URL as `http://192.168.0.174:8096` so the add-on and TV use the direct LAN connection. Create a Jellyfin API key in Jellyfin's dashboard and enter it only in the add-on's HTTPS setup page. Then install the generated manifest URL in Stremio.
5. The add-on's install URL contains a base64-encoded Jellyfin API key. Base64 is not encryption: treat the entire generated URL as a password, do not share it or paste it into chat, and remove/revoke the API key if that URL is exposed. The add-on project is a small community project, so review its source and accept this token design before using it.
6. Caddy serves the Stremio prefix on TCP 443 with the wildcard DuckDNS certificate and the existing home-subnet restriction. AdGuard resolves `stremio.<duckdns-hostname>` to Caddy's `.2` address on the LAN. The older `:9443` route remains available. No router port-forward is needed. Playback itself connects directly to Jellyfin at `192.168.0.174:8096`.

Jellyfin's own Google TV app is also available as a direct playback option if the Stremio bridge or private certificate is incompatible with the TV.

## Storage and permissions

Jellyfin runs as UID/GID 568, matching the qBittorrent data owner. The download dataset is mounted read-only, so Jellyfin can index and stream files but cannot rename, delete, or modify them. The media library remains on the bulk pool; Jellyfin's database and cache stay on the apps pool.

The add-on's `/manage` page is protected by `TF_VAR_stremio_jellyfin_manage_key`, supplied only through the ignored local `.env` file and passed using Terraform's write-only Compose configuration.
