# 07 — Operations

## Terraform workflow

From the repository root, use the launcher so it loads TF_VAR_* values from the ignored `.env`:

~~~powershell
.\scripts\terraform.ps1 init
.\scripts\terraform.ps1 fmt -recursive
.\scripts\terraform.ps1 validate
.\scripts\terraform.ps1 plan
~~~

Review the live inventory and Terraform state before any apply. The 2026-12-13 full read-only refresh found the differences listed in the status board below; do not apply a full plan until they are reconciled. Import resources only when they exist outside the intended Terraform state. See the [Terraform safeguards](../terraform/README.md).

The repository's scripts/validate.ps1 runs Terraform formatting, backend-free initialization, and validation. Its formatting step may rewrite Terraform files. GitHub Actions runs terraform fmt -check -recursive, terraform init -backend=false, and terraform validate for changes under terraform/. CI does not authenticate to or test the TrueNAS host.

## Status board — 2026-12-13

### Completed

- The main TrueNAS state and separate AdGuard state are present. The main state tracks the pool, dataset, service, network, app, and SMB resources; the AdGuard state tracks the DNS settings, filter, and rewrites.
- SMB shares are applied. The targeted refresh found no share drift, the workstation can reach TCP 445, and File Explorer shows persistent `X:` (`files`) and `Y:` (`downloads`) mappings.
- LAN DNS and the Caddy routes have recorded checks: route responses on 2026-11-25 and DNS/updater checks on 2026-12-12.

### In progress

- **Pool topology:** The full refresh reported device-name/order differences for `bulk` and `apps`, including NVMe names. Match these against the physical serial numbers and live TrueNAS topology before planning any pool update.
- **qBittorrent app:** The refresh reported a change to the sensitive Compose configuration and `upgrade_available = true`. The provider hides the Compose diff. Review the current app configuration and desired update before applying.
- **SSH service:** TrueNAS currently reports SSH enabled and running, while `terraform/services.tf` declares it disabled and stopped. Decide which state is intended, then reconcile the declaration and host.
- **Application setup:** Verify the Gluetun kill-switch, Home Assistant trusted proxy, Jellyfin library, and Stremio add-on setup. TrueNAS's app `running` flag is not an application health check.
- **Operations:** Complete hardware inventory, ZFS snapshots/replication, off-host backups, and tested restore procedures.
- **Security and remote access:** Resolve TLS/UPS credential defaults and state protection. Tailscale is prepared but not installed.

The refresh was read-only and did not update Terraform state or change the NAS. Review a new full plan after resolving the drift; apply only the changes that have been checked.

## State backup helper

scripts/backup-state.ps1 copies a local terraform/terraform.tfstate file, if present, to a timestamped file under the user's profile by default. It warns that state may contain secrets and advises encryption.

This helper is not an encrypted, off-host, application-consistent, or tested recovery system. It does not establish that the active Terraform state is local or that the copied file is current. State files and copies must be protected as sensitive data.

## Git workflow

~~~powershell
git status
git add .
git commit -m "Describe your changes"
git push
~~~

Do not stage local credential files or Terraform state.

## Maintenance and recovery procedures still needed

- [ ] Define and test TrueNAS configuration backup and restore.
- [ ] Define encrypted, off-host Terraform state backup, retention, and restore.
- [ ] Document ZFS snapshots, replication, restore, and disaster recovery.
- [ ] Document disk fault, replacement, resilver, pool expansion, and scrub procedures.
- [ ] Document Immich database/media and Home Assistant configuration backup and restore.
- [ ] Document TrueNAS and application upgrades, rollback, and maintenance windows.
- [ ] Record recovery dependencies, access requirements, and recovery test results.

## Live operational inventory still needed

Record actual TrueNAS version, pool/dataset state, service state, application health, backup freshness, and last successful recovery test. Repository declarations are not a substitute for this inventory.

## Remote access

Tailscale is prepared but not installed. Follow the [Tailscale setup and rollback guide](11-tailscale-remote-access.md) only after confirming the TrueNAS release and tailnet policy. Preserve local GUI and DNS recovery paths while installing, and do not enable an exit node or change global DNS as part of the initial setup.
