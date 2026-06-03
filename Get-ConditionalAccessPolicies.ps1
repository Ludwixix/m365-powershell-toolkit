<#
.SYNOPSIS
    Export Conditional Access policies from Azure AD/Entra ID.

.DESCRIPTION
    This script exports all Conditional Access policies from your Azure AD tenant
    for documentation, audit, or migration purposes.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Get-ConditionalAccessPolicies.ps1 -OutputPath "C:\Reports\CA_Policies.json"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\ConditionalAccess_Policies.json",
    
    [Parameter(Mandatory=$false)]
    [string]$TenantId
)

#Requires -Modules Microsoft.Graph.Identity.SignMethods, Microsoft.Graph.Users

Write-Host "🔐 Conditional Access Policy Export" -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    if ($TenantId) {
        Connect-MgGraph -Scopes "Policy.Read.All","Application.Read.All" -TenantId $TenantId
    } else {
        Connect-MgGraph -Scopes "Policy.Read.All","Application.Read.All"
    }
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get all Conditional Access policies
Write-Host "`nFetching Conditional Access policies..." -ForegroundColor Yellow
try {
    $policies = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/v1.0/identity/conditionalAccess/policies" -OutputFilePath $null
    $policies = $policies.value
    Write-Host "✅ Found $($policies.Count) policies" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to fetch policies: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Export policies
$results = @()
foreach ($policy in $policies) {
    $results += [PSCustomObject]@{
        Id = $policy.id
        DisplayName = $policy.displayName
        State = $policy.state
        CreatedDateTime = $policy.createdDateTime
        ModifiedDateTime = $policy.modifiedDateTime
        Conditions = $policy.conditions
        GrantControls = $policy.grantControls
        SessionControls = $policy.sessionControls
    }
}

# Export to JSON
$results | ConvertTo-Json -Depth 10 | Out-File -FilePath $OutputPath
Write-Host "`n✅ Policies exported to: $OutputPath" -ForegroundColor Green

# Summary
$enabledPolicies = ($results | Where-Object { $_.State -eq "enabled" }).Count
$disabledPolicies = ($results | Where-Object { $_.State -eq "disabled" }).Count
$reportOnlyPolicies = ($results | Where-Object { $_.State -eq "enabledForReportingButNotEnforced" }).Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Policies: $($results.Count)" -ForegroundColor White
Write-Host "  Enabled: $enabledPolicies" -ForegroundColor Green
Write-Host "  Disabled: $disabledPolicies" -ForegroundColor Red
Write-Host "  Report-Only: $reportOnlyPolicies" -ForegroundColor Yellow

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Export complete!" -ForegroundColor Green
