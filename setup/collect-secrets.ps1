# setup/collect-secrets.ps1
# Collects secrets via masked PowerShell prompts and pushes them to OCI Vault.
# Never stores secrets on disk. Never prints secrets to console.
# Phase 2: collects and validates; Phase 3 will push to OCI Vault.

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot

Write-Host "=== Personal Agent Platform Secret Collection ===" -ForegroundColor Cyan
Write-Host ("Repository: {0}" -f $repoRoot)
Write-Host "Secrets are collected via masked prompts and pushed to OCI Vault."
Write-Host "No secrets are stored on disk or printed to console."
Write-Host ""

# Verify OCI CLI is authenticated
if (-not (Get-Command "oci" -ErrorAction SilentlyContinue)) {
    Write-Host "OCI CLI not found." -ForegroundColor Red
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

# Secret collection helper
function Read-Secret {
    param([string]$Label)
    $secure = Read-Host $Label -AsSecureString
    return [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    )
}

# Discord Bot Token
Write-Host "Discord (required):" -ForegroundColor Yellow
$discordToken = Read-Secret "  Bot Token (leave blank to skip)"
if ($discordToken) {
    Write-Host "  -> discord-bot-token: collected" -ForegroundColor Green
    # oci vault secret update ... (Phase 3)
    Write-Host "  [Phase 3] OCI Vault push pending." -ForegroundColor DarkGray
} else {
    Write-Host "  -> discord-bot-token: skipped" -ForegroundColor DarkGray
}

# OCI Tenancy OCID (deployment note, not a secret)
$tenancyOcid = Read-Host "  Tenancy OCID (leave blank to skip)"
if ($tenancyOcid) {
    Write-Host "  -> tenancy-ocid: recorded (deployment note)" -ForegroundColor Green
}

# OCI User OCID (deployment note, not a secret)
$userOcid = Read-Host "  User OCID (leave blank to skip)"
if ($userOcid) {
    Write-Host "  -> user-ocid: recorded (deployment note)" -ForegroundColor Green
}

Write-Host ""
Write-Host "AI Provider Keys (optional, leave blank to skip):" -ForegroundColor Yellow

$googleKey = Read-Secret "  Google AI Studio API Key"
if ($googleKey) {
    Write-Host "  -> google-ai-studio-key: collected" -ForegroundColor Green
    Write-Host "  [Phase 3] OCI Vault push pending." -ForegroundColor DarkGray
}

$groqKey = Read-Secret "  Groq API Key"
if ($groqKey) {
    Write-Host "  -> groq-api-key: collected" -ForegroundColor Green
    Write-Host "  [Phase 3] OCI Vault push pending." -ForegroundColor DarkGray
}

$nvidiaKey = Read-Secret "  NVIDIA API Key"
if ($nvidiaKey) {
    Write-Host "  -> nvidia-api-key: collected" -ForegroundColor Green
    Write-Host "  [Phase 3] OCI Vault push pending." -ForegroundColor DarkGray
}

$openrouterKey = Read-Secret "  OpenRouter API Key"
if ($openrouterKey) {
    Write-Host "  -> openrouter-api-key: collected" -ForegroundColor Green
    Write-Host "  [Phase 3] OCI Vault push pending." -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "Secret collection complete." -ForegroundColor Cyan
Write-Host "Secrets will be pushed to OCI Vault once Phase 3 (Terraform) is implemented."
Write-Host "No secrets were stored on disk or printed to console." -ForegroundColor DarkGray
