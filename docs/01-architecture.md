# 01 — Architecture

## Purpose and status

This project documents and manages a self-hosted TrueNAS SCALE environment with Terraform. This status was reviewed on 2026-12-13 against the repository, local Terraform states, a full read-only refresh, and recorded service checks. A Terraform state value of `running = true` is not an application health check.

## Management flow

Windows workstation
    |
    | Git, Terraform CLI, provider API requests
    v
TrueNAS API
    |
    v
HP EliteDesk 800 G5 Tower
    |
    +-- ZFS storage
    +-- TrueNAS applications / custom Compose deployments
         +-- Immich
         +-- Home Assistant
         +-- AdGuard Home and Caddy
         +-- DuckDNS updater
         +-- Tailscale (planned; not installed)

Remote access is planned through a private Tailscale connection and limited NAS routes. The existing Caddy routes remain home-LAN-only until that design is installed and verified.

GitHub stores the configuration and documentation and runs static Terraform checks. The CI job does not connect to the NAS.

## Components and responsibilities

| Component | Responsibility | Status |
|---|---|---|
| Windows workstation | Terraform execution and administration | Identified; workstation details TODO |
| Terraform | Reads inventory and manages selected host resources | Main and AdGuard states exist; full refresh reports unresolved drift |
| TrueNAS provider/API | Communicates with the host | Provider configured; live connectivity not rechecked here |
| GitHub | Version control and static checks | Workflow present |
| TrueNAS SCALE | Storage and application platform | Host model documented; exact version still needs confirmation |
| Immich | Photo and video management | State reports running; Photos route returned HTTP 200 on 2026-11-25 |
| Home Assistant | Home automation | State reports running; HA route returned HTTP 200; trusted-proxy UI check remains open |
| qBittorrent and Gluetun | Torrent client behind VPN | State reports running; Torrents route returned HTTP 200; kill-switch test remains open; Compose drift reported 2026-12-13 |
| Jellyfin | Media indexing and streaming | State reports running; route returned HTTP 302 on 2026-11-25; library setup is unconfirmed |
| Stremio-Jellyfin | Stremio access to Jellyfin | State reports running; route returned HTTP 302 on 2026-11-25; add-on setup is unconfirmed |
| AdGuard Home | LAN DNS rewrites and DNS filtering | DNS checks and service routes verified; separate Terraform state tracks config and rewrites |
| Caddy | HTTPS reverse proxy for LAN services | Seven prefixed DuckDNS routes verified on 2026-11-25 |
| DuckDNS updater | Updates DuckDNS public IPv4 when WAN IP changes | First API update succeeded on 2026-12-12 |
| SMB file access | Personal files and torrent downloads | Shares applied; Windows `X:`/`Y:` mappings visible on 2026-12-13; targeted refresh found no drift |
| Tailscale | Private remote access | Preparation documented; not installed |

## Terraform behavior

The Terraform directory contains both read-only data sources and managed resources. Inventory data sources read system, network, Docker, service, pool, dataset, share, interface, and snapshot information. Resource declarations cover selected service settings, network/Docker settings, storage, and custom applications.

The current files are therefore not read-only as a whole. A Terraform plan may propose changes. Existing resources must be inventoried and imported before Terraform takes ownership. Review every plan before any apply.

## Declared application and storage layout

- The bulk pool is configured as a two-disk HDD mirror; the apps pool is configured as a single-disk stripe with no redundancy.
- The main state tracks datasets for the application stack, torrent downloads, and SMB file access.
- Two NVMe devices are described in comments as a manually configured striped L2ARC cache vdev because of a provider limitation.

The 2026-12-13 read-only refresh reported changed device names/order for both pool topologies compared with the last applied Terraform state. Verify physical disk IDs and the live topology before a normal full plan or apply; see [hardware](02-hardware.md) and [storage](04-storage-design.md).

## Inventory outputs

Terraform outputs currently expose the configured hostname, DNS servers, Docker storage pool and dataset, NVIDIA setting, timezone, system dataset, SSH/SMB/NFS configuration, and selected service status. These values are produced from a mixture of read-only data sources and managed resource attributes. Check the relevant output and its source before treating it as observed live state.

## Outstanding architecture facts

- Exact TrueNAS SCALE version and physical hardware inventory.
- API authentication method, account privileges, and endpoint.
- Network topology, VLANs, firewall, and remote-access path.
- Terraform state ownership, import-versus-create history, and recovery coverage.
- Application health, first-run configuration, and completed user-facing setup.
- Reconcile live SSH enabled/running with the Terraform declaration of disabled/stopped.
- Review the torrent app Compose drift and available update before changing it.

See [security](06-security.md) and [operations](07-operations.md) for credential, state, and recovery concerns.
