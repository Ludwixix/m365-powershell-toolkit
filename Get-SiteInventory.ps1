<#
.SYNOPSIS
    Get inventory of all SharePoint Online sites.

.DESCRIPTION
    This script retrieves a comprehensive inventory of all SharePoint Online sites
    including site collection details, storage usage, and web statistics.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Get-SiteInventory.ps1 -OutputPath "C:\Reports\SharePoint_Sites.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\SharePoint_Sites.csv"
)

#Requires -Modules PnP.PowerShell

Write-Host "📁 SharePoint Online Site Inventory" -ForegroundColor Cyan
Write-Host "=====================================" -ForegroundColor Cyan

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
    Write-Progress -Activity "Processing sites" -Status "$count of $($sites.Count)" -PercentComplete (($count / $sites.Count) * 100)
    
    try {
        $siteInfo = Get-PnPSite -Identity $site.Url
        
        $results += [PSCustomObject]@{
            Title = $site.Title
            Url = $site.Url
            Template = $site.Template
            Owner = $site.Owner
            StorageQuota = $site.StorageQuota
            StorageUsage = $site.StorageUsageCurrent
            LastContentModifiedDate = $site.LastContentModifiedDate
            GroupId = $site.GroupId
            IsHubSite = $site.IsHubSite
            IsTeamsConnected = $site.IsTeamsConnected
            SharingCapability = $site.SharingCapability
            LockState = $site.LockState
        }
    } catch {
        Write-Host "  ⚠️ Error processing $($site.Url): $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalSites = $results.Count
$totalStorageGB = [math]::Round(($results | Measure-Object -Property StorageUsage -Sum).Sum / 1024, 2)
$hubSites = ($results | Where-Object { $_.IsHubSite -eq $true }).Count
$teamsConnected = ($results | Where-Object { $_.IsTeamsConnected -eq $true }).Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Sites: $totalSites" -ForegroundColor White
Write-Host "  Total Storage: $totalStorageGB GB" -ForegroundColor Yellow
Write-Host "  Hub Sites: $hubSites" -ForegroundColor Green
Write-Host "  Teams Connected: $teamsConnected" -ForegroundColor Green

# Disconnect
Disconnect-PnPOnline
Write-Host "`n✅ Inventory complete!" -ForegroundColor Green
