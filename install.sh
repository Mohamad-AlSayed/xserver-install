#!/bin/bash
# xServer agent installer (Linux) - https://github.com/Mohamad-AlSayed/xserver-install
#
#   curl -fsSL https://raw.githubusercontent.com/Mohamad-AlSayed/xserver-install/main/install.sh | sudo bash -s -- <install-code>
#
# The agent is downloaded from the xServer platform, and runs ONLY if its SHA-256 is in agents.sha256 here —
# a list kept outside the platform, so a tampered download (or a compromised platform) can't install anything.
# Later updates are checked by the agent itself against the xServer signing key.
set -euo pipefail
CODE="${1:-}"
BASE="${2:-https://xserver.cv}"
LIST="https://raw.githubusercontent.com/Mohamad-AlSayed/xserver-install/main/agents.sha256"

if [ "$(id -u)" != 0 ]; then echo "Please run as root: curl ... | sudo bash -s -- <install-code>"; exit 1; fi
if ! [[ "$CODE" =~ ^xse_[a-f0-9]{32}$ ]]; then echo "Give the install code from xServer > Add server."; exit 1; fi
if ! [[ "$BASE" =~ ^https://[A-Za-z0-9.-]+$ ]]; then echo "The platform address must be https://<name>."; exit 1; fi
case "$(uname -m)" in
  x86_64|amd64) A=amd64 ;;
  aarch64|arm64) A=arm64 ;;
  *) echo "Unsupported CPU: $(uname -m)"; exit 1 ;;
esac
command -v sha256sum >/dev/null || { echo "sha256sum is missing (coreutils)."; exit 1; }

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
echo "Downloading xServer agent ($A)..."
curl -fsSL "$BASE/dl/xserver-agent-linux-$A" -o "$T/xserver-agent"
curl -fsSL "$LIST" -o "$T/agents.sha256"
SUM=$(sha256sum "$T/xserver-agent" | cut -d' ' -f1)
if ! grep -qE "^$SUM  xserver-agent-linux-$A( |$)" "$T/agents.sha256"; then
  echo "STOP: this agent ($SUM) is not a signed xServer release. Nothing was installed."
  exit 1
fi
echo "Checked: a signed xServer release ($(grep -E "^$SUM " "$T/agents.sha256" | head -1 | awk '{print $3}'))."
chmod +x "$T/xserver-agent"
"$T/xserver-agent" enroll "$BASE" "$CODE"
"$T/xserver-agent" install
echo
echo "Done. This server will appear in xServer in a few seconds."
