<#
.SYNOPSIS
    Export mail flow rules from Exchange Online.

.DESCRIPTION
    This script exports all transport rules (mail flow rules) from Exchange Online
    for documentation, audit, or migration purposes.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Export-MailFlowRules.ps1 -OutputPath "C:\Reports\MailFlow_Rules.json"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\MailFlow_Rules.json"
)

#Requires -Modules ExchangeOnlineManagement

Write-Host "📧 Exchange Online Mail Flow Rules Export" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

# Connect to Exchange Online
Write-Host "Connecting to Exchange Online..." -ForegroundColor Yellow
try {
    Connect-ExchangeOnline -ShowBanner:$false
    Write-Host "✅ Connected to Exchange Online" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get all transport rules
Write-Host "`nFetching transport rules..." -ForegroundColor Yellow
$rules = Get-TransportRule -ResultSize Unlimited

$results = @()
foreach ($rule in $rules) {
    $results += [PSCustomObject]@{
        Name = $rule.Name
        State = $rule.State
        Priority = $rule.Priority
        Description = $rule.Description
        Condition = $rule.Condition
        Actions = $rule.Actions
        Exceptions = $rule.Exceptions
       comments = $rule.Comments
        CreatedBy = $rule.CreatedBy
        ModifiedBy = $rule.ModifiedBy
        CreatedTimestamp = $rule.CreatedTimestamp
        LastModifiedTimestamp = $rule.LastModifiedTimestamp
    }
}

# Export to JSON
$results | ConvertTo-Json -Depth 10 | Out-File -FilePath $OutputPath
Write-Host "`n✅ Rules exported to: $OutputPath" -ForegroundColor Green

# Summary
$enabledRules = ($results | Where-Object { $_.State -eq "Enabled" }).Count
$disabledRules = ($results | Where-Object { $_.State -eq "Disabled" }).Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Rules: $($results.Count)" -ForegroundColor White
Write-Host "  Enabled: $enabledRules" -ForegroundColor Green
Write-Host "  Disabled: $disabledRules" -ForegroundColor Red

# Disconnect
Disconnect-ExchangeOnline -Confirm:$false
Write-Host "`n✅ Export complete!" -ForegroundColor Green
