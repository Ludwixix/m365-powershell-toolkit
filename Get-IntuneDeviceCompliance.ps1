<#
.SYNOPSIS
    Get Intune device compliance status.

.DESCRIPTION
    This script retrieves compliance status for all devices managed by Intune,
    including non-compliant devices and policy details.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Get-IntuneDeviceCompliance.ps1 -OutputPath "C:\Reports\Intune_Compliance.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\Intune_Compliance.csv"
)

#Requires -Modules Microsoft.Graph.DeviceManagement

Write-Host "💻 Intune Device Compliance Report" -ForegroundColor Cyan
Write-Host "===================================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All","Device.Read.All"
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get all managed devices
Write-Host "`nFetching device data..." -ForegroundColor Yellow
$devices = Get-MgDeviceManagementManagedDevice -All

$results = @()
foreach ($device in $devices) {
    $results += [PSCustomObject]@{
        DeviceName = $device.DeviceName
        UserPrincipalName = $device.UserPrincipalName
        OperatingSystem = $device.OperatingSystem
        OSVersion = $device.OsVersion
        ComplianceState = $device.ComplianceState
        LastSyncDateTime = $device.LastSyncDateTime
        DeviceId = $device.AzureADDeviceId
        SerialNumber = $device.SerialNumber
        Manufacturer = $device.Manufacturer
        Model = $device.Model
        EnrollmentType = $device.DeviceEnrollmentType
        ManagementAgent = $device.ManagementAgent
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalDevices = $results.Count
$compliantDevices = ($results | Where-Object { $_.ComplianceState -eq "compliant" }).Count
$nonCompliantDevices = ($results | Where-Object { $_.ComplianceState -eq "noncompliant" }).Count
$notEvaluated = ($results | Where-Object { $_.ComplianceState -eq "notEvaluated" }).Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Devices: $totalDevices" -ForegroundColor White
Write-Host "  Compliant: $compliantDevices" -ForegroundColor Green
Write-Host "  Non-Compliant: $nonCompliantDevices" -ForegroundColor Red
Write-Host "  Not Evaluated: $notEvaluated" -ForegroundColor Yellow
Write-Host "  Compliance Rate: $([math]::Round(($compliantDevices / $totalDevices) * 100, 2))%" -ForegroundColor Yellow

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Report complete!" -ForegroundColor Green
