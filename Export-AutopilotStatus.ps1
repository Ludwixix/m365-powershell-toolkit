<#
.SYNOPSIS
    Export Autopilot deployment status.

.DESCRIPTION
    This script exports the status of Windows Autopilot deployments including
    device registration, profile assignment, and deployment progress.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Export-AutopilotStatus.ps1 -OutputPath "C:\Reports\Autopilot_Status.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\Autopilot_Status.csv"
)

#Requires -Modules Microsoft.Graph.DeviceManagement

Write-Host "🚀 Autopilot Deployment Status" -ForegroundColor Cyan
Write-Host "================================" -ForegroundColor Cyan

# Connect to Microsoft Graph
Write-Host "Connecting to Microsoft Graph..." -ForegroundColor Yellow
try {
    Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All","Device.Read.All"
    Write-Host "✅ Connected to Microsoft Graph" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to connect: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get Autopilot devices
Write-Host "`nFetching Autopilot devices..." -ForegroundColor Yellow
try {
    $autopilotDevices = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/beta/deviceManagement/windowsAutopilotDeviceIdentities" -OutputFilePath $null
    $autopilotDevices = $autopilotDevices.value
    Write-Host "✅ Found $($autopilotDevices.Count) Autopilot devices" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to fetch Autopilot devices: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Get Autopilot profiles
Write-Host "Fetching Autopilot profiles..." -ForegroundColor Yellow
try {
    $profiles = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/beta/deviceManagement/windowsAutopilotDeploymentProfiles" -OutputFilePath $null
    $profiles = $profiles.value
    Write-Host "✅ Found $($profiles.Count) Autopilot profiles" -ForegroundColor Green
} catch {
    Write-Host "❌ Failed to fetch profiles: $($_.Exception.Message)" -ForegroundColor Yellow
}

# Export devices
$results = @()
foreach ($device in $autopilotDevices) {
    $results += [PSCustomObject]@{
        SerialNumber = $device.serialNumber
        GroupTag = $device.groupTag
        LookupBulkClientIdentifier = $device.lookupBulkClientIdentifier
        DeviceId = $device.azureActiveDirectoryDeviceId
        DisplayName = $device.displayName
        EnrolledDateTime = $device.enrolledDateTime
        ProfileAssignmentStatus = $device.profileName
        ProfileAssignmentDateTime = $device.profileAssignmentDateTime
        DeploymentProfile = $device.deploymentProfile
        IntendedProfile = $device.intendedProfile
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalDevices = $results.Count
$assignedDevices = ($results | Where-Object { $_.ProfileAssignmentStatus -ne $null }).Count
$unassignedDevices = $totalDevices - $assignedDevices

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Total Autopilot Devices: $totalDevices" -ForegroundColor White
Write-Host "  Profile Assigned: $assignedDevices" -ForegroundColor Green
Write-Host "  Unassigned: $unassignedDevices" -ForegroundColor Yellow

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Report complete!" -ForegroundColor Green
