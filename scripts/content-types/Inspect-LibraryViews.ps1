<#
.SYNOPSIS
    Self-contained: list every view on each document library so we can see what
    is polluting them.

.DESCRIPTION
    Paste-and-run. Connects INTERACTIVELY to ONE site and, for each document
    library, prints every view with: DefaultView, Hidden, Personal, RowLimit, the
    columns (ViewFields), and the filter (ViewQuery). Extra/auto-generated views
    (e.g. one per content type) show up here.

    No -Includes is used (some PnP builds reject it); properties are read
    defensively so an unloaded property never aborts the run.

.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPView.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPList.html
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $SiteUrl,
    [string] $ClientId = $env:ENTRAID_CLIENT_ID,
    # Only inspect these libraries; leave empty to inspect all document libraries.
    [string[]] $Libraries = @("ActiveJobs", "ArchivedJobs", "Documents")
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ClientId)) {
    throw "No ClientId. Set `$env:ENTRAID_CLIENT_ID or pass -ClientId."
}
function Get-Prop($obj, $name) { try { $v = $obj.$name; return $v } catch { return $null } }

Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId

$libs = Get-PnPList | Where-Object { $_.BaseTemplate -eq 101 -and -not $_.Hidden }
if ($Libraries.Count -gt 0) {
    $libs = $libs | Where-Object { $Libraries -contains $_.Title }
}

foreach ($lib in $libs) {
    Write-Output "`n========== [$($lib.Title)] =========="
    $views = Get-PnPView -List $lib.Title
    Write-Output "View count: $($views.Count)"

    $summary = foreach ($v in $views) {
        [PSCustomObject]@{
            Title    = $v.Title
            Default  = (Get-Prop $v "DefaultView")
            Hidden   = (Get-Prop $v "Hidden")
            Personal = (Get-Prop $v "PersonalView")
            RowLimit = (Get-Prop $v "RowLimit")
        }
    }
    $summary | Format-Table -AutoSize | Out-String | Write-Output

    # Detail: columns + filter for each view (helps spot content-type-driven views).
    foreach ($v in $views) {
        $fields = (Get-Prop $v "ViewFields") -join ", "
        $query = Get-Prop $v "ViewQuery"
        Write-Output "  -- '$($v.Title)'"
        Write-Output "     Fields: $fields"
        if ($query) { Write-Output "     Query : $query" }
    }
}
