# M365 PowerShell Toolkit 🦾

A collection of PowerShell scripts for Microsoft 365 administration, automation, and security.

## Scripts

### 🔐 Security & Compliance
- `Audit-MFACompliance.ps1` - Audit MFA compliance across SharePoint sites
- `Get-ConditionalAccessPolicies.ps1` - Export Conditional Access policies
- `Check-InactiveAccounts.ps1` - Identify inactive accounts for cleanup

### 📧 Exchange Online
- `Get-MailboxStats.ps1` - Mailbox statistics and reporting
- `Export-MailFlowRules.ps1` - Export transport rules
- `Test-MailFlow.ps1` - Test mail flow between mailboxes

### 📁 SharePoint Online
- `Get-SiteInventory.ps1` - Inventory all SharePoint sites
- `Audit-Permissions.ps1` - Audit site permissions
- `Export-SiteUsage.ps1` - Export site usage reports

### 💻 Endpoint Management
- `Get-IntuneDeviceCompliance.ps1` - Device compliance reporting
- `Export-AutopilotStatus.ps1` - Autopilot deployment status
- `Get-AppInventory.ps1` - Installed application inventory

### 🔄 Automation
- `New-OnboardingFlow.ps1` - Automated user onboarding
- `Remove-OffboardingFlow.ps1` - Automated user offboarding
- `Update-LicenseAssignment.ps1` - Bulk license management

## Getting Started

1. Install the Microsoft Graph PowerShell SDK:
```powershell
Install-Module Microsoft.Graph -Scope CurrentUser
```

2. Install Exchange Online module:
```powershell
Install-Module ExchangeOnlineManagement
```

3. Install SharePoint PnP module:
```powershell
Install-Module PnP.PowerShell
```

4. Connect to Microsoft 365:
```powershell
Connect-MgGraph -Scopes "User.Read.All","Group.Read.All"
Connect-ExchangeOnline
Connect-PnPOnline -Url "https://yourtenant.sharepoint.com"
```

## Contributing

Feel free to submit issues and pull requests!

## Author

**Sam Ludwig** - Senior M365 Engineer
- LinkedIn: [linkedin.com/in/sam-ludwig](https://linkedin.com/in/sam-ludwig)
- Website: [samludwig.au](https://samludwig.au)
