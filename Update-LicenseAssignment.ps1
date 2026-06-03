<#
.SYNOPSIS
    Bulk license management for Microsoft 365.

.DESCRIPTION
    This script automates license assignment and removal for multiple users
    based on department, group, or CSV input.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Update-LicenseAssignment.ps1 -Action Assign -LicenseSku "ENTERPRISEPACK" -Department "IT"
    
.EXAMPLE
    .\Update-LicenseAssignment.ps1 -Action Remove -LicenseSku "ENTERPRISEPACK" -CsvPath "users.csv"
#>

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("Assign","Remove","Check")]
    [string]$Action,
    
    [Parameter(Mandatory=$true)]
    [string]$LicenseSku,
    
    [Parameter(Mandatory=$false)]
    [string]$Department,
    
    [Parameter(Mandatory=$false)]
    [string]$GroupName,
    
    [Parameter(Mandatory=$false)]
    [string]$CsvPath,
    
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\License_Report.csv"
)

#Requires -Modules Microsoft.Graph.Users, Microsoft.Graph.Groups, Microsoft.Graph.Identity.DirectoryManagement

Write-Host "🔑 License Management Tool" -ForegroundColor Cyan
Write-Host "===========================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    Connect-MgGraph -Scopes "User.ReadWrite.All","Group.Read.All","Organization.Read.All"
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get license SKU
Write-Host "`nFinding license SKU..." -ForegroundColor Yellow
try {
    $sku = Get-MgSubscribedSku | Where-Object { $_.SkuPartNumber -eq $LicenseSku }
    if (-not $sku) {
        Write-Host "❌ License SKU not found: $LicenseSku" -ForegroundColor Red
        exit 1
    }
    Write-Host "✅ License found: $($sku.SkuPartNumber)" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to find license: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get users based on input
$users = @()

if ($CsvPath) {
    Write-Host "`nReading users from CSV..." -ForegroundColor Yellow
    $csvUsers = Import-Csv -Path $CsvPath
    foreach ($csvUser in $csvUsers) {
        $user = Get-MgUser -Filter "userPrincipalName eq '$($csvUser.UserPrincipalName)'"
        if ($user) { $users += $user }
    }
} elseif ($Department) {
    Write-Host "`nFinding users in department: $Department" -ForegroundColor Yellow
    $users = Get-MgUser -Filter "department eq '$Department'" -All
} elseif ($GroupName) {
    Write-Host "`nFinding users in group: $GroupName" -ForegroundColor Yellow
    $group = Get-MgGroup -Filter "displayName eq '$GroupName'"
    $groupMembers = Get-MgGroupMember -GroupId $group.Id
    foreach ($member in $groupMembers) {
        $user = Get-MgUser -UserId $member.Id
        $users += $user
    }
} else {
    Write-Host "❌ No user source specified (use -Department, -GroupName, or -CsvPath)" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Found $($users.Count) users" -ForegroundColor Green

# Process users
$results = @()
foreach ($user in $users) {
    try {
        switch ($Action) {
            "Assign" {
                Write-Host "Assigning license to $($user.DisplayName)..." -ForegroundColor Gray
                Set-MgUserLicense -UserId $user.Id -AddLicenses @(@{ SkuId = $sku.SkuId }) -RemoveLicenses @()
                $results += [PSCustomObject]@{
                    UserPrincipalName = $user.UserPrincipalName
                    DisplayName = $user.DisplayName
                    Action = "Assigned"
                    License = $LicenseSku
                    Status = "Success"
                }
            }
            "Remove" {
                Write-Host "Removing license from $($user.DisplayName)..." -ForegroundColor Gray
                Set-MgUserLicense -UserId $user.Id -RemoveLicenses @($sku.SkuId) -AddLicenses @()
                $results += [PSCustomObject]@{
                    UserPrincipalName = $user.UserPrincipalName
                    DisplayName = $user.DisplayName
                    Action = "Removed"
                    License = $LicenseSku
                    Status = "Success"
                }
            }
            "Check" {
                $currentLicenses = Get-MgUserLicenseDetail -UserId $user.Id
                $hasLicense = ($currentLicenses | Where-Object { $_.SkuPartNumber -eq $LicenseSku })
                $results += [PSCustomObject]@{
                    UserPrincipalName = $user.UserPrincipalName
                    DisplayName = $user.DisplayName
                    Action = "Checked"
                    License = $LicenseSku
                    Status = if ($hasLicense) { "Licensed" } else { "Not Licensed" }
                }
            }
        }
    } catch {
        Write-Host "  ⚠️ Error processing $($user.DisplayName): $($_.Exception.Message)" -ForegroundColor Yellow
        $results += [PSCustomObject]@{
            UserPrincipalName = $user.UserPrincipalName
            DisplayName = $user.DisplayName
            Action = $Action
            License = $LicenseSku
            Status = "Error: $($_.Exception.Message)"
        }
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$successCount = ($results | Where-Object { $_.Status -eq "Success" -or $_.Status -like "*Licensed" -or $_.Status -like "*Not Licensed" }).Count
$errorCount = ($results | Where-Object { $_.Status -like "Error:*" }).Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Users: $($results.Count)" -ForegroundColor White
Write-Host "  Successful: $successCount" -ForegroundColor Green
Write-Host "  Errors: $errorCount" -ForegroundColor Red

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ License management complete!" -ForegroundColor Green
