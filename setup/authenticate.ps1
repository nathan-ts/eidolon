# setup/authenticate.ps1
# Guided authentication wizard for OCI CLI and related services.
# Collects credentials via masked prompts and pushes them to OCI Vault.
# Never stores secrets on disk. Never collects secrets in chat.

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot

Write-Host "=== Personal Agent Platform Authentication Wizard ===" -ForegroundColor Cyan
Write-Host ("Repository: {0}" -f $repoRoot)
Write-Host ""

# 1. Verify OCI CLI is installed and authenticated
Write-Host "Verifying OCI CLI authentication..." -ForegroundColor Cyan
if (-not (Get-Command "oci" -ErrorAction SilentlyContinue)) {
    Write-Host "OCI CLI not found. Install it first." -ForegroundColor Red
    exit 1
}

try {
    $null = oci iam region list --auth security_token 2>&1
    Write-Host "OCI CLI authenticated." -ForegroundColor Green
} catch {
    Write-Host "OCI CLI not authenticated. Run 'oci session authenticate' first." -ForegroundColor Yellow
    exit 1
}
Write-Host ""

# 2. Collect secrets via masked prompts and push to OCI Vault
Write-Host "Collecting secrets for OCI Vault..." -ForegroundColor Cyan
Write-Host "Secrets are pushed directly to OCI Vault. They are never stored on disk."
Write-Host ""

# Discord Bot Token
$discordToken = Read-Host "Discord Bot Token (leave blank to skip)" -AsSecureString
$discordPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($discordToken))
if ($discordPlain) {
    Write-Host "  -> Pushing discord-bot-token to OCI Vault..." -ForegroundColor DarkGray
    # oci vault secret create-base64 ... (placeholder for Phase 3)
    Write-Host "  [Phase 3] OCI Vault push not yet implemented." -ForegroundColor Yellow
}

# OCI Tenancy OCID
$tenancyOcid = Read-Host "OCI Tenancy OCID (leave blank to skip)"
if ($tenancyOcid) {
    Write-Host "  -> Recorded tenancy OCID (store in deployment notes, not in Vault)."
}

# OCI User OCID
$userOcid = Read-Host "OCI User OCID (leave blank to skip)"
if ($userOcid) {
    Write-Host "  -> Recorded user OCID (store in deployment notes, not in Vault)."
}

Write-Host ""
Write-Host "Authentication wizard complete." -ForegroundColor Cyan
Write-Host "Secrets will be pushed to OCI Vault once Phase 3 (Terraform + cloud-init) is implemented."
Write-Host "No secrets were stored on disk." -ForegroundColor DarkGray
