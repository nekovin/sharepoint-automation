<#
.SYNOPSIS
    Create an M365 group-connected Team Site.

.DESCRIPTION
    Provisions a new Microsoft 365 group-connected Team Site using New-PnPSite.
    Requires an admin connection to the tenant (an admin/root site URL) via the
    shared Connect-Tenant helper.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso-admin.sharepoint.com"
    ./scripts/provisioning/New-TeamSite.ps1 -Title "Project Falcon" -Alias "project-falcon" -Owner "you@contoso.com"

.LINK
    https://pnp.github.io/powershell/cmdlets/New-PnPSite.html
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string] $Title,

    # Mailbox alias / group name (no spaces). Becomes part of the site URL.
    [Parameter(Mandatory)][string] $Alias,

    # UPN of the initial owner.
    [Parameter(Mandatory)][string] $Owner,

    [ValidateSet("Public", "Private")]
    [string] $Visibility = "Private"
)

if ($PSCmdlet.ShouldProcess($Alias, "Create Team Site '$Title'")) {
    $url = New-PnPSite -Type TeamSite -Title $Title -Alias $Alias -Owners $Owner -IsPublic:($Visibility -eq "Public")
    Write-Output $url
}
