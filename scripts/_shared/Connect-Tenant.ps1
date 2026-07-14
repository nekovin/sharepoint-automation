<#
.SYNOPSIS
    Shared interactive connection helper for PnP PowerShell v3.

.DESCRIPTION
    Dot-source this file, then call Connect-Tenant. Since 2024-09-09 the shared
    "PnP Management Shell" app was removed, so an -ClientId from your OWN Entra ID
    app registration is mandatory. Register one once with:
        Register-PnPEntraIDAppForInteractiveLogin -ApplicationName "PnP-Automation" -Tenant "contoso.onmicrosoft.com"
    then export ENTRAID_CLIENT_ID (and optionally ENTRAID_TENANT).

.LINK
    https://pnp.github.io/powershell/articles/authentication.html
.LINK
    https://pnp.github.io/powershell/articles/registerapplication.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Connect-PnPOnline.html
#>

function Connect-Tenant {
    [CmdletBinding()]
    param(
        # Full URL of the target site collection, e.g. https://contoso.sharepoint.com/sites/Marketing
        [Parameter(Mandatory)]
        [string] $Url,

        # Entra ID application (client) ID. Defaults to the ENTRAID_CLIENT_ID env var.
        [string] $ClientId = $env:ENTRAID_CLIENT_ID,

        # Tenant name or ID (e.g. contoso.onmicrosoft.com). Optional; improves multi-tenant reliability.
        [string] $Tenant = $env:ENTRAID_TENANT
    )

    if ([string]::IsNullOrWhiteSpace($ClientId)) {
        throw "No ClientId supplied. Register an app with Register-PnPEntraIDAppForInteractiveLogin and set `$env:ENTRAID_CLIENT_ID."
    }

    $params = @{
        Url         = $Url
        Interactive = $true
        ClientId    = $ClientId
    }
    if (-not [string]::IsNullOrWhiteSpace($Tenant)) {
        $params.Tenant = $Tenant
    }

    Connect-PnPOnline @params
    Write-Verbose "Connected to $Url as $((Get-PnPConnection).ClientId)"
}
