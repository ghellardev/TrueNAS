# TrueNAS Infrastructure

Infrastructure as Code project for documenting and managing a self-hosted TrueNAS SCALE environment.

## Environment

| Component | Declared details |
|---|---|
| Host | HP EliteDesk 800 G5 Tower |
| Operating system | TrueNAS SCALE |
| Management workstation | Windows |
| Infrastructure as code | Terraform with the TrueNAS provider |
| Version control and automation | GitHub |
| Applications defined in Terraform | Immich, Home Assistant, Jellyfin, Stremio-Jellyfin add-on, qBittorrent behind Gluetun, AdGuard Home, Caddy, and DuckDNS updater |
| Storage | HDD, SATA SSD, and NVMe are mentioned in the project; exact inventory is incomplete |

Hardware and configuration details below are derived from repository files. The DNS and Caddy service prefixes were tested from the Windows workstation on 2026-11-25. SMB shares are configured and mapped on the Windows workstation. Tailscale is documented as a proposed setup and is not installed yet. See the [architecture](docs/01-architecture.md), [hardware](docs/02-hardware.md), [networking](docs/03-networking.md), [storage](docs/04-storage-design.md), [SMB file access](docs/12-smb-file-access.md), [applications](docs/05-applications.md), [security](docs/06-security.md), [operations](docs/07-operations.md), [torrent VPN](docs/08-torrenting.md), [AdGuard and reverse proxy](docs/09-adguard-and-reverse-proxy.md), [Jellyfin with Stremio](docs/10-jellyfin-and-stremio.md), and [Tailscale remote access](docs/11-tailscale-remote-access.md) guides.

## Project objectives

- Document the host, storage, network, applications, and operating procedures.
- Inventory TrueNAS resources through Terraform data sources.
- Manage supported TrueNAS resources only after verifying the live system and importing existing resources where appropriate.
- Keep configuration and decisions in Git while protecting credentials and Terraform state.
- Establish repeatable validation, backup, and recovery procedures.

## Repository structure

- docs/ — infrastructure and operations documentation.
- terraform/ — TrueNAS infrastructure and an isolated AdGuard API configuration.
- scripts/ — PowerShell validation and local Terraform state backup helpers.
- .github/ — GitHub Actions workflow for Terraform checks.

## Current project status

Status snapshot: 2026-12-13. Terraform manages the deployed TrueNAS resources and a separate AdGuard configuration. A declaration or `running = true` state value does not by itself prove application health. The most recent full read-only refresh found several differences that must be reconciled before a normal full apply.

### Present in the repository

- TrueNAS provider configuration and locked provider dependencies.
- Inventory queries for system, network, Docker, service, and service-configuration information.
- Terraform declarations for the bulk and applications pools, application datasets, services, Immich, and Home Assistant.
- A dedicated SMB login, writable `files` share, and read-only `downloads` share, with persistent Windows drive mappings documented.
- Terraform declarations for Jellyfin indexing the qBittorrent download dataset read-only, the standalone Stremio-Jellyfin add-on, and Caddy routes.
- PowerShell validation and local state backup scripts.
- GitHub Actions formatting, initialization, and validation checks for Terraform changes.

### Completed and verified

- SMB account and `files`/read-only `downloads` shares are applied. The Windows workstation shows persistent `X:` and `Y:` mappings; a targeted refresh reported no share drift.
- AdGuard DNS, Caddy routes, and the DuckDNS updater have documented checks. The latest DNS and updater checks were recorded on 2026-12-12.
- Main Terraform state tracks pool, dataset, service, network, app, and SMB resources. The separate AdGuard state tracks its DNS settings, filter, and local rewrites.

### In progress

- Reconcile the pool device-name/order differences reported by the 2026-12-13 read-only refresh against the physical disk serials and TrueNAS topology.
- Review the qBittorrent/Gluetun Compose drift and newly available app upgrade reported by that refresh.
- Reconcile SSH: TrueNAS reports it enabled and running, while `terraform/services.tf` declares it disabled and stopped.
- Finish application-level checks: the Gluetun kill-switch, Home Assistant trusted-proxy settings, Jellyfin library setup, and Stremio add-on setup are not recorded as complete.
- Complete hardware inventory, snapshots/replication, off-host backups, and restore tests.
- Resolve the insecure TLS default, committed UPS password default, API-account review, and Terraform state protection follow-ups.
- Tailscale remote access remains prepared but not installed.

## Change workflow

1. Review the status board and relevant guide in `docs/`.
2. Keep credentials in the ignored local `.env`; do not commit them.
3. Use the repository launcher to format, validate, and produce a plan.
4. Reconcile the known pool, torrent-app, and SSH differences before applying a full plan.
5. Review every proposed change and confirm recovery arrangements before apply.

See [Terraform workflow and safeguards](terraform/README.md) and [operations](docs/07-operations.md).

## Security

Never commit API keys, passwords, private keys, Terraform state, or other sensitive files. Terraform's sensitive marker does not encrypt state. The TLS verification and UPS credential defaults still need review before the next apply; see [security](docs/06-security.md).

## Checks

The GitHub Actions workflow runs Terraform formatting checks, backend-free initialization, and validation for Terraform changes. These checks do not connect to the TrueNAS server or prove that an apply is safe.
