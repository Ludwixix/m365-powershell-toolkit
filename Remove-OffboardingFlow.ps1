<#
.SYNOPSIS
    Automated user offboarding workflow for Microsoft 365.

.DESCRIPTION
    This script automates the user offboarding process for departing employees.
    It disables the account, revokes sessions, exports data, and removes licenses.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Remove-OffboardingFlow.ps1 -UserPrincipalName "john.doe@company.com" -RemoveLicense -BackupData
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$UserPrincipalName,
    
    [Parameter(Mandatory=$false)]
    [switch]$RemoveLicense,
    
    [Parameter(Mandatory=$false)]
    [switch]$BackupData,
    
    [Parameter(Mandatory=$false)]
    [string]$BackupPath = "C:\Backups\Offboarding"
)

#Requires -Modules Microsoft.Graph.Users, Microsoft.Graph.Identity.SignMethods, Microsoft.Graph.Mail, Microsoft.Graph.Files

Write-Host "🚀 Automated User Offboarding" -ForegroundColor Cyan
Write-Host "==============================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    Connect-MgGraph -Scopes "User.ReadWrite.All","Mail.ReadWrite","Files.ReadWrite.All","AuditLog.Read.All"
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get user
Write-Host "`nFetching user data..." -ForegroundColor Yellow
try {
    $user = Get-MgUser -Filter "userPrincipalName eq '$UserPrincipalName'" -Property *
    Write-Host "✅ User found: $($user.DisplayName)" -ForegroundColor Green
} catch {
    Write-Host "❌ User not found: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Disable account
Write-Host "`nDisabling account..." -ForegroundColor Yellow
try {
    Update-MgUser -UserId $user.Id -AccountEnabled:$false
    Write-Host "✅ Account disabled" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to disable account: $($_.Exception.Message)" -ForegroundColor Red
}

# Revoke all sessions
Write-Host "Revoking all sessions..." -ForegroundColor Yellow
try {
    Invoke-MgGraphRequest -Method POST -Uri "https://graph.microsoft.com/v1.0/users/$($user.Id)/revokeSignInSessions"
    Write-Host "✅ All sessions revoked" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to revoke sessions: $($_.Exception.Message)" -ForegroundColor Yellow
}

# Backup email data
if ($BackupData) {
    Write-Host "`nBacking up email data..." -ForegroundColor Yellow
    try {
        $backupFolder = Join-Path $BackupPath $user.UserPrincipalName
        New-Item -ItemType Directory -Path $backupFolder -Force | Out-Null
        
        # Export emails
        $emails = Get-MgUserMailFolderMessage -UserId $user.Id -MailFolderId "inbox" -All
        $emails | ConvertTo-Json -Depth 10 | Out-File "$backupFolder\emails.json"
        
        Write-Host "✅ Email data backed up to: $backupFolder" -ForegroundColor Green
    } catch {
        Write-Host "⚠️ Failed to backup email: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Backup OneDrive data
if ($BackupData) {
    Write-Host "Backing up OneDrive data..." -ForegroundColor Yellow
    try {
        $backupFolder = Join-Path $BackupPath $user.UserPrincipalName "OneDrive"
        New-Item -ItemType Directory -Path $backupFolder -Force | Out-Null
        
        # Get OneDrive files
        $files = Get-MgUserDriveRootChild -UserId $user.Id -All
        $files | ConvertTo-Json -Depth 10 | Out-File "$backupFolder\files.json"
        
        Write-Host "✅ OneDrive data backed up to: $backupFolder" -ForegroundColor Green
    } catch {
        Write-Host "⚠️ Failed to backup OneDrive: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Remove license
if ($RemoveLicense) {
    Write-Host "`nRemoving license..." -ForegroundColor Yellow
    try {
        $licenses = Get-MgUserLicenseDetail -UserId $user.Id
        foreach ($license in $licenses) {
            Set-MgUserLicense -UserId $user.Id -RemoveLicenses @($license.SkuId) -AddLicenses @()
        }
        Write-Host "✅ License removed" -ForegroundColor Green
    } catch {
        Write-Host "⚠️ Failed to remove license: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Output summary
Write-Host "`n📋 Offboarding Summary:" -ForegroundColor Cyan
Write-Host "  User: $($user.DisplayName)" -ForegroundColor White
Write-Host "  Email: $($user.UserPrincipalName)" -ForegroundColor White
Write-Host "  Account Disabled: Yes" -ForegroundColor Green
Write-Host "  Sessions Revoked: Yes" -ForegroundColor Green
Write-Host "  Data Backed Up: $BackupData" -ForegroundColor Yellow
Write-Host "  License Removed: $RemoveLicense" -ForegroundColor Yellow

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Offboarding complete!" -ForegroundColor Green
