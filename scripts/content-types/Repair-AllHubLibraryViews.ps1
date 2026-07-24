<#
.SYNOPSIS
    Sweep EVERY site joined to the LRProjects hub and repair library views,
    self-elevating to site collection admin first so no site 403s.

.DESCRIPTION
    Paste-and-run. Enumerates all site collections associated with the hub, then
    for each site:
      0. (if -ElevateSelf) adds YOU as a secondary site collection admin via the
         tenant admin connection, so libraries are reachable (fixes 403 Forbidden).
      1. Sets -DefaultViewName ("All Documents") as the default view (if present).
      2. Deletes non-hidden, non-personal views whose title matches -ViewNamePattern
         (the "NN." content-type view names, e.g. "00. LR Basic Word Document").

    Uses explicit connection objects: one admin connection (for enumeration +
    elevation) and one per-site connection (for the repair). You log in once.

    ALWAYS dry-run with -WhatIf first. Per-site errors are caught; a summary prints
    at the end.

    NOTE: -ElevateSelf makes you site collection admin on EVERY swept site. That is
    a deliberate, broad permission change - it is what makes the repair reach every
    library. See the end-of-run note about removing yourself afterwards if desired.

.EXAMPLE
    ./Repair-AllHubLibraryViews.ps1 -WhatIf
    ./Repair-AllHubLibraryViews.ps1

.LINK
    https://pnp.github.io/powershell/cmdlets/Set-PnPTenantSite.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPTenantSite.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Remove-PnPView.html
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string] $AdminUrl = "https://lonerganresearch-admin.sharepoint.com",
    [string] $HubUrl   = "https://lonerganresearch.sharepoint.com/sites/LRProjects",
    # Any CONTENT site (not -admin) - used once to mint a reusable SharePoint token.
    [string] $ContentRootUrl = "https://lonerganresearch.sharepoint.com",
    [string] $ClientId = $env:ENTRAID_CLIENT_ID,

    # Add yourself as site collection admin per site before repairing (fixes 403s).
    [bool]   $ElevateSelf = $true,
    # UPN to elevate. Empty = auto-detect the signed-in user via Graph /me.
    [string] $Upn = "",

    [string[]] $Libraries       = @(),
    [string]   $DefaultViewName = "All Documents",
    [string]   $ViewNamePattern = "^\d{2}[.\s]",
    # Seconds to wait and retry once if the first connect 403s (admin-rights propagation).
    [int]      $RetryWaitSeconds = 20
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ClientId)) {
    throw "No ClientId. Set `$env:ENTRAID_CLIENT_ID or pass -ClientId."
}
function Get-Prop($obj, $name) { try { $v = $obj.$name; return $v } catch { return $null } }
function Format-Guid($g) { return ([string]$g).Trim('{', '}').ToLower() }

# Repairs one site (via its own connection); returns count of views removed.
function Repair-SiteViews {
    param($SiteTitle, $Conn)
    $removed = 0
    $libs = Get-PnPList -Connection $Conn | Where-Object { $_.BaseTemplate -eq 101 -and -not $_.Hidden }
    if ($Libraries.Count -gt 0) { $libs = $libs | Where-Object { $Libraries -contains $_.Title } }

    foreach ($lib in $libs) {
        $views = Get-PnPView -List $lib.Title -Connection $Conn

        $wanted = $views | Where-Object { $_.Title -eq $DefaultViewName } | Select-Object -First 1
        if ($wanted -and -not (Get-Prop $wanted "DefaultView")) {
            if ($PSCmdlet.ShouldProcess("$SiteTitle/$($lib.Title)", "Set default -> '$DefaultViewName'")) {
                Set-PnPView -List $lib.Title -Identity $DefaultViewName -Values @{ DefaultView = $true } -Connection $Conn
            }
            else { Write-Output "    would set default -> '$DefaultViewName' [$($lib.Title)]" }
        }

        $targets = $views | Where-Object {
            $_.Title -match $ViewNamePattern -and
            -not (Get-Prop $_ "Hidden") -and -not (Get-Prop $_ "PersonalView")
        }
        foreach ($v in $targets) {
            if ($PSCmdlet.ShouldProcess("$SiteTitle/$($lib.Title)/$($v.Title)", "Remove view")) {
                try { Remove-PnPView -List $lib.Title -Identity $v.Title -Force -Connection $Conn; $removed++ }
                catch { Write-Warning "    could not remove '$($v.Title)' [$($lib.Title)]: $($_.Exception.Message)" }
            }
            else { Write-Output "    would remove '$($v.Title)' [$($lib.Title)]" }
        }
    }
    return $removed
}

