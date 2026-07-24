<#
.SYNOPSIS
    Self-contained: find where "LR Word Document" lives on a freshly-created site.

.DESCRIPTION
    Paste-and-run. Connects INTERACTIVELY to ONE project site (set -SiteUrl to a
    recently created one that shows the problem) and reports:
      1. The Content Type Publishing Hub URL (is a hub still syndicating CTs?).
      2. Site content-type gallery: any CT whose Group/Name matches -Match, plus
         Sealed/ReadOnly if the installed PnP version exposes them (sealed usually
         == pushed from the hub).
      3. Each document library's bound content types + which is DEFAULT (New button).

    Reading the result:
      - LR CT in the SITE gallery + Sealed  -> still being PUBLISHED from the hub.
      - LR CT bound to ActiveJobs/ArchivedJobs -> also stamped onto the libraries.

.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPContentType.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPContentTypePublishingHubUrl.html
#>
[CmdletBinding()]
param(
    # A recently-created project site that has the problem. EDIT THIS.
    [Parameter(Mandatory)][string] $SiteUrl,
    [string] $ClientId = $env:ENTRAID_CLIENT_ID,
    [string] $Match    = "LR"
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ClientId)) {
    throw "No ClientId. Set `$env:ENTRAID_CLIENT_ID or pass -ClientId."
}
$rx = [regex]::new($Match, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
function Test-Suspect($ct) { $rx.IsMatch($ct.Name) -or ($ct.Group -and $rx.IsMatch($ct.Group)) }
# CSOM props like Sealed aren't always loaded; read them without throwing.
function Get-Prop($obj, $name) { try { $v = $obj.$name; return $v } catch { return "?" } }

Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId

# 1. Publishing hub
Write-Output "=== Content Type Publishing Hub ==="
try { Write-Output "Hub URL: $(Get-PnPContentTypePublishingHubUrl)" }
catch { Write-Warning "Could not read hub URL: $($_.Exception.Message)" }

# 2. Site content-type gallery (suspects)
Write-Output "`n=== Site content types matching '$Match' ==="
Get-PnPContentType |
    Where-Object { Test-Suspect $_ } |
    ForEach-Object {
        [PSCustomObject]@{
            Name     = $_.Name
            Id       = $_.Id.StringValue
            Group    = $_.Group
            Sealed   = (Get-Prop $_ "Sealed")
            ReadOnly = (Get-Prop $_ "ReadOnly")
        }
    } | Format-Table -AutoSize | Out-String | Write-Output

# 3. Document libraries: bound CTs + default (New button)
Write-Output "=== Document libraries: content types + default ==="
$libs = Get-PnPList | Where-Object { $_.BaseTemplate -eq 101 -and -not $_.Hidden }
foreach ($lib in $libs) {
    $listCts = Get-PnPContentType -List $lib.Title
    $default = if ($listCts) { $listCts[0].Name } else { "<none>" }
    Write-Output "`n[$($lib.Title)]  default/New = '$default'  (CTsEnabled=$($lib.ContentTypesEnabled))"
    $listCts | ForEach-Object {
        [PSCustomObject]@{ Name = $_.Name; Group = $_.Group; Suspect = (Test-Suspect $_) }
    } | Format-Table -AutoSize | Out-String | Write-Output
}
