<#
.SYNOPSIS
    Self-contained: list content types PUSHED to the LRProjects hub (read-only).

.DESCRIPTION
    The "push content types to a hub" feature (Syntex) is what auto-adds content
    types + auto-creates views + hijacks the default view on every hub-joined site.
    It is configured per content type via the property associatedHubsUrls, NOT in
    the site design. This script reads, via Microsoft Graph, every content type in
    the Content Type Gallery (backed by /sites/contenttypehub) and prints those
    whose associatedHubsUrls include the target hub.

    The un-push step (a separate script) re-POSTs associateWithHubSites with the
    hub removed. We list first so we can see the exact canonical hub URL to remove.

    Requires the connected Entra app to have Graph 'Sites.Read.All' (to read) and,
    later, 'Sites.Manage.All' (to un-push). Syntex license must be present.

.LINK
    https://learn.microsoft.com/en-us/microsoft-365/syntex/push-content-type-to-hub
.LINK
    https://learn.microsoft.com/en-us/graph/api/contenttype-associatewithhubsites?view=graph-rest-1.0
.LINK
    https://pnp.github.io/powershell/cmdlets/Invoke-PnPGraphMethod.html
#>
[CmdletBinding()]
param(
    [string] $ConnectUrl = "https://lonerganresearch.sharepoint.com",
    [string] $ClientId   = $env:ENTRAID_CLIENT_ID,
    # Content Type Gallery is backed by the content type hub site.
    [string] $CtHubHost  = "lonerganresearch.sharepoint.com",
    [string] $CtHubPath  = "/sites/contenttypehub",
    # The target hub's site-collection GUID (associatedHubsUrls use Graph-id URLs,
    # NOT friendly names). LRProjects = 7b9556fd-4125-41ef-99ea-83c2f140162e.
    [string] $HubMatch   = "7b9556fd-4125-41ef-99ea-83c2f140162e"
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ClientId)) {
    throw "No ClientId. Set `$env:ENTRAID_CLIENT_ID or pass -ClientId."
}

Connect-PnPOnline -Url $ConnectUrl -Interactive -ClientId $ClientId

# 1. Resolve the content type hub site id.
$siteResp = Invoke-PnPGraphMethod -Url ("v1.0/sites/${CtHubHost}:${CtHubPath}" + '?$select=id,webUrl')
$ctHubId = $siteResp.id
Write-Output "Content Type Gallery site: $($siteResp.webUrl)"
Write-Output "Site id: $ctHubId`n"

# 2. Page through all content types, selecting the push property.
$rows = New-Object System.Collections.Generic.List[object]
$next = "v1.0/sites/$ctHubId/contentTypes?" + '$select=id,name,associatedHubsUrls&$top=100'
while ($next) {
    $resp = Invoke-PnPGraphMethod -Url $next
    foreach ($ct in $resp.value) {
        $hubs = @($ct.associatedHubsUrls)
        if ($hubs.Count -gt 0) {
            $rows.Add([PSCustomObject]@{
                    Name          = $ct.name
                    Id            = $ct.id
                    PushedToTarget = [bool]($hubs | Where-Object { $_ -match [regex]::Escape($HubMatch) })
                    AssociatedHubs = ($hubs -join " | ")
                })
        }
    }
    $next = $resp.'@odata.nextLink'   # follow paging until exhausted
}

Write-Output "=== Content types with ANY hub push (target='$HubMatch' flagged) ==="
$rows | Sort-Object -Property @{ Expression = "PushedToTarget"; Descending = $true }, Name |
    Format-Table Name, PushedToTarget, AssociatedHubs -AutoSize | Out-String | Write-Output

$targetCount = ($rows | Where-Object { $_.PushedToTarget }).Count
Write-Output "`nPushed to '$HubMatch': $targetCount content type(s)."
Write-Output "If associatedHubs is blank for known-pushed CTs, the property may need the beta endpoint - tell me and I'll switch it."
