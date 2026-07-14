<#
.SYNOPSIS
    Export a report of role assignments for a site's groups.

.DESCRIPTION
    Enumerates SharePoint groups on the connected site and the role definitions
    bound to each, writing a CSV. Read-only; safe to run anytime.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso.sharepoint.com/sites/Marketing"
    ./scripts/permissions/Get-SitePermissionsReport.ps1 -OutFile ./marketing-perms.csv

.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPGroup.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPGroupPermissions.html
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $OutFile
)

$rows = foreach ($group in Get-PnPGroup) {
    $roles = (Get-PnPGroupPermissions -Identity $group.Title | Select-Object -ExpandProperty Name) -join "; "
    [PSCustomObject]@{
        Group       = $group.Title
        MemberCount = $group.Users.Count
        Roles       = $roles
    }
}

$rows | Export-Csv -Path $OutFile -NoTypeInformation -Encoding UTF8
Write-Output $rows
