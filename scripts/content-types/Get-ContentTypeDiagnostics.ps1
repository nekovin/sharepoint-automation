<#
.SYNOPSIS
    Diagnose where unwanted content types (e.g. "LR Word Document") come from.

.DESCRIPTION
    Read-only. For the connected site it reports:
      1. The Content Type Publishing Hub URL (are CTs syndicated from a hub?).
      2. Site content types, flagging any whose Group matches -GroupFilter, plus
         Sealed / ReadOnly / Hidden (published/sealed CTs usually can't be edited
         locally — a strong signal they came from the hub).
      3. For each document library: the bound content types, which one is DEFAULT
         (this drives the "New" button), and the New-menu order.

    Use the output to decide the fix:
      - CTs present in the hub + Sealed on the site  -> hub publishing (unpublish + remove).
      - CTs bound to libraries but NOT sealed         -> site design / template binding.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso.sharepoint.com/sites/SomeNewSite"
    ./scripts/content-types/Get-ContentTypeDiagnostics.ps1 -GroupFilter "LR" -OutFolder ./diag

.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPContentType.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPContentTypePublishingHubUrl.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPList.html
#>
[CmdletBinding()]
param(
    # Substring matched (case-insensitive) against a content type's Group or Name
    # to flag the suspects. "LR" catches the "LR Word Document" family.
    [string] $GroupFilter = "LR",

    # Optional folder to also drop CSVs into. Console output is always produced.
    [string] $OutFolder
)

function Test-Suspect([string] $text) {
    return $text -and ($text -match [regex]::Escape($GroupFilter))
}

# --- 1. Publishing hub ----------------------------------------------------
Write-Output "=== Content Type Publishing Hub ==="
try {
    $hubUrl = Get-PnPContentTypePublishingHubUrl
    Write-Output "Hub URL: $hubUrl"
    Write-Output "(Connect to that URL separately to see what is published.)"
}
catch {
    Write-Warning "Could not read publishing hub URL: $($_.Exception.Message)"
}

# --- 2. Site content types ------------------------------------------------
Write-Output "`n=== Site content types (suspects flagged) ==="
$siteCts = Get-PnPContentType -Includes "Group", "Sealed", "ReadOnly", "Hidden"
$siteRows = foreach ($ct in $siteCts) {
    [PSCustomObject]@{
        Name     = $ct.Name
        Id       = $ct.Id.StringValue
        Group    = $ct.Group
        Sealed   = $ct.Sealed
        ReadOnly = $ct.ReadOnly
        Hidden   = $ct.Hidden
        Suspect  = (Test-Suspect $ct.Group) -or (Test-Suspect $ct.Name)
    }
}
$siteRows | Sort-Object -Property @{ Expression = "Suspect"; Descending = $true }, Group, Name |
    Format-Table -AutoSize | Out-String | Write-Output

# --- 3. Document libraries and their New-button content types -------------
Write-Output "`n=== Document libraries: bound content types + default (New button) ==="
$libRows = New-Object System.Collections.Generic.List[object]
$libs = Get-PnPList | Where-Object { $_.BaseTemplate -eq 101 -and -not $_.Hidden }
foreach ($lib in $libs) {
    $listCts = Get-PnPContentType -List $lib.Title -Includes "Group"
    # The first content type in the collection is the default (top of the New menu).
    $defaultName = if ($listCts) { $listCts[0].Name } else { "<none>" }
    Write-Output "`n[$($lib.Title)]  default/New = '$defaultName'  (CTsEnabled=$($lib.ContentTypesEnabled))"
    $order = 0
    foreach ($ct in $listCts) {
        $order++
        $libRows.Add([PSCustomObject]@{
                Library   = $lib.Title
                NewOrder  = $order
                IsDefault = ($order -eq 1)
                Name      = $ct.Name
                Id        = $ct.Id.StringValue
                Group     = $ct.Group
                Suspect   = (Test-Suspect $ct.Group) -or (Test-Suspect $ct.Name)
            })
    }
}
$libRows | Format-Table -AutoSize | Out-String | Write-Output

# --- CSV export -----------------------------------------------------------
if ($OutFolder) {
    if (-not (Test-Path $OutFolder)) { New-Item -ItemType Directory -Path $OutFolder | Out-Null }
    $siteRows | Export-Csv (Join-Path $OutFolder "site-contenttypes.csv") -NoTypeInformation -Encoding UTF8
    $libRows  | Export-Csv (Join-Path $OutFolder "library-contenttypes.csv") -NoTypeInformation -Encoding UTF8
    Write-Output "`nCSVs written to $OutFolder"
}
