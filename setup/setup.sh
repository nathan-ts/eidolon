#!/usr/bin/env bash
# setup/setup.sh
# Guided first-run wizard skeleton for Unix (WSL/Linux/macOS).
# Does not provision cloud resources or collect secrets; validates environment and outlines next steps.
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo -e "${CYAN}=== Personal Agent Platform Setup Wizard ===${NC}"
echo "Repository: $repo_root"
echo ""

# 1. Verify repo layout
echo "Verifying repo layout..."
required=(AGENTS.md README.md .gitignore VERSION setup/preflight.sh)
missing=0
for f in "${required[@]}"; do
    p="$repo_root/$f"
    if [[ ! -e "$p" ]]; then
        echo -e "${RED}Missing required file: $f${NC}"
        missing=1
    fi
done
if [[ "$missing" -ne 0 ]]; then
    exit 1
fi
echo -e "${GREEN}Repository layout OK.${NC}"

# 2. Run preflight
echo ""
echo -e "${CYAN}Running preflight checks...${NC}"
if ! bash "$repo_root/setup/preflight.sh"; then
    echo -e "${YELLOW}Preflight reported missing prerequisites. Resolve before continuing.${NC}"
fi

# 3. Prompt for OCI home region (non-secret)
echo ""
read -r -p "Enter your OCI Home Region (e.g. ca-toronto-1) [leave blank to skip]: " region || true
if [[ -n "${region}" ]]; then
    echo -e "${GREEN}Recorded home region: $region${NC}"
    echo "Store this in your deployment notes; do not commit secrets."
fi

# 4. Manual steps reminder
echo ""
echo -e "${YELLOW}Manual steps required before provisioning:${NC}"
echo "  - OCI account + home region selection (docs/service-signups.md #1)"
echo "  - GitHub repo + deploy key/PAT (docs/service-signups.md #2)"
echo "  - Discord bot application + token (docs/service-signups.md #3)"
echo "  - Tailscale tailnet + auth key (docs/service-signups.md #4)"
echo "  - Bitwarden recovery vault (docs/service-signups.md #5)"
echo ""
echo -e "${CYAN}Next: run setup/authenticate.sh after manual accounts are ready.${NC}"
echo -e "${NC}No cloud resources were created and no secrets were collected by this wizard."
