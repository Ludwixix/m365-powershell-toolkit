<#
.SYNOPSIS
    Export SharePoint Online site usage reports.

.DESCRIPTION
    This script exports usage analytics for SharePoint Online sites including
    page views, unique visitors, and storage trends.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Export-SiteUsage.ps1 -OutputPath "C:\Reports\SharePoint_Usage.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\SharePoint_Usage.csv"
)

#Requires -Modules Microsoft.Graph.Reports

Write-Host "📊 SharePoint Online Usage Report" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    Connect-MgGraph -Scopes "Reports.Read.All"
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get SharePoint site usage
Write-Host "`nFetching usage data..." -ForegroundColor Yellow
try {
    $usageReport = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/v1.0/reports/getSharePointSiteUsageDetail(period='D30')" -OutputFilePath $null
    
    # Parse CSV content
    $csvContent = $usageReport -replace "^[^\n]*\n", ""  # Remove header line
    $usageData = $csvContent | ConvertFrom-Csv
    
    Write-Host "✅ Found $($usageData.Count) sites with usage data" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to fetch usage data: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Export results
$usageData | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalSites = $usageData.Count
$totalVisits = ($usageData | Measure-Object -Property 'Total Visits' -Sum).Sum
$totalPageViews = ($usageData | Measure-Object -Property 'Page Views' -Sum).Sum
$totalStorageGB = [math]::Round(($usageData | Measure-Object -Property 'Storage Used (Byte)' -Sum).Sum / 1GB, 2)

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Sites with Activity: $totalSites" -ForegroundColor White
Write-Host "  Total Visits: $totalVisits" -ForegroundColor Yellow
Write-Host "  Total Page Views: $totalPageViews" -ForegroundColor Yellow
Write-Host "  Total Storage: $totalStorageGB GB" -ForegroundColor Yellow

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Report complete!" -ForegroundColor Green
