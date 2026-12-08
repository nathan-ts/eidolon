# infrastructure/terraform/plan.ps1
# Runs terraform plan, saves binary plan + timestamped text output to plans/.
# Usage: .\plan.ps1

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

$plansDir = Join-Path $scriptDir "plans"
if (-not (Test-Path $plansDir)) { New-Item -ItemType Directory -Path $plansDir | Out-Null }

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$planFile = Join-Path $plansDir "plan-$timestamp.tfplan"
$textFile = Join-Path $plansDir "plan-$timestamp.txt"

Write-Host "=== Terraform Plan ===" -ForegroundColor Cyan
Write-Host "Timestamp: $timestamp"
Write-Host ""

# Run plan and save binary
terraform plan -out=$planFile

# Generate human-readable text
terraform show $planFile | Out-File -FilePath $textFile -Encoding utf8

Write-Host ""
Write-Host "Saved:" -ForegroundColor Green
Write-Host "  Binary: $planFile"
Write-Host "  Text:   $textFile"
Write-Host ""
Write-Host "To apply: terraform apply $planFile"
Write-Host "To commit: git add $textFile; git commit -m 'Terraform plan $timestamp'"
Write-Host ""
Write-Host "=== Apply ===" -ForegroundColor Cyan
terraform apply $planFile
