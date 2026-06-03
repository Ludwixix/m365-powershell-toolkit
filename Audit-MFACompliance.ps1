<#
.SYNOPSIS
    Audit MFA compliance across SharePoint Online sites.

.DESCRIPTION
    This script audits Multi-Factor Authentication (MFA) compliance across all SharePoint Online sites
    in your tenant. It checks user authentication methods and identifies accounts without MFA enabled.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Audit-MFACompliance.ps1 -OutputPath "C:\Reports\MFA_Audit.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\MFA_Compliance_Report.csv",
    
    [Parameter(Mandatory=$false)]
    [string]$TenantId
)

#Requires -Modules Microsoft.Graph.Users, Microsoft.Graph.Identity.SignMethods

Write-Host "🔐 MFA Compliance Audit Script" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    if ($TenantId) {
        Connect-MgGraph -Scopes "User.Read.All","AuditLog.Read.All" -TenantId $TenantId
    } else {
        Connect-MgGraph -Scopes "User.Read.All","AuditLog.Read.All"
    }
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get all users
Write-Host "`nFetching user data..." -ForegroundColor Yellow
$users = Get-MgUser -All -Property Id,DisplayName,UserPrincipalName,AccountEnabled,SignInActivity

# Get MFA registration data
Write-Host "Checking MFA registration status..." -ForegroundColor Yellow
$results = @()

foreach ($user in $users) {
    try {
        $authMethods = Get-MgUserAuthenticationMethod -UserId $user.Id
        $hasMFA = $authMethods | Where-Object { 
            $_.AdditionalProperties.'@odata.type' -ne '#microsoft.graph.passwordAuthenticationMethod' 
        }
        
        $results += [PSCustomObject]@{
            UserId = $user.Id
            DisplayName = $user.DisplayName
            UserPrincipalName = $user.UserPrincipalName
            AccountEnabled = $user.AccountEnabled
            HasMFA = ($null -ne $hasMFA)
            MFAMethods = ($hasMFA | ForEach-Object { $_.AdditionalProperties.'@odata.type' }) -join ", "
            LastSignIn = $user.SignInActivity.LastSignInDateTime
        }
        
        Write-Host "  ✅ Checked: $($user.DisplayName)" -ForegroundColor Gray
    } catch {
        Write-Host "  ⚠️ Error checking $($user.DisplayName): $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalUsers = $results.Count
$usersWithMFA = ($results | Where-Object { $_.HasMFA -eq $true }).Count
$usersWithoutMFA = $totalUsers - $usersWithMFA

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Users: $totalUsers" -ForegroundColor White
Write-Host "  Users with MFA: $usersWithMFA" -ForegroundColor Green
Write-Host "  Users without MFA: $usersWithoutMFA" -ForegroundColor Red
Write-Host "  Compliance Rate: $([math]::Round(($usersWithMFA / $totalUsers) * 100, 2))%" -ForegroundColor Yellow

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Audit complete!" -ForegroundColor Green
