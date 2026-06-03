<#
.SYNOPSIS
    Get mailbox statistics for Exchange Online.

.DESCRIPTION
    This script retrieves mailbox statistics for all users in Exchange Online,
    including size, item count, and last logon time.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Get-MailboxStats.ps1 -OutputPath "C:\Reports\Mailbox_Stats.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\Mailbox_Stats.csv"
)

#Requires -Modules ExchangeOnlineManagement

Write-Host "📧 Exchange Online Mailbox Statistics" -ForegroundColor Cyan
Write-Host "=======================================" -ForegroundColor Cyan

# Connect to Exchange Online
Write-Host "Connecting to Exchange Online..." -ForegroundColor Yellow
try {
    Connect-ExchangeOnline -ShowBanner:$false
    Write-Host "✅ Connected to Exchange Online" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get all mailboxes
Write-Host "`nFetching mailbox data..." -ForegroundColor Yellow
$mailboxes = Get-Mailbox -ResultSize Unlimited

$results = @()
$count = 0
foreach ($mailbox in $mailboxes) {
    $count++
    Write-Progress -Activity "Processing mailboxes" -Status "$count of $($mailboxes.Count)" -PercentComplete (($count / $mailboxes.Count) * 100)
    
    try {
        $stats = Get-MailboxStatistics -Identity $mailbox.UserPrincipalName
        
        $results += [PSCustomObject]@{
            DisplayName = $mailbox.DisplayName
            UserPrincipalName = $mailbox.UserPrincipalName
            RecipientTypeDetails = $mailbox.RecipientTypeDetails
            Database = $mailbox.Database
            TotalItemSize = $stats.TotalItemSize
            TotalItemCount = $stats.TotalItemCount
            LastLogonTime = $stats.LastLogonTime
            LastLogoffTime = $stats.LastLogoffTime
            StorageQuota = $mailbox.ProhibitSendQuota
            DeletedItemSize = $stats.DeletedItemSize
        }
    } catch {
        Write-Host "  ⚠️ Error processing $($mailbox.DisplayName): $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalMailboxes = $results.Count
$totalSizeGB = [math]::Round(($results | Measure-Object -Property TotalItemSize -Sum).Sum / 1GB, 2)
$averageSizeGB = [math]::Round($totalSizeGB / $totalMailboxes, 2)

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Mailboxes: $totalMailboxes" -ForegroundColor White
Write-Host "  Total Size: $totalSizeGB GB" -ForegroundColor Yellow
Write-Host "  Average Size: $averageSizeGB GB" -ForegroundColor Yellow

# Disconnect
Disconnect-ExchangeOnline -Confirm:$false
Write-Host "`n✅ Statistics complete!" -ForegroundColor Green
