<#
.SYNOPSIS
    Dump the site script(s) that a hub applies to its member sites.

.DESCRIPTION
    Read-only. Requires an ADMIN connection (SharePoint admin URL). Resolves the
    hub site's associated site design, then prints the JSON of every site script
    that design runs, highlighting the actions that add content types / create
    lists. This is what stamps content types onto every site that joins the hub.

    Once you can see the offending verb (typically an "addContentType" action, often
    nested in a "createSPList" verb's subactions), remove that action from the JSON
    and push it back with Set-PnPSiteScript -Identity <id> -Content <json>.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso-admin.sharepoint.com"
    ./scripts/content-types/Get-HubSiteScript.ps1 -HubUrl "https://contoso.sharepoint.com/sites/TheHub" -Match "LR|addContentType|createSPList"

.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPHubSite.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPSiteDesign.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPSiteScript.html
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $HubUrl,

    # Regex to highlight in the site-script JSON.
    [string] $Match = "LR|addContentType|createSPList|contentTypes"
)

$hub = Get-PnPHubSite -Identity $HubUrl
if (-not $hub) { throw "No hub site found at $HubUrl" }

$siteDesignId = $hub.SiteDesignId
Write-Output "Hub: $($hub.Title)  SiteDesignId: $siteDesignId"
if ([string]::IsNullOrWhiteSpace($siteDesignId) -or $siteDesignId -eq [guid]::Empty.ToString()) {
    Write-Warning "This hub has no associated site design. The template may be applied another way (check the flow, or a scheduled Invoke-PnPSiteTemplate)."
    return
}

$design = Get-PnPSiteDesign -Identity $siteDesignId
Write-Output "Design: $($design.Title)  Scripts: $($design.SiteScriptIds -join ', ')"

foreach ($scriptId in $design.SiteScriptIds) {
    $script = Get-PnPSiteScript -Identity $scriptId
    Write-Output "`n===== Site script '$($script.Title)' ($scriptId) ====="
    # Pretty-print so verbs are readable, then highlight suspects.
    $pretty = $script.Content | ConvertFrom-Json | ConvertTo-Json -Depth 20
    foreach ($line in ($pretty -split "`n")) {
        if ($line -match $Match) { Write-Output ">>> $line" } else { Write-Output "    $line" }
    }
}

Write-Output "`nAny '>>>' line is a candidate to remove. Save the raw JSON if you want to edit it:"
Write-Output "  (Get-PnPSiteScript -Identity <id>).Content | Set-Content ./hub-sitescript.json"
