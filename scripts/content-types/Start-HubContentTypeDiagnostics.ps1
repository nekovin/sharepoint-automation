<#
.SYNOPSIS
    Self-contained: connect to LR tenant admin and dump the hub's site scripts.

.DESCRIPTION
    Everything is inlined (no dot-sourcing other files) so you can paste the whole
    script into a PowerShell tab and run it. Connects INTERACTIVELY to the
    SharePoint admin centre (needs SharePoint Administrator / Global Admin rights
    and $env:ENTRAID_CLIENT_ID), then prints the hub's site design + each site
    script's JSON, flagging the content-type actions with '>>>'.

.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPHubSite.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPSiteScript.html
#>
[CmdletBinding()]
param(
    [string] $AdminUrl = "https://lonerganresearch-admin.sharepoint.com",
    [string] $HubUrl   = "https://lonerganresearch.sharepoint.com/sites/LRProjects",
    [string] $ClientId = $env:ENTRAID_CLIENT_ID,
    [string] $Match    = "LR|addContentType|createSPList|contentTypes"
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($ClientId)) {
    throw "No ClientId. Set `$env:ENTRAID_CLIENT_ID or pass -ClientId (your Entra app registration)."
}

# 1. Connect interactively to the admin centre.
Connect-PnPOnline -Url $AdminUrl -Interactive -ClientId $ClientId

# 2. Resolve the hub's associated site design.
$hub = Get-PnPHubSite -Identity $HubUrl
if (-not $hub) { throw "No hub site found at $HubUrl" }

$siteDesignId = $hub.SiteDesignId
Write-Output "Hub: $($hub.Title)  SiteDesignId: $siteDesignId"
if ([string]::IsNullOrWhiteSpace($siteDesignId) -or $siteDesignId -eq [guid]::Empty.ToString()) {
    Write-Warning "This hub has no associated site design. The template is applied another way (check the flow, or a scheduled Invoke-PnPSiteTemplate)."
    return
}

$design = Get-PnPSiteDesign -Identity $siteDesignId
Write-Output "Design: $($design.Title)  Scripts: $($design.SiteScriptIds -join ', ')"

# 3. Dump each site script's JSON, highlighting suspect verbs.
foreach ($scriptId in $design.SiteScriptIds) {
    $script = Get-PnPSiteScript -Identity $scriptId
    Write-Output "`n===== Site script '$($script.Title)' ($scriptId) ====="
    $pretty = $script.Content | ConvertFrom-Json | ConvertTo-Json -Depth 20
    foreach ($line in ($pretty -split "`n")) {
        if ($line -match $Match) { Write-Output ">>> $line" } else { Write-Output "    $line" }
    }
}

Write-Output "`nAny '>>>' line is a candidate to remove. To save the raw JSON for editing:"
Write-Output "  (Get-PnPSiteScript -Identity <id>).Content | Set-Content ./hub-sitescript.json"
