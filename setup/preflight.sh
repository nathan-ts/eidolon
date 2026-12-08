#!/usr/bin/env bash
# setup/preflight.sh
# Unix (WSL/Linux/macOS) port of setup/preflight.ps1
# Validates required tools exist before setup runs; flags required manual setup.
# Never installs anything without consent. Never collects or prints secrets.
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

write_status() {
    local label="$1"
    local ok="$2"
    local detail="${3:-}"
    if [[ "$ok" == "true" ]]; then
        printf '%b[%s]%b %s %b%s\n' "$GREEN" "OK" "$NC" "$label" "$NC" "$detail"
    else
        printf '%b[%s]%b %s %b%s\n' "$RED" "MISSING" "$NC" "$label" "$NC" "$detail"
    fi
}

write_manual() {
    local label="$1"
    local detail="${2:-}"
    printf '%b[MANUAL]%b %s %b%s\n' "$YELLOW" "$NC" "$label" "$NC" "$detail"
}

echo -e "${CYAN}=== Personal Agent Platform Preflight ===${NC}"
echo "Bash version: ${BASH_VERSION}"
echo "OS: ${OSTYPE:-$(uname -s)}"
echo ""

all_ok=true

# Bash version check
if [[ "${BASH_VERSINFO[0]}" -ge 4 ]]; then
    write_status "Bash 4+" "true" "(current ${BASH_VERSION})"
else
    write_status "Bash 4+" "false" "(current ${BASH_VERSION})"
    all_ok=false
fi

# Detect WSL (WSL1 or WSL2)
is_wsl=false
if grep -qi microsoft /proc/version 2>/dev/null || [[ "$(uname -r)" == *microsoft* ]] || [[ "$(uname -r)" == *WSL* ]]; then
    is_wsl=true
fi

# Required CLI tools
tools=(
    "Terraform:terraform:https://developer.hashicorp.com/terraform/downloads"
    "OCI CLI:oci:https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm"
    "age:age:https://github.com/FiloSottile/age#installation"
    "Restic:restic:https://restic.readthedocs.io/en/latest/020_installation.html"
)

for entry in "${tools[@]}"; do
    IFS=':' read -r name id url <<< "$entry"
    if command -v "$id" >/dev/null 2>&1; then
        write_status "$name" "true"
    else
        write_status "$name" "false"
        echo "  Install: $url"
        all_ok=false
    fi
done

# Tailscale: on WSL, Windows Tailscale provides the connection
if [[ "$is_wsl" == "true" ]]; then
    echo -e "${CYAN}[INFO]${NC} WSL detected — Tailscale runs on the Windows host, not inside WSL."
    echo "  WSL1 shares Windows's network stack, so tailnet services are already reachable."
    echo "  Install Tailscale on Windows: https://tailscale.com/download/windows"
    echo "  Then run 'tailscale status' in PowerShell to verify enrollment."
else
    if command -v tailscale >/dev/null 2>&1; then
        write_status "Tailscale" "true"
    else
        write_status "Tailscale" "false"
        echo "  Install: https://tailscale.com/download/windows"
        all_ok=false
    fi
fi

# Optional tools
if command -v docker >/dev/null 2>&1; then
    write_status "Docker (optional, local dev)" "true"
else
    write_status "Docker (optional, local dev)" "false"
    echo "  Optional for WSL dev; required on OCI VM only."
fi

if command -v python3 >/dev/null 2>&1; then
    write_status "Python 3.12+ (optional)" "true"
else
    write_status "Python 3.12+ (optional)" "false"
    echo "  Optional for WSL; required on OCI VM only."
fi

# Repo layout
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
required_files=(AGENTS.md README.md .gitignore VERSION setup/setup.ps1)
for f in "${required_files[@]}"; do
    path="$repo_root/$f"
    if [[ -e "$path" ]]; then
        write_status "Repo file: $f" "true"
    else
        write_status "Repo file: $f" "false"
        all_ok=false
    fi
done

# Required manual setup flags (cannot be fully scripted)
echo ""
echo -e "${YELLOW}Required manual setup (account owner steps):${NC}"

test_discord_bot_setup() {
    read -r -p "Have you completed Discord bot setup? (y/N): " response
    [[ "$response" == "y" || "$response" == "Y" ]]
}
    if ! command -v oci >/dev/null 2>&1; then return 1; fi
    if [[ -f "${HOME}/.oci/config" ]]; then return 0; fi
    return 1
}

test_tailscale_enrolled() {
    if ! command -v tailscale >/dev/null 2>&1; then return 1; fi
    if tailscale status 2>&1 | grep -Eqi "active|running"; then return 0; fi
    return 1
}

manual_checks=(
    "OCI account + home region selected and OCI CLI authenticated|test_oci_auth|Run \`oci session authenticate\`"
    "Discord bot application created, bot added to private server, bot token saved locally|test_discord_bot_setup|Create bot at https://discord.com/developers/applications"
)

# Only check Tailscale enrollment if not in WSL (Windows Tailscale handles it)
if [[ "$is_wsl" != "true" ]]; then
    manual_checks+=("Tailscale tailnet created; Windows PC and Android phone enrolled|test_tailscale_enrolled|Run \`tailscale up\` on each device")
fi

manual_missing=0
for entry in "${manual_checks[@]}"; do
    IFS='|' read -r label fn hint <<< "$entry"
    if "$fn"; then
        write_status "$label" "true"
    else
        write_status "$label" "false" "- $hint"
        manual_missing=$((manual_missing + 1))
    fi
done

if [[ "$manual_missing" -gt 0 ]]; then
    all_ok=false
fi

echo ""
if [[ "$all_ok" == "true" ]]; then
    echo -e "${GREEN}Preflight: all required prerequisites present.${NC}"
    if [[ "$manual_missing" -gt 0 ]]; then
        echo -e "${YELLOW}Complete the manual setup items above before running setup.sh.${NC}"
    fi
    exit 0
else
    echo -e "${YELLOW}Preflight: required prerequisites missing. See above.${NC}"
    echo -e "${YELLOW}Install missing tools, then complete manual setup items, then run setup.sh.${NC}"
    exit 1
fi
