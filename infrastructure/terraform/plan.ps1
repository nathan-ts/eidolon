# infrastructure/terraform/plan.ps1
# Runs terraform plan, saves binary plan + timestamped text output.
# Usage: .\plan.ps1

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $scriptDir

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$planFile = "plan-$timestamp.tfplan"
$textFile = "plan-$timestamp.txt"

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
Write-Host "To commit: git add $planFile $textFile; git commit -m 'Terraform plan $timestamp'"
