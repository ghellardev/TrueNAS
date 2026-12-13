# 04 — Storage Design

## Declared ZFS pools

These definitions come from terraform/storage.tf and comments. Verify pool existence, state, device membership, and health on the TrueNAS host before importing or applying.

| Pool | Declared devices | Topology | Intended use | Important note |
|---|---|---|---|---|
| bulk | WD-BC0MJGPJ and WD-BC0MJRZJ | Two-disk mirror | Bulk data and Immich media library | Tracked in Terraform state; 2026-12-13 refresh reported device-name/order differences that need mapping to physical IDs |
| apps | S425NX2KC97031 | Single-disk stripe | Application and database data | No redundancy; tracked in Terraform state; refresh reported `nvme1n1` → `nvme2n1` |

The main state tracks both pool resources. Whether they were imported or originally created by Terraform is not documented. The configuration sets `force_destroy = false` and `prevent_destroy` on both. These safeguards do not make a pool-topology change safe.

## Cache devices

Terraform comments describe two 1 TB WD SN810 NVMe drives as a striped L2ARC cache vdev added manually through the TrueNAS UI. The workaround comment was written for provider 1.9.2; the current lock file selects 1.9.3, and the limitation has not been retested on that version. This is not a Terraform-managed cache declaration. The 2026-12-13 refresh also reported changed NVMe device names; confirm the live cache members and stable disk IDs in TrueNAS before any pool-related apply.

L2ARC is cache, not pool redundancy or a backup. Do not confuse it with a special vdev or SLOG.

## Datasets declared for applications

| Dataset path | Application purpose | Share type | Compression | Destruction safeguard |
|---|---|---|---|---|
| apps/immich-postgres | Immich PostgreSQL data | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/immich-redis | Immich Valkey data | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/immich-machine-learning | Immich ML cache | APPS | LZ4 | prevent_destroy; force_destroy false |
| bulk/immich-library | Immich media library | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/home-assistant | Home Assistant configuration | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/qbittorrent-config | qBittorrent configuration | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/jellyfin-config | Jellyfin configuration | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/jellyfin-cache | Jellyfin cache | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/stremio-jellyfin-config | Stremio add-on configuration | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/adguard-home | AdGuard Home configuration | APPS | LZ4 | prevent_destroy; force_destroy false |
| apps/caddy | Caddy configuration and data | APPS | LZ4 | prevent_destroy; force_destroy false |
| bulk/torrents | qBittorrent downloads | APPS | LZ4 | prevent_destroy; force_destroy false |

The 2026-12-13 full read-only refresh read these managed dataset resources from TrueNAS. It does not confirm application-level health, data contents, quotas, reservations, or backup coverage. Confirm mount paths and ownership when reviewing app-specific changes; see [applications](05-applications.md).

## SMB file shares

Terraform manages a separate `bulk/files` dataset for the `files` SMB share. The dedicated `nasfiles` SMB account owns it and can read and write there. The `downloads` share points to the existing `bulk/torrents` dataset and is read-only at the share level, preserving qBittorrent's existing dataset ACL and UID/GID 568 ownership. These SMB resources were applied and the targeted 2026-12-13 refresh found no drift. See [SMB file access](12-smb-file-access.md) for Windows paths and persistent drive mappings.

## Storage policies and gaps

The repository does not document actual snapshot schedules, replication targets, backup copies, retention, SMART alerting, scrub schedules, quotas, or restore tests. No backup strategy should be inferred from the pool or dataset declarations.

## TODO

- [ ] Reconcile the pool topology and NVMe-name differences reported by the 2026-12-13 refresh against TrueNAS device serials.
- [ ] Record which pools and datasets were imported versus created; the current state does not preserve that history.
- [ ] Record dataset hierarchy, quotas/reservations, record sizes, ownership, and mount paths.
- [ ] Document snapshots, replication, off-host backups, retention, scrubs, and SMART monitoring.
- [ ] Test and document recovery of the media library, databases, and application configuration.
