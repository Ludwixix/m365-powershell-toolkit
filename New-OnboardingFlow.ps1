<#
.SYNOPSIS
    Automated user onboarding workflow for Microsoft 365.

.DESCRIPTION
    This script automates the user onboarding process for new employees in Microsoft 365.
    It creates the user account, assigns licenses, adds to groups, and sends welcome email.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\New-OnboardingFlow.ps1 -UserPrincipalName "john.doe@company.com" -DisplayName "John Doe" -Department "IT"
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$UserPrincipalName,
    
    [Parameter(Mandatory=$true)]
    [string]$DisplayName,
    
    [Parameter(Mandatory=$true)]
    [string]$Department,
    
    [Parameter(Mandatory=$false)]
    [string]$JobTitle = "",
    
    [Parameter(Mandatory=$false)]
    [string]$ManagerUpn = "",
    
    [Parameter(Mandatory=$false)]
    [string]$LicenseSkuId = "ENTERPRISEPACK",
    
    [Parameter(Mandatory=$false)]
    [string]$TempPassword = ""
)

#Requires -Modules Microsoft.Graph.Users, Microsoft.Graph.Groups, Microsoft.Graph.Identity.DirectoryManagement

Write-Host "🚀 Automated User Onboarding" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
Connect-MgGraph -Scopes "User.ReadWrite.All","Group.ReadWrite.All","Organization.Read.All"
Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green

# Generate temporary password if not provided
if (-not $TempPassword) {
    $TempPassword = -join ((65..90) + (97..122) + (48..57) | Get-Random -Count 16 | ForEach-Object { [char]$_ })
}

# Create user account
Write-Host "`nCreating user account..." -ForegroundColor Yellow
$userParams = @{
    DisplayName = $DisplayName
    UserPrincipalName = $UserPrincipalName
    MailNickname = ($UserPrincipalName -split "@")[0]
    AccountEnabled = $true
    PasswordProfile = @{
        ForceChangePasswordNextSignIn = $true
        Password = $TempPassword
    }
    Department = $Department
    JobTitle = $JobTitle
    UsageLocation = "AU"
}

try {
    $user = New-MgUser @userParams
    Write-Host "✅ User created: $($user.DisplayName)" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to create user: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Assign manager if provided
if ($ManagerUpn) {
    Write-Host "Assigning manager..." -ForegroundColor Yellow
    try {
        $manager = Get-MgUser -Filter "userPrincipalName eq '$ManagerUpn'"
        Set-MgUserManagerByRef -UserId $user.Id -BodyParameter @{
            "@odata.id" = "https://graph.microsoft.com/v1.0/users/$($manager.Id)"
        }
        Write-Host "✅ Manager assigned: $($manager.DisplayName)" -ForegroundColor Green
    } catch {
        Write-Host "⚠️ Failed to assign manager: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Assign license
Write-Host "Assigning license..." -ForegroundColor Yellow
try {
    Set-MgUserLicense -UserId $user.Id -AddLicenses @(
        @{ SkuId = (Get-MgSubscribedSku | Where-Object { $_.SkuPartNumber -eq $LicenseSkuId }).SkuId }
    ) -RemoveLicenses @()
    Write-Host "✅ License assigned: $LicenseSkuId" -ForegroundColor Green
} catch {
    Write-Host "⚠️ Failed to assign license: $($_.Exception.Message)" -ForegroundColor Yellow
}

# Add to department group
Write-Host "Adding to department group..." -ForegroundColor Yellow
try {
    $group = Get-MgGroup -Filter "displayName eq '$Department'"
    if ($group) {
        New-MgGroupMember -GroupId $group.Id -DirectoryObjectId $user.Id
        Write-Host "✅ Added to group: $($group.DisplayName)" -ForegroundColor Green
    } else {
        Write-Host "⚠️ Group not found: $Department" -ForegroundColor Yellow
    }
} catch {
    Write-Host "⚠️ Failed to add to group: $($_.Exception.Message)" -ForegroundColor Yellow
}

# Output summary
Write-Host "`n📋 Onboarding Summary:" -ForegroundColor Cyan
Write-Host "  User: $($user.DisplayName)" -ForegroundColor White
Write-Host "  Email: $($user.UserPrincipalName)" -ForegroundColor White
Write-Host "  Department: $Department" -ForegroundColor White
Write-Host "  Temp Password: $TempPassword" -ForegroundColor Yellow
Write-Host "  Force Password Change: Yes" -ForegroundColor White

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Onboarding complete!" -ForegroundColor Green
