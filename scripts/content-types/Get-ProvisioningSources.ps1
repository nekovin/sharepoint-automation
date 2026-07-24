<#
.SYNOPSIS
    Find what adds content types to NEW sites: site designs + their site scripts.

.DESCRIPTION
    Read-only. Requires an ADMIN connection (SharePoint admin URL). Lists every
    registered site design and dumps the JSON of each associated site script, then
    greps the scripts for actions that create lists or add content types
    (createSPList, addContentType, addSiteColumn ...). Whatever references your
    "LR" content types is the thing provisioning them onto new sites.

    Note: this covers site designs/scripts. If new sites are cloned from a saved
    PnP site template (.pnp/.xml) or a list template instead, inspect that file's
    <pnp:ContentTypes> / list <ContentTypeBinding> entries directly.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso-admin.sharepoint.com"
    ./scripts/content-types/Get-ProvisioningSources.ps1 -Match "LR|content ?type"

.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPSiteDesign.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPSiteScript.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPSiteDesignRights.html
#>
[CmdletBinding()]
param(
    # Regex to highlight in site-script JSON.
    [string] $Match = "LR|addContentType|createSPList"
)

Write-Output "=== Registered site designs ==="
$designs = Get-PnPSiteDesign
$designs | Select-Object Title, Id, SiteScriptIds, IsDefault, WebTemplate |
    Format-Table -AutoSize | Out-String | Write-Output

Write-Output "`n=== Site scripts referenced by those designs ==="
foreach ($design in $designs) {
    foreach ($scriptId in $design.SiteScriptIds) {
        $script = Get-PnPSiteScript -Identity $scriptId
        Write-Output "`n--- Design '$($design.Title)' -> Script '$($script.Title)' ($scriptId) ---"
        $json = $script.Content
        # Highlight suspect lines so the culprit is obvious.
        foreach ($line in ($json -split "`n")) {
            if ($line -match $Match) {
                Write-Output ">>> $line"
            }
            else {
                Write-Output "    $line"
            }
        }
    }
}

Write-Output "`nTip: any '>>>' line above is a site-script action worth removing/updating."
