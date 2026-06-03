<#
.SYNOPSIS
    Get installed application inventory from Intune devices.

.DESCRIPTION
    This script retrieves installed applications from all Intune-managed devices
    for software inventory and compliance purposes.

.AUTHOR
    Sam Ludwig - Senior M365 Engineer
    https://samludwig.au

.EXAMPLE
    .\Get-AppInventory.ps1 -OutputPath "C:\Reports\App_Inventory.csv"
#>

param(
    [Parameter(Mandatory=$false)]
    [string]$OutputPath = ".\App_Inventory.csv"
)

#Requires -Modules Microsoft.Graph.DeviceManagement

Write-Host "📦 Application Inventory Report" -ForegroundColor Cyan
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

# Get all managed devices
Write-Host "`nFetching device data..." -ForegroundColor Yellow
$devices = Get-MgDeviceManagementManagedDevice -All

$results = @()
$count = 0
foreach ($device in $devices) {
    $count++
    Write-Progress -Activity "Fetching app inventory" -Status "$count of $($devices.Count)" -PercentComplete (($count / $devices.Count) * 100)
    
    try {
        # Get installed apps for each device
        $apps = Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/beta/deviceManagement/managedDevices('$($device.Id)')/detectedApps" -OutputFilePath $null
        
        foreach ($app in $apps.value) {
            $results += [PSCustomObject]@{
                DeviceName = $device.DeviceName
                UserPrincipalName = $device.UserPrincipalName
                AppName = $app.displayName
                AppVersion = $app.version
                Publisher = $app.publisher
                InstallDate = $app.installDateTime
                DeviceId = $device.AzureADDeviceId
                OperatingSystem = $device.OperatingSystem
            }
        }
    } catch {
        Write-Host "  ⚠️ Error processing $($device.DeviceName): $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Export results
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "`n✅ Report exported to: $OutputPath" -ForegroundColor Green

# Summary
$totalDevices = ($results | Select-Object -Unique DeviceName).Count
$totalApps = ($results | Select-Object -Unique AppName).Count
$uniqueApps = $results.Count

Write-Host "`n📊 Summary:" -ForegroundColor Cyan
Write-Host "  Devices Scanned: $totalDevices" -ForegroundColor White
Write-Host "  Total App Installations: $uniqueApps" -ForegroundColor Yellow
Write-Host "  Unique Applications: $totalApps" -ForegroundColor Yellow

# Disconnect
Disconnect-MgGraph | Out-Null
Write-Host "`n✅ Inventory complete!" -ForegroundColor Green
