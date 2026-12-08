# setup/setup.ps1
# Single entry point for the Personal Agent Platform setup wizard.
# Orchestrates: preflight -> authenticate -> collect-secrets.
# Does not provision cloud resources. Never collects or prints secrets.

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot

Write-Host "=== Personal Agent Platform Setup Wizard ===" -ForegroundColor Cyan
Write-Host ("Repository: {0}" -f $repoRoot)
Write-Host ""

# 1. Verify repo layout
Write-Host "Verifying repo layout..." -ForegroundColor Cyan
$required = @("AGENTS.md", "README.md", ".gitignore", "VERSION", "setup\preflight.ps1")
$missing = $false
foreach ($f in $required) {
    $p = Join-Path $repoRoot $f
    if (-not (Test-Path $p)) {
        Write-Host ("Missing required file: {0}" -f $f) -ForegroundColor Red
        $missing = $true
    }
}
if ($missing) { exit 1 }
Write-Host "Repository layout OK." -ForegroundColor Green

# 2. Run preflight
Write-Host ""
Write-Host "Step 1/3: Running preflight checks..." -ForegroundColor Cyan
& (Join-Path $repoRoot "setup\preflight.ps1")
if ($LASTEXITCODE -ne 0) {
    Write-Host "Preflight reported missing prerequisites." -ForegroundColor Yellow
    $cont = Read-Host "Continue anyway? (y/N)"
    if ($cont -ne "y" -and $cont -ne "Y") { exit 1 }
}

# 3. Authenticate OCI CLI
Write-Host ""
Write-Host "Step 2/3: OCI authentication..." -ForegroundColor Cyan
& (Join-Path $repoRoot "setup\authenticate.ps1")
if ($LASTEXITCODE -ne 0) {
    Write-Host "Authentication failed. Complete manual setup first." -ForegroundColor Yellow
    exit 1
}

# 4. Collect secrets
Write-Host ""
Write-Host "Step 3/3: Collect secrets..." -ForegroundColor Cyan
& (Join-Path $repoRoot "setup\collect-secrets.ps1")
if ($LASTEXITCODE -ne 0) {
    Write-Host "Secret collection failed." -ForegroundColor Yellow
    exit 1
}

# 5. Prompt for OCI home region (non-secret)
Write-Host ""
$region = Read-Host "Enter your OCI Home Region (e.g. ca-toronto-1) [leave blank to skip]"
if ($region) {
    Write-Host ("Recorded home region: {0}" -f $region) -ForegroundColor Green
    Write-Host "Store this in your deployment notes; do not commit secrets." -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "Setup wizard complete." -ForegroundColor Green
Write-Host "Next: Phase 3 - Terraform provisioning (requires human approval)." -ForegroundColor Cyan
Write-Host "No cloud resources were created and no secrets were collected by this wizard." -ForegroundColor DarkGray
