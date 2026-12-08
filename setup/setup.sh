#!/usr/bin/env bash
# setup/setup.sh
# Single entry point for the Personal Agent Platform setup wizard.
# Orchestrates: preflight → authenticate → collect-secrets.
# Does not provision cloud resources. Never collects or prints secrets.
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
echo -e "${CYAN}Step 1/3: Running preflight checks...${NC}"
if ! bash "$repo_root/setup/preflight.sh"; then
    echo -e "${YELLOW}Preflight reported missing prerequisites. Resolve before continuing.${NC}"
    read -r -p "Continue anyway? (y/N): " cont
    if [[ "$cont" != "y" && "$cont" != "Y" ]]; then
        exit 1
    fi
fi

# 3. Authenticate OCI CLI
echo ""
echo -e "${CYAN}Step 2/3: OCI authentication...${NC}"
if ! bash "$repo_root/setup/authenticate.sh"; then
    echo -e "${YELLOW}Authentication failed. Complete manual setup first.${NC}"
    exit 1
fi

# 4. Collect secrets
echo ""
echo -e "${CYAN}Step 3/3: Collect secrets...${NC}"
if ! bash "$repo_root/setup/collect-secrets.sh"; then
    echo -e "${YELLOW}Secret collection failed.${NC}"
    exit 1
fi

# 5. Prompt for OCI home region (non-secret)
echo ""
read -r -p "Enter your OCI Home Region (e.g. ca-toronto-1) [leave blank to skip]: " region || true
if [[ -n "${region}" ]]; then
    echo -e "${GREEN}Recorded home region: $region${NC}"
    echo "Store this in your deployment notes; do not commit secrets."
fi

echo ""
echo -e "${GREEN}Setup wizard complete.${NC}"
echo -e "${CYAN}Next: Phase 3 — Terraform provisioning (requires human approval).${NC}"
echo "No cloud resources were created and no secrets were collected by this wizard."
