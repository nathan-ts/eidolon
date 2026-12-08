#!/usr/bin/env bash
# setup/authenticate.sh
# Guided authentication wizard for OCI CLI and related services.
# Collects credentials via masked prompts and pushes them to OCI Vault.
# Never stores secrets on disk. Never collects secrets in chat.
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo -e "${CYAN}=== Personal Agent Platform Authentication Wizard ===${NC}"
echo "Repository: $repo_root"
echo ""

# 1. Verify OCI CLI is installed and authenticated
echo "Verifying OCI CLI authentication..."
if ! command -v oci >/dev/null 2>&1; then
    echo -e "${RED}OCI CLI not found. Install it first: https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm${NC}"
    exit 1
fi

if ! oci iam region list --auth security_token >/dev/null 2>&1; then
    echo -e "${YELLOW}OCI CLI not authenticated. Run 'oci session authenticate' first.${NC}"
    exit 1
fi
echo -e "${GREEN}OCI CLI authenticated.${NC}"
echo ""

# 2. Collect secrets via masked prompts and push to OCI Vault
echo -e "${CYAN}Collecting secrets for OCI Vault...${NC}"
echo "Secrets are pushed directly to OCI Vault. They are never stored on disk."
echo ""

# Discord Bot Token
read -r -s -p "Discord Bot Token (leave blank to skip): " discord_token
echo ""
if [[ -n "$discord_token" ]]; then
    echo "  → Pushing discord-bot-token to OCI Vault..."
    # oci vault secret create-base64 ... (placeholder for Phase 3)
    echo -e "  ${YELLOW}[Phase 3] OCI Vault push not yet implemented.${NC}"
fi

# OCI Tenancy OCID
read -r -p "OCI Tenancy OCID (leave blank to skip): " tenancy_ocid
if [[ -n "$tenancy_ocid" ]]; then
    echo "  → Recorded tenancy OCID (store in deployment notes, not in Vault)."
fi

# OCI User OCID
read -r -p "OCI User OCID (leave blank to skip): " user_ocid
if [[ -n "$user_ocid" ]]; then
    echo "  → Recorded user OCID (store in deployment notes, not in Vault)."
fi

echo ""
echo -e "${CYAN}Authentication wizard complete.${NC}"
echo "Secrets will be pushed to OCI Vault once Phase 3 (Terraform + cloud-init) is implemented."
echo "No secrets were stored on disk."
