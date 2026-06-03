<#
.SYNOPSIS
    Test mail flow between mailboxes in Exchange Online.

.DESCRIPTION
    This script tests mail flow between specified mailboxes to verify
    email delivery is working correctly.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Test-MailFlow.ps1 -SourceMailbox "admin@company.com" -TargetMailbox "test@company.com"
#>

param(
    [Parameter(Mandatory=$true)]
    [string]$SourceMailbox,
    
    [Parameter(Mandatory=$true)]
    [string]$TargetMailbox,
    
    [Parameter(Mandatory=$false)]
    [string]$Subject = "Mail Flow Test - $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
)

#Requires -Modules ExchangeOnlineManagement

Write-Host "📧 Exchange Online Mail Flow Test" -ForegroundColor Cyan
Write-Host "==================================" -ForegroundColor Cyan

# Connect to Exchange Online
Write-Host "Connecting to Exchange Online..." -ForegroundColor Yellow
try {
    Connect-ExchangeOnline -ShowBanner:$false
    Write-Host "✅ Connected to Exchange Online" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Send test email
Write-Host "`nSending test email from $SourceMailbox to $TargetMailbox..." -ForegroundColor Yellow
try {
    $params = @{
        From = $SourceMailbox
        To = $TargetMailbox
        Subject = $Subject
        Body = "This is a mail flow test sent at $(Get-Date). If you received this, mail flow is working correctly."
    }
    
    Send-MailMessage @params -SmtpServer "smtp.office365.com" -Port 587 -UseSsl -Credential (Get-Credential)
    Write-Host "✅ Test email sent successfully" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to send email: $($_.Exception.Message)" -ForegroundColor Red
}

# Check message trace
Write-Host "`nChecking message trace..." -ForegroundColor Yellow
try {
    $trace = Get-MessageTrace -SenderAddress $SourceMailbox -RecipientAddress $TargetMailbox -StartDate (Get-Date).AddMinutes(-5) -EndDate (Get-Date) -Status "Delivered"
    
    if ($trace) {
        Write-Host "✅ Message delivered successfully" -ForegroundColor Green
        Write-Host "  Message ID: $($trace.MessageId)" -ForegroundColor Gray
        Write-Host "  Received: $($trace.Received)" -ForegroundColor Gray
        Write-Host "  Status: $($trace.Status)" -ForegroundColor Gray
    } else {
        Write-Host "⚠️ Message trace not found (may take a few minutes)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "⚠️ Error checking message trace: $($_.Exception.Message)" -ForegroundColor Yellow
}

# Disconnect
Disconnect-ExchangeOnline -Confirm:$false
Write-Host "`n✅ Mail flow test complete!" -ForegroundColor Green
