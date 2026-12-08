# setup/preflight.ps1
# Windows PowerShell 5.1+ compatible preflight checker for the personal agent platform.
# Validates required tools exist before setup runs; flags required manual setup.
# Never installs anything without consent. Never collects or prints secrets.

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

function Write-Manual {
    param([string]$Label, [string]$Detail = "")
    Write-Host ("[MANUAL] {0} {1}" -f $Label, $Detail) -ForegroundColor Yellow
}

Write-Host "=== Personal Agent Platform Preflight ===" -ForegroundColor Cyan
Write-Host ("PowerShell version: {0}" -f $PSVersionTable.PSVersion.ToString())
Write-Host ("OS: {0}" -f $env:OS)
Write-Host ""

$allOk = $true

# PowerShell version
$psOk = ($PSVersionTable.PSVersion.Major -ge 5)
Write-Status "PowerShell 5.1+" $psOk ("(current {0})" -f $PSVersionTable.PSVersion.ToString())
if (-not $psOk) { $allOk = $false }

# Required CLI tools
$tools = @(
    @{ Name = "Git"; Id = "git"; InstallUrl = "https://git-scm.com/download/win" },
    @{ Name = "Terraform"; Id = "terraform"; InstallUrl = "https://developer.hashicorp.com/terraform/downloads" },
    @{ Name = "OCI CLI"; Id = "oci"; InstallUrl = "https://docs.oracle.com/en-us/iaas/Content/API/SDKDocs/cliinstall.htm" },
    @{ Name = "Tailscale"; Id = "tailscale"; InstallUrl = "https://tailscale.com/download/windows" },
    @{ Name = "age"; Id = "age"; InstallUrl = "https://github.com/FiloSottile/age#installation" },
    @{ Name = "Restic"; Id = "restic"; InstallUrl = "https://restic.readthedocs.io/en/latest/020_installation.html" }
)

foreach ($tool in $tools) {
    $ok = Test-CommandExists $tool.Id
    Write-Status $tool.Name $ok
    if (-not $ok) {
        $allOk = $false
        Write-Host "  Install: $($tool.InstallUrl)"
    }
}

# Optional tools
$dockerOk = Test-CommandExists "docker"
Write-Status "Docker (optional, local dev)" $dockerOk
if (-not $dockerOk) { Write-Host "  Optional for Windows dev; required on OCI VM only." }

$pythonOk = Test-CommandExists "python"
Write-Status "Python 3.12+ (optional)" $pythonOk
if (-not $pythonOk) { Write-Host "  Optional for Windows; required on OCI VM." }

# Repo layout
$repoRoot = Split-Path -Parent $PSScriptRoot
$requiredFiles = @("AGENTS.md", "README.md", ".gitignore", "VERSION", "setup\setup.ps1")
foreach ($f in $requiredFiles) {
    $path = Join-Path $repoRoot $f
    $exists = Test-Path $path
    Write-Status ("Repo file: {0}" -f $f) $exists
    if (-not $exists) { $allOk = $false }
}

# Required manual setup flags (cannot be fully scripted)
function Test-OCI-Auth {
    $oci = Get-Command "oci" -ErrorAction SilentlyContinue
    if (-not $oci) { return $false }
    return (Test-Path (Join-Path $env:USERPROFILE ".oci" "config"))
}
function Test-GitHub-Auth {
    if (-not (Get-Command "ssh" -ErrorAction SilentlyContinue)) { return $false }
    $out = & ssh -T -o BatchMode=yes -o ConnectTimeout=5 git@github.com 2>&1
    return ($out -match "successfully authenticated|Hi ")
}
function Test-Tailscale-Enrolled {
    if (-not (Get-Command "tailscale" -ErrorAction SilentlyContinue)) { return $false }
    $out = & tailscale status 2>&1
    return ($out -match "active|running")
}

Write-Host ""
Write-Host "Required manual setup (account owner steps):" -ForegroundColor Yellow
$manualChecks = @(
    @{ Label = "OCI account + home region selected and OCI CLI authenticated"; Check = { Test-OCI-Auth }; Hint = "Run `oci session authenticate`" },
    @{ Label = "GitHub private repository + deploy key or fine-grained PAT created"; Check = { Test-GitHub-Auth }; Hint = "Add deploy key or PAT to GitHub repo settings" },
    @{ Label = "Discord bot application created, bot added to private server, bot token saved locally"; Check = { $false }; Hint = "Create bot at https://discord.com/developers/applications" },
    @{ Label = "Tailscale tailnet created; Windows PC and Android phone enrolled"; Check = { Test-Tailscale-Enrolled }; Hint = "Run `tailscale up` on each device" },
    @{ Label = "Bitwarden recovery vault created (age private key + Restic passwords stored here)"; Check = { $false }; Hint = "Create vault at https://vault.bitwarden.com" }
)
$manualMissing = 0
foreach ($m in $manualChecks) {
    $ok = & $m.Check
    if ($ok) {
        Write-Status $m.Label $true
    } else {
        Write-Status $m.Label $false ("- " + $m.Hint)
        $manualMissing++
    }
}
if ($manualMissing -gt 0) { $allOk = $false }

Write-Host ""
if ($allOk) {
    Write-Host "Preflight: all required prerequisites present." -ForegroundColor Green
    if ($manualMissing -gt 0) {
        Write-Host "Complete the manual setup items above before running setup.ps1." -ForegroundColor Yellow
    }
    exit 0
} else {
    Write-Host "Preflight: required prerequisites missing. See above." -ForegroundColor Yellow
    Write-Host "Install missing tools, then complete manual setup items, then run setup.ps1." -ForegroundColor Yellow
    exit 1
}
