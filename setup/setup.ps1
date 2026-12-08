# setup/setup.ps1
# Guided first-run wizard skeleton (Windows PowerShell 5.1+).
# Does not provision cloud resources or collect secrets; validates environment and outlines next steps.

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot

Write-Host "=== Personal Agent Platform Setup Wizard ===" -ForegroundColor Cyan
Write-Host ("Repository: {0}" -f $repoRoot)
Write-Host ""

# 1. Verify repo layout
$required = @("AGENTS.md", "tech-specs.md", "README.md", ".gitignore", "VERSION", "setup\preflight.ps1")
foreach ($f in $required) {
    $p = Join-Path $repoRoot $f
    if (-not (Test-Path $p)) {
        Write-Host ("Missing required file: {0}" -f $f) -ForegroundColor Red
        exit 1
    }
}
Write-Host "Repository layout OK." -ForegroundColor Green

# 2. Run preflight
Write-Host ""
Write-Host "Running preflight checks..." -ForegroundColor Cyan
& (Join-Path $repoRoot "setup\preflight.ps1")
if ($LASTEXITCODE -ne 0) {
    Write-Host "Preflight reported missing prerequisites. Resolve before continuing." -ForegroundColor Yellow
}

# 3. Prompt for OCI home region (non-secret)
Write-Host ""
$region = Read-Host "Enter your OCI Home Region (e.g. ca-toronto-1) [leave blank to skip]"
if ($region) {
    Write-Host ("Recorded home region: {0}" -f $region) -ForegroundColor Green
    Write-Host "Store this in your deployment notes; do not commit secrets." -ForegroundColor DarkGray
}

# 4. Manual steps reminder
Write-Host ""
Write-Host "Manual steps required before provisioning:" -ForegroundColor Yellow
Write-Host "  - OCI account + home region selection (docs/service-signups.md #1)"
Write-Host "  - GitHub repo + deploy key/PAT (docs/service-signups.md #2)"
Write-Host "  - Discord bot application + token (docs/service-signups.md #3)"
Write-Host "  - Tailscale tailnet + auth key (docs/service-signups.md #4)"
Write-Host "  - Bitwarden recovery vault (docs/service-signups.md #5)"
Write-Host ""
Write-Host "Next: run setup\authenticate.ps1 after manual accounts are ready." -ForegroundColor Cyan
Write-Host "No cloud resources were created and no secrets were collected by this wizard." -ForegroundColor DarkGray
