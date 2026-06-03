<#
.SYNOPSIS
    Check for inactive accounts in Microsoft 365.

.DESCRIPTION
    This script identifies inactive accounts across Azure AD, Exchange Online,
    and SharePoint Online for cleanup and security purposes.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Check-InactiveAccounts.ps1 -DaysInactive 90 -OutputPath "C:\Reports\Inactive_Accounts.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [int]$DaysInactive = 90,
    
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\Inactive_Accounts.csv",
    
    [Parameter(Mandatory=$false)]
    [string]$TenantId
)

#Requires -Modules Microsoft.Graph.Users, Microsoft.Graph.Reports

Write-Host "🔍 Inactive Account Checker" -ForegroundColor Cyan
Write-Host "===========================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    if ($TenantId) {
        Connect-MgGraph -Scopes "User.Read.All","AuditLog.Read.All","Reports.Read.All" -TenantId $TenantId
    } else {
        Connect-MgGraph -Scopes "User.Read.All","AuditLog.Read.All","Reports.Read.All"
    }
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get all users with sign-in activity
Write-Host "`nFetching user data..." -ForegroundColor Yellow
$users = Get-MgUser -All -Property Id,DisplayName,UserPrincipalName,AccountEnabled,SignInActivity,AssignedLicenses

# Filter inactive users
$cutoffDate = (Get-Date).AddDays(-$DaysInactive)
$inactiveUsers = @()

foreach ($user in $users) {
    $lastSignIn = $user.SignInActivity.LastSignInDateTime
    $lastNonInteractiveSignIn = $user.SignInActivity.LastNonInteractiveSignInDateTime
    
    $isInactive = $false
    $reason = ""
    
    if (-not $lastSignIn -and -not $lastNonInteractiveSignIn) {
        $isInactive = $true
        $reason = "Never signed in"
    } elseif ($lastSignIn -and [DateTime]$lastSignIn -lt $cutoffDate) {
        $isInactive = $true
        $reason = "Last sign-in: $lastSignIn"
    } elseif ($lastNonInteractiveSignIn -and [DateTime]$lastNonInteractiveSignIn -lt $cutoffDate) {
        $isInactive = $true
        $reason = "Last non-interactive sign-in: $lastNonInteractiveSignIn"
    }
    
    if ($isInactive) {
        $inactiveUsers += [PSCustomObject]@{
            UserId = $user.Id
            DisplayName = $user.DisplayName
            UserPrincipalName = $user.UserPrincipalName
            AccountEnabled = $user.AccountEnabled
            HasLicense = ($user.AssignedLicenses.Count -gt 0)
            LastSignIn = $lastSignIn
            LastNonInteractiveSignIn = $lastNonInteractiveSignIn
            InactiveReason = $reason
        }
    }
}

# Export results
$inactiveUsers | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalUsers = $users.Count
$disabledUsers = ($users | Where-Object { $_.AccountEnabled -eq $false }).Count
$inactiveCount = $inactiveUsers.Count
$inactiveWithLicense = ($inactiveUsers | Where-Object { $_.HasLicense -eq $true }).Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Users: $totalUsers" -ForegroundColor White
Write-Host "  Disabled Accounts: $disabledUsers" -ForegroundColor Red
Write-Host "  Inactive (>$DaysInactive days): $inactiveCount" -ForegroundColor Yellow
Write-Host "  Inactive with License: $inactiveWithLicense" -ForegroundColor Red

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Check complete!" -ForegroundColor Green
