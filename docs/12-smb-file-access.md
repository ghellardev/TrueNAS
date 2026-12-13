# 12 — SMB file access

## Shares

TrueNAS SMB is enabled on the home LAN. Terraform manages two shares:

| Share | TrueNAS path | Access | Windows path |
|---|---|---|---|
| `files` | `/mnt/bulk/files` (`bulk/files`) | Read/write for `nasfiles` | `\\192.168.0.174\files` |
| `downloads` | `/mnt/bulk/torrents` (`bulk/torrents`) | Read-only over SMB | `\\192.168.0.174\downloads` |

The dedicated `nasfiles` account has SMB authentication enabled and no SSH password login or interactive shell. Its password is supplied through `TF_VAR_smb_user_password` in the ignored root `.env`; do not commit or document the password. Guest access is disabled.

The downloads share is read-only at the SMB share level. qBittorrent continues to own the download files as UID/GID 568; use the qBittorrent Web UI to manage active torrents. Windows can browse and copy downloads without changing or deleting them.

## Windows drive mappings

The Windows workstation has persistent drive mappings:

| Drive | Share | Use |
|---|---|---|
| `X:` | `\\192.168.0.174\files` | Personal read/write files |
| `Y:` | `\\192.168.0.174\downloads` | Browse and copy downloads |

Windows stores persistent mapped drives for the signed-in user and reconnects them at sign-in. These client mappings are configured on the workstation and are not managed by Terraform. If Windows requests credentials, use the `nasfiles` account and choose to remember them.

## Network boundary

Use SMB from the home LAN. Do not forward TCP 445 from the internet. Tailscale remote access is not installed; remote SMB access is not currently configured. The NAS management address is `192.168.0.174`, so update the Windows mappings if that address changes.

## Terraform resources

`terraform/shares.tf` declares the SMB account, the protected `bulk/files` dataset and ACL, and both shares. The personal dataset and its ACL use `prevent_destroy`; the downloads share references the existing qBittorrent dataset and does not change its ACL. The sensitive account password is write-only in the provider and remains in the ignored `.env` file.
