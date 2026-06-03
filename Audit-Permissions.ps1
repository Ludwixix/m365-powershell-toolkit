<#
.SYNOPSIS
    Audit permissions across SharePoint Online sites.

.DESCRIPTION
    This script audits permissions for all SharePoint Online sites,
    identifying users with access and potential security risks.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Audit-Permissions.ps1 -OutputPath "C:\Reports\SharePoint_Permissions.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\SharePoint_Permissions.csv"
)

#Requires -Modules PnP.PowerShell

Write-Host "🔐 SharePoint Online Permissions Audit" -ForegroundColor Cyan
Write-Host "=======================================" -ForegroundColor Cyan

# Connect to SharePoint Online
Write-Host "Connecting to SharePoint Online..." -ForegroundColor Yellow
try {
    Connect-PnPOnline -Interactive
    Write-Host "✅ Connected to SharePoint Online" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get all site collections
Write-Host "`nFetching site collections..." -ForegroundColor Yellow
$sites = Get-PnPTenantSite

$results = @()
$count = 0
foreach ($site in $sites) {
    $count++
    Write-Progress -Activity "Auditing permissions" -Status "$count of $($sites.Count)" -PercentComplete (($count / $sites.Count) * 100)
    
    try {
        # Get site owners
        $owners = Get-PnPSiteGroup -Identity $site.Url | Where-Object { $_.Title -like "*Owners*" } | Get-PnPGroupMember
        
        # Get site members
        $members = Get-PnPSiteGroup -Identity $site.Url | Where-Object { $_.Title -like "*Members*" } | Get-PnPGroupMember
        
        # Get site visitors
        $visitors = Get-PnPSiteGroup -Identity $site.Url | Where-Object { $_.Title -like "*Visitors*" } | Get-PnPGroupMember
        
        foreach ($owner in $owners) {
            $results += [PSCustomObject]@{
                SiteUrl = $site.Url
                SiteTitle = $site.Title
                UserEmail = $owner.Email
                UserName = $owner.Title
                PermissionLevel = "Owner"
                Group = "Site Owners"
            }
        }
        
        foreach ($member in $members) {
            $results += [PSCustomObject]@{
                SiteUrl = $site.Url
                SiteTitle = $site.Title
                UserEmail = $member.Email
                UserName = $member.Title
                PermissionLevel = "Member"
                Group = "Site Members"
            }
        }
        
        foreach ($visitor in $visitors) {
            $results += [PSCustomObject]@{
                SiteUrl = $site.Url
                SiteTitle = $site.Title
                UserEmail = $visitor.Email
                UserName = $visitor.Title
                PermissionLevel = "Visitor"
                Group = "Site Visitors"
            }
        }
    } catch {
        Write-Host "  ⚠️ Error processing $($site.Url): $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalUsers = ($results | Select-Object -Unique UserEmail).Count
$owners = ($results | Where-Object { $_.PermissionLevel -eq "Owner" }).Count
$members = ($results | Where-Object { $_.PermissionLevel -eq "Member" }).Count
$visitors = ($results | Where-Object { $_.PermissionLevel -eq "Visitor" }).Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Unique Users: $totalUsers" -ForegroundColor White
Write-Host "  Owners: $owners" -ForegroundColor Green
Write-Host "  Members: $members" -ForegroundColor Yellow
Write-Host "  Visitors: $visitors" -ForegroundColor Gray

# Disconnect
Disconnect-PnPOnline
Write-Host "`n✅ Audit complete!" -ForegroundColor Green
