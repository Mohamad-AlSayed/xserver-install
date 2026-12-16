#!/bin/bash
# xServer Proxmox node setup - https://github.com/Mohamad-AlSayed/xserver-install
#
#   curl -fsSL https://raw.githubusercontent.com/Mohamad-AlSayed/xserver-install/main/pve-node.sh | bash -s -- <install-code> <platform> [options]
#
# Downloads the node bundle from the xServer platform and runs it ONLY if its SHA-256 is in pvenode.sha256 here -
# a list kept outside the platform, like agents.sha256. Options (--copy-from HOST, --templates, --pool, --country,
# --dry-run) are passed on to the bundle's setup.sh.
set -euo pipefail
CODE="${1:-}"
BASE="${2:-}"
LIST="https://raw.githubusercontent.com/Mohamad-AlSayed/xserver-install/main/pvenode.sha256"
if [ "$(id -u)" != 0 ]; then echo "Please run as root."; exit 1; fi
if ! [[ "$CODE" =~ ^xse_[a-f0-9]{32}$ ]]; then echo "Give the install code from xServer > Cloud > Nodes > Add a Proxmox node."; exit 1; fi
if ! [[ "$BASE" =~ ^https://[A-Za-z0-9.-]+$ ]]; then echo "The platform address must be https://<name>."; exit 1; fi
shift 2
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
echo "Downloading the xServer node bundle..."
curl -fsSL "$BASE/dl/xserver-pvenode.tar.gz" -o "$T/b.tgz"
curl -fsSL "$LIST" -o "$T/list"
SUM=$(sha256sum "$T/b.tgz" | cut -d' ' -f1)
if ! grep -qE "^$SUM  xserver-pvenode.tar.gz( |$)" "$T/list"; then
  echo "STOP: this bundle ($SUM) is not a signed xServer release. Nothing was changed."
  exit 1
fi
echo "Checked: a signed xServer release ($(grep -E "^$SUM " "$T/list" | head -1 | awk '{print $3}'))."
mkdir -p "$T/x" && tar -xzf "$T/b.tgz" -C "$T/x"
bash "$T/x/setup.sh" "$CODE" "$BASE" "$@"
