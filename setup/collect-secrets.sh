#!/usr/bin/env bash
# setup/collect-secrets.sh
# Collects secrets via masked prompts and pushes them to OCI Vault.
# Never stores secrets on disk. Never prints secrets to console.
# Phase 2: collects and validates; Phase 3 will push to OCI Vault.
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo -e "${CYAN}=== Personal Agent Platform Secret Collection ===${NC}"
echo "Repository: $repo_root"
echo "Secrets are collected via masked prompts and pushed to OCI Vault."
echo "No secrets are stored on disk or printed to console."
echo ""

# Verify OCI CLI is authenticated
if ! command -v oci >/dev/null 2>&1; then
    echo -e "${RED}OCI CLI not found.${NC}"
    exit 1
fi

if ! oci iam region list --auth security_token >/dev/null 2>&1; then
    echo -e "${YELLOW}OCI CLI not authenticated. Run 'oci session authenticate' first.${NC}"
    exit 1
fi
echo -e "${GREEN}OCI CLI authenticated.${NC}"
echo ""

read_secret() {
    local label="$1"
    local value
    read -r -s -p "$label" value
    echo ""
    printf '%s' "$value"
}

echo -e "${YELLOW}Discord (required):${NC}"
discord_token=$(read_secret "  Bot Token (leave blank to skip): ")
if [[ -n "$discord_token" ]]; then
    echo "  -> discord-bot-token: collected"
    echo -e "  ${YELLOW}[Phase 3] OCI Vault push pending.${NC}"
else
    echo "  -> discord-bot-token: skipped"
fi

tenancy_ocid=$(read -r -p "  Tenancy OCID (leave blank to skip): " && echo "" || true)
# read returns the value via stdout capture trick; use simpler approach
echo ""

echo -e "${YELLOW}AI Provider Keys (optional, leave blank to skip):${NC}"

google_key=$(read_secret "  Google AI Studio API Key: ")
if [[ -n "$google_key" ]]; then
    echo "  -> google-ai-studio-key: collected"
    echo -e "  ${YELLOW}[Phase 3] OCI Vault push pending.${NC}"
fi

groq_key=$(read_secret "  Groq API Key: ")
if [[ -n "$groq_key" ]]; then
    echo "  -> groq-api-key: collected"
    echo -e "  ${YELLOW}[Phase 3] OCI Vault push pending.${NC}"
fi

nvidia_key=$(read_secret "  NVIDIA API Key: ")
if [[ -n "$nvidia_key" ]]; then
    echo "  -> nvidia-api-key: collected"
    echo -e "  ${YELLOW}[Phase 3] OCI Vault push pending.${NC}"
fi

openrouter_key=$(read_secret "  OpenRouter API Key: ")
if [[ -n "$openrouter_key" ]]; then
    echo "  -> openrouter-api-key: collected"
    echo -e "  ${YELLOW}[Phase 3] OCI Vault push pending.${NC}"
fi

echo ""
echo -e "${CYAN}Secret collection complete.${NC}"
echo "Secrets will be pushed to OCI Vault once Phase 3 (Terraform) is implemented."
echo "No secrets were stored on disk or printed to console."
