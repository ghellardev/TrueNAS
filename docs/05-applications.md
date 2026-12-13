# 05 — Applications

## Application inventory

| Application | Configuration and last recorded evidence | Open work |
|---|---|---|
| Immich | Main state reports running; Photos route returned HTTP 200 on 2026-11-25 | Document import/upload operations and tested backup/restore |
| Home Assistant | Main state reports running; HA route returned HTTP 200 on 2026-11-25 | Confirm the Caddy trusted-proxy settings in the Home Assistant UI |
| qBittorrent/Gluetun | Main state reports running; Torrents route returned HTTP 200 on 2026-11-25 | Check VPN kill-switch; refresh found Compose drift and an available app update on 2026-12-13 |
| Jellyfin | Main state reports running; route returned HTTP 302 on 2026-11-25 | Confirm first-run wizard, Jellyfin user, and `/media` library setup |
| Stremio-Jellyfin | Main state reports running; route returned HTTP 302 on 2026-11-25 | Confirm add-on configuration, API key use, and manifest installation |
| AdGuard Home | Main state reports running; separate AdGuard state tracks 16 settings/filter/rewrite resources; DNS checks passed on 2026-12-12 | Verify ongoing filter refresh and DNS behavior during operations |
| Caddy | Main state reports running; seven DuckDNS-prefixed routes responded on 2026-11-25 | Review backend TLS verification and maintain route access policy |
| DuckDNS updater | Main state reports running; first API update succeeded on 2026-12-12 | Confirm continued updates after WAN address changes |

On 2026-12-13, the read-only Terraform refresh returned the app objects as running. That is TrueNAS resource state, not an application health check. The HTTP responses above are the latest recorded endpoint checks.

## Immich

The Terraform Compose configuration declares:

- Immich server and machine-learning images from ghcr.io at v3, pinned by image digest.
- Valkey 9, also pinned by image digest, for the Redis-compatible service.
- Immich PostgreSQL image based on PostgreSQL 14 with the VectorChord and pgvectors extensions, pinned by digest.
- Server media mount at /mnt/bulk/immich-library, mapped to /data in the container.
- PostgreSQL, Valkey, and machine-learning cache mounts under /mnt/apps.
- Server port mapping 2283:2283.
- Europe/Bucharest timezone.
- Health checks for Valkey and service dependencies so the server waits for healthy database/cache services.
- An Immich database password supplied through the provider's separate write-only Compose configuration field. The value is not documented here.

Verify current upstream image versions and the digest-to-version mapping when planning upgrades. Confirm that the dataset paths exist and are mounted as intended. GPU acceleration is not configured in the shown Immich Compose definition.

## Home Assistant

The Terraform Compose configuration declares:

- Image ghcr.io/home-assistant/home-assistant:2026.11.2.
- Host networking.
- Persistent configuration at /mnt/apps/home-assistant mapped to /config.
- Host localtime mounted read-only and timezone set to Europe/Bucharest.
- A Sonoff Zigbee 3.0 USB Dongle Plus V2 device path mapped to /dev/ttyUSB0.
- Restart policy unless-stopped.

Home Assistant uses host networking and declares no explicit port mapping. The image tag, USB device path, host-network access, and physical dongle availability still need verification against the hardware. The separate trusted-proxy settings are managed in the Home Assistant UI; their completion is not recorded here.

## Jellyfin

The Terraform configuration declares Jellyfin 10.11.11 as a separate custom app, bound to the NAS LAN address on TCP 8096. It runs as UID/GID 568, uses separate configuration and cache datasets, and mounts `/mnt/bulk/torrents` at `/media` read-only. This lets Jellyfin index and stream qBittorrent files without modifying them. It does not join the Gluetun network namespace.

Direct LAN access is `http://192.168.0.174:8096`; Caddy serves `https://jellyfin.home.arpa` and the publicly trusted `https://jellyfin.<duckdns-hostname>` prefix. Complete Jellyfin's first-run setup and create the media library through its UI. Stremio integration is provided by a separate add-on app, not a Jellyfin plugin.

## Stremio-Jellyfin add-on

The standalone `stremio-jellyfin` container exposes the existing Jellyfin library to Stremio without relying on a Jellyfin plugin settings page. Its app is built from the upstream GitHub Compose build context; persistent add-on configuration is stored in the protected `apps/stremio-jellyfin-config` dataset. The web setup endpoint is available at `https://stremio.<duckdns-hostname>` and through the older TCP 9443 address; both routes are restricted to the home subnet.

## Application operations still to document

- [ ] Record app-level health checks and observed versions separately from Terraform's `running` attribute.
- [ ] Document Immich library/import/upload paths, user access, and GPU decision.
- [ ] Confirm Home Assistant trusted-proxy settings and document integrations, Zigbee configuration, and recovery needs.
- [ ] Complete Jellyfin library and Stremio add-on setup, then record a playback check.
- [ ] Reconcile the qBittorrent/Gluetun Compose drift; verify VPN egress and the kill-switch before updating.
- [ ] Define and test application-consistent backups and restores for databases, media, and configuration.
- [ ] Document upgrade and rollback procedures.
