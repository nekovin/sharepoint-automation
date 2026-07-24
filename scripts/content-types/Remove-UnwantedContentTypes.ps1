<#
.SYNOPSIS
    Strip orphaned/unwanted content types from a site's libraries and gallery.

.DESCRIPTION
    Cleans up ONE connected site (run per site, or loop over sites). For each
    document library it:
      1. If a suspect content type is the default, resets the library default to
         "Document" (this repairs the "New" button).
      2. Removes each suspect content type from the library.
    Then it removes the suspect content types from the SITE content type gallery.

    "Suspect" = Group or Name matches -Match. Supports -WhatIf: ALWAYS dry-run first.

    Caveats:
      - Removing a content type from a library FAILS if existing items still use
        it. Those items are reported; re-stamp them to "Document" first, then rerun.
      - Orphaned CTs (hub parent deleted) are removed locally like any site CT.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso.sharepoint.com/sites/SomeSite"
    ./scripts/content-types/Remove-UnwantedContentTypes.ps1 -Match "LR" -WhatIf   # preview
    ./scripts/content-types/Remove-UnwantedContentTypes.ps1 -Match "LR"           # apply

.LINK
    https://pnp.github.io/powershell/cmdlets/Remove-PnPContentTypeFromList.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Set-PnPDefaultContentTypeToList.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Remove-PnPContentType.html
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    # Regex matched (case-insensitive) against each content type's Group and Name.
    [Parameter(Mandatory)][string] $Match,

    # The content type to fall back to as the library default. Must already be
    # bound to the library (Document is bound by default on doc libraries).
    [string] $FallbackDefault = "Document"
)

$rx = [regex]::new($Match, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
function Test-Suspect($ct) { $rx.IsMatch($ct.Name) -or ($ct.Group -and $rx.IsMatch($ct.Group)) }

# --- Libraries ------------------------------------------------------------
$libs = Get-PnPList | Where-Object { $_.BaseTemplate -eq 101 -and -not $_.Hidden }
foreach ($lib in $libs) {
    $listCts = Get-PnPContentType -List $lib.Title -Includes "Group"
    $suspects = @($listCts | Where-Object { Test-Suspect $_ })
    if (-not $suspects) { continue }

    Write-Output "[$($lib.Title)] suspects: $($suspects.Name -join ', ')"

    # If the default (first) CT is a suspect, reset default first so New works.
    if ($listCts.Count -gt 0 -and (Test-Suspect $listCts[0])) {
        $fallback = $listCts | Where-Object { $_.Name -eq $FallbackDefault } | Select-Object -First 1
        if ($fallback) {
            if ($PSCmdlet.ShouldProcess("$($lib.Title)", "Set default CT -> '$FallbackDefault'")) {
                Set-PnPDefaultContentTypeToList -List $lib.Title -ContentType $FallbackDefault
            }
        }
        else {
            Write-Warning "  '$FallbackDefault' is not bound to '$($lib.Title)'; bind it before rerunning or the New button stays broken."
        }
    }

    foreach ($ct in $suspects) {
        if ($PSCmdlet.ShouldProcess("$($lib.Title)/$($ct.Name)", "Remove CT from library")) {
            try {
                Remove-PnPContentTypeFromList -List $lib.Title -ContentType $ct.Name
            }
            catch {
                Write-Warning "  Could not remove '$($ct.Name)' from '$($lib.Title)' (items may still use it): $($_.Exception.Message)"
            }
        }
    }
}

# --- Site content type gallery -------------------------------------------
$siteSuspects = @(Get-PnPContentType -Includes "Group" | Where-Object { Test-Suspect $_ })
foreach ($ct in $siteSuspects) {
    if ($PSCmdlet.ShouldProcess("site/$($ct.Name)", "Remove CT from site gallery")) {
        try {
            Remove-PnPContentType -Identity $ct.Name -Force
        }
        catch {
            Write-Warning "Could not remove site CT '$($ct.Name)' (still bound to a list?): $($_.Exception.Message)"
        }
    }
}

Write-Output "Done. Re-run Get-ContentTypeDiagnostics.ps1 to confirm."