# --- Connections (two interactive logins total, then silent per site) -----
# Admin host and content host are different SharePoint resources, so each needs
# its own login. After that, we mint a CONTENT SharePoint token from $contentConn
# and reuse it via -AccessToken for every site: no further prompts.
$adminConn   = Connect-PnPOnline -Url $AdminUrl -Interactive -ClientId $ClientId -ReturnConnection
$contentConn = Connect-PnPOnline -Url $ContentRootUrl -Interactive -ClientId $ClientId -ReturnConnection

if ($ElevateSelf -and [string]::IsNullOrWhiteSpace($Upn)) {
    try { $Upn = (Invoke-PnPGraphMethod -Connection $adminConn -Url 'v1.0/me?$select=userPrincipalName').userPrincipalName }
    catch { throw "Could not auto-detect your UPN via Graph. Pass -Upn explicitly. ($($_.Exception.Message))" }
}
if ($ElevateSelf) { Write-Output "Elevating as site collection admin: $Upn`n" }

$hub = Get-PnPHubSite -Identity $HubUrl -Connection $adminConn
if (-not $hub) { throw "Hub not found: $HubUrl" }
$hubId = Format-Guid (Get-Prop $hub "SiteId")
if (-not $hubId) { $hubId = Format-Guid (Get-Prop $hub "ID") }
Write-Output "Hub '$($hub.Title)' SiteId: $hubId"

$empty = "00000000-0000-0000-0000-000000000000"
$sites = Get-PnPTenantSite -Detailed -Connection $adminConn | Where-Object {
    $h = Format-Guid $_.HubSiteId
    $h -eq $hubId -and $h -ne $empty
}
Write-Output "Sites joined to hub: $($sites.Count)`n"

# --- Sweep ----------------------------------------------------------------
$summary = New-Object System.Collections.Generic.List[object]
foreach ($site in $sites) {
    Write-Output "== $($site.Url) =="

    if ($ElevateSelf -and $PSCmdlet.ShouldProcess($site.Url, "Add $Upn as site collection admin")) {
        try { Set-PnPTenantSite -Identity $site.Url -Owners $Upn -Connection $adminConn }
        catch { Write-Warning "  elevate failed: $($_.Exception.Message)" }
    }

    # Retry once after a wait: first connect can 403 while admin rights propagate.
    # Connect with a reused SharePoint token (minted fresh from the refreshable
    # $contentConn each attempt) - no interactive prompt per site.
    $attempt = 0; $done = $false
    while (-not $done -and $attempt -lt 2) {
        $attempt++
        try {
            $spToken = Get-PnPAccessToken -ResourceTypeName SharePoint -Connection $contentConn
            $siteConn = Connect-PnPOnline -Url $site.Url -AccessToken $spToken -ReturnConnection
            $count = Repair-SiteViews -SiteTitle $site.Url -Conn $siteConn
            $summary.Add([PSCustomObject]@{ Site = $site.Url; ViewsRemoved = $count; Error = "" })
            $done = $true
        }
        catch {
            if ($attempt -lt 2) {
                Write-Warning "  attempt $attempt failed ($($_.Exception.Message)); waiting ${RetryWaitSeconds}s for admin rights to propagate..."
                Start-Sleep -Seconds $RetryWaitSeconds
            }
            else {
                Write-Warning "  FAILED: $($_.Exception.Message)"
                $summary.Add([PSCustomObject]@{ Site = $site.Url; ViewsRemoved = 0; Error = $_.Exception.Message })
            }
        }
    }
}

Write-Output "`n===== Summary ====="
$summary | Format-Table -AutoSize | Out-String | Write-Output
if ($ElevateSelf) {
    Write-Output "You were added as site collection admin on the swept sites. To remove yourself later, run per site:"
    Write-Output "  Remove-PnPSiteCollectionAdmin -Owners '$Upn'   (connected to each site)"
}
