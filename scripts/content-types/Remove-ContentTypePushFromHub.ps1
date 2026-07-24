<#
.SYNOPSIS
    Un-push content types from the LRProjects hub (the permanent fix).

.DESCRIPTION
    Self-contained. Removes the target hub from each content type's
    associatedHubsUrls via Graph's associateWithHubSites action, so the hub STOPS
    auto-adding the content type (and its auto-view / default-view hijack) to newly
    created libraries and newly joined sites.

    Only content types currently pushed to -TargetHubUrl are touched; pushes to
    OTHER hubs are preserved (re-POSTed unchanged). Existing libraries are NOT
    altered here (propagateToExistingLists=$false) - clean those with
    Repair-AllHubLibraryViews.ps1.

    ALWAYS run with -WhatIf first and read the per-content-type "would un-push"
    lines. Then re-run without -WhatIf.

    Requires Graph 'Sites.Manage.All' on the connected Entra app + a Syntex license.

.EXAMPLE
    ./Remove-ContentTypePushFromHub.ps1 -WhatIf
    ./Remove-ContentTypePushFromHub.ps1

.LINK
    https://learn.microsoft.com/en-us/graph/api/contenttype-associatewithhubsites?view=graph-rest-1.0
.LINK
    https://learn.microsoft.com/en-us/microsoft-365/syntex/push-content-type-to-hub
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string] $ConnectUrl   = "https://lonerganresearch.sharepoint.com",
    [string] $ClientId     = $env:ENTRAID_CLIENT_ID,
    [string] $CtHubHost    = "lonerganresearch.sharepoint.com",
    [string] $CtHubPath    = "/sites/contenttypehub",
    # The hub to STOP pushing to.
    [string] $TargetHubUrl = "https://lonerganresearch.sharepoint.com/sites/LRProjects",
    # Keep false: only stops FUTURE auto-adds; does not re-enforce on existing lists.
    [bool]   $PropagateToExistingLists = $false
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ClientId)) {
    throw "No ClientId. Set `$env:ENTRAID_CLIENT_ID or pass -ClientId."
}

Connect-PnPOnline -Url $ConnectUrl -Interactive -ClientId $ClientId

# 1. Resolve the content type hub site (where the CTs live) and the TARGET hub.
$ctHub = Invoke-PnPGraphMethod -Url ("v1.0/sites/${CtHubHost}:${CtHubPath}" + '?$select=id')
$ctHubId = $ctHub.id

# Parse "host,siteCollectionGuid,webGuid" from the target hub's Graph id.
$targetPath = ([uri]$TargetHubUrl).AbsolutePath        # e.g. /sites/LRProjects
$targetHub  = Invoke-PnPGraphMethod -Url ("v1.0/sites/${CtHubHost}:${targetPath}" + '?$select=id,webUrl')
$targetGuid = ($targetHub.id -split ",")[1]            # the site-collection GUID
Write-Output "Target hub: $($targetHub.webUrl)"
Write-Output "Target site-collection GUID: $targetGuid`n"
if ([string]::IsNullOrWhiteSpace($targetGuid)) { throw "Could not resolve target hub GUID from id '$($targetHub.id)'." }

# 2. Find every content type pushed to the target hub.
$changed = 0
$next = "v1.0/sites/$ctHubId/contentTypes?" + '$select=id,name,associatedHubsUrls&$top=100'
while ($next) {
    $resp = Invoke-PnPGraphMethod -Url $next
    foreach ($ct in $resp.value) {
        $hubs = @($ct.associatedHubsUrls)
        if ($hubs.Count -eq 0) { continue }

        $keep   = @($hubs | Where-Object { $_ -notmatch [regex]::Escape($targetGuid) })
        $remove = @($hubs | Where-Object { $_ -match    [regex]::Escape($targetGuid) })
        if ($remove.Count -eq 0) { continue }   # not pushed to target hub

        Write-Output "* '$($ct.name)'"
        Write-Output "    remove : $($remove -join ', ')"
        Write-Output "    keep   : $(if ($keep.Count) { $keep -join ', ' } else { '(none - un-pushed everywhere)' })"

        if ($PSCmdlet.ShouldProcess($ct.name, "Un-push from $TargetHubUrl")) {
            # POST directly with the Graph token: Invoke-PnPGraphMethod serializes
            # the body at depth 0, which fails on a NON-empty hubSiteUrls array
            # ("object cycle / max depth 0"). ConvertTo-Json -Depth 5 here is correct.
            $uri  = "https://graph.microsoft.com/v1.0/sites/$ctHubId/contentTypes/$($ct.id)/associateWithHubSites"
            # Build JSON by hand: under Windows PowerShell 5.1, @() | ConvertTo-Json
            # emits "" not [], so an "un-push everywhere" (empty keep) silently no-ops.
            $urlsJson = '[' + ((@($keep) | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) -join ',') + ']'
            $propJson = if ($PropagateToExistingLists) { 'true' } else { 'false' }
            $json     = '{"hubSiteUrls":' + $urlsJson + ',"propagateToExistingLists":' + $propJson + '}'
            try {
                Invoke-RestMethod -Method Post -Uri $uri -Body $json -ContentType "application/json" `
                    -Headers @{ Authorization = "Bearer $(Get-PnPGraphAccessToken)" } | Out-Null
                $changed++
            }
            catch { Write-Warning "    FAILED: $($_.Exception.Message)" }
        }
    }
    $next = $resp.'@odata.nextLink'
}

Write-Output "`nContent types un-pushed from target hub: $changed"
Write-Output "Next: run Repair-AllHubLibraryViews.ps1 to clean the views already created on existing sites."
