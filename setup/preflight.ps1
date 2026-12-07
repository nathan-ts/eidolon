# setup/preflight.ps1
# Windows PowerShell 5.1+ compatible preflight checker for the personal agent platform.
# Reports missing prerequisites and manual steps; never installs anything without consent.

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

function Test-CommandExists {
    param([string]$Name)
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    return ($null -ne $cmd)
}

function Write-Status {
    param([string]$Label, [bool]$Ok, [string]$Detail = "")
    $status = if ($Ok) { "OK" } else { "MISSING" }
    $color = if ($Ok) { "Green" } else { "Red" }
    Write-Host ("[{0}] {1} {2}" -f $status, $Label, $Detail) -ForegroundColor $color
}

Write-Host "=== Personal Agent Platform Preflight ===" -ForegroundColor Cyan
Write-Host ("PowerShell version: {0}" -f $PSVersionTable.PSVersion.ToString())
Write-Host ("OS: {0}" -f $env:OS)
Write-Host ""

$allOk = $true

# PowerShell version check
$psOk = ($PSVersionTable.PSVersion.Major -ge 5)
Write-Status "PowerShell 5.1+" $psOk ("(current {0})" -f $PSVersionTable.PSVersion.ToString())
if (-not $psOk) { $allOk = $false }

# Git
$gitOk = Test-CommandExists "git"
Write-Status "Git" $gitOk
if (-not $gitOk) { $allOk = $false; Write-Host "  Install: https://git-scm.com/download/win" }

# Terraform
$tfOk = Test-CommandExists "terraform"
Write-Status "Terraform" $tfOk
if (-not $tfOk) { $allOk = $false; Write-Host "  Install: https://developer.hashicorp.com/terraform/downloads" }

# OCI CLI
$ociOk = Test-CommandExists "oci"
Write-Status "OCI CLI" $ociOk
if (-not $ociOk) { $allOk = $false; Write-Host "  Install: https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm" }

# Tailscale
$tsOk = Test-CommandExists "tailscale"
Write-Status "Tailscale" $tsOk
if (-not $tsOk) { $allOk = $false; Write-Host "  Install: https://tailscale.com/download/windows" }

# Docker (optional on Windows for local dev)
$dockerOk = Test-CommandExists "docker"
Write-Status "Docker (optional, local dev)" $dockerOk
if (-not $dockerOk) { Write-Host "  Optional for Windows dev; required on OCI VM only." }

# Python (optional)
$pyOk = Test-CommandExists "python"
Write-Status "Python 3.12+ (optional)" $pyOk
if (-not $pyOk) { Write-Host "  Optional for Windows; required on OCI VM." }

# Repo layout check
$repoRoot = Split-Path -Parent $PSScriptRoot
$required = @("AGENTS.md", "tech-specs.md", "README.md", ".gitignore", "VERSION")
foreach ($f in $required) {
    $path = Join-Path $repoRoot $f
    $exists = Test-Path $path
    Write-Status ("Repo file: {0}" -f $f) $exists
    if (-not $exists) { $allOk = $false }
}

Write-Host ""
if ($allOk) {
    Write-Host "Preflight: all required prerequisites present." -ForegroundColor Green
    exit 0
} else {
    Write-Host "Preflight: one or more required items missing. See above." -ForegroundColor Yellow
    Write-Host "Manual account/service steps: see docs/service-signups.md" -ForegroundColor Yellow
    exit 1
}
