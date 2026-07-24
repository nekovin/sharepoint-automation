<#
.SYNOPSIS
    Clean a site's libraries: delete leftover content-type views AND unbind the LR
    content types (clears both the polluted views and the New menu).

.DESCRIPTION
    Self-contained, ONE site. Does two cleanups per document library:
      VIEWS  - sets -DefaultViewName ("All Documents") as default, then deletes
               non-hidden/non-personal views matching -ViewNamePattern (the "NN."
               content-type views). Skipped if already clean.
      BINDINGS - removes content types whose Group starts with "LR" OR whose Name
               starts with a numeric prefix ("00." / "1."), resetting the default
               content type to "Document" first. This is what clears the New menu;
               un-pushing from the hub never strips bindings from existing libraries.

    "Document" and "Folder" are never touched. ALWAYS -WhatIf first. A binding
    removal fails if items still use that content type - those are reported.

.EXAMPLE
    ./Remove-BoundContentTypesFromLibraries.ps1 -SiteUrl "https://lonerganresearch.sharepoint.com/sites/testbytestuser" -WhatIf
    ./Remove-BoundContentTypesFromLibraries.ps1 -SiteUrl "https://lonerganresearch.sharepoint.com/sites/testbytestuser"

.LINK
    https://pnp.github.io/powershell/cmdlets/Remove-PnPContentTypeFromList.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Set-PnPDefaultContentTypeToList.html
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string] $SiteUrl,
    [string] $ClientId        = $env:ENTRAID_CLIENT_ID,
    [string] $FallbackDefault = "Document",
    # A CT is a target if Group matches this OR Name matches -NamePattern.
    [string] $GroupPattern    = "^LR",
    [string] $NamePattern     = "^\d+[.\s]",
    # View cleanup.
    [string] $DefaultViewName = "All Documents",
    [string] $ViewNamePattern = "^\d+[.\s]"
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($ClientId)) {
    throw "No ClientId. Set `$env:ENTRAID_CLIENT_ID or pass -ClientId."
}
function Test-Target($ct) {
    ($ct.Group -and $ct.Group -match $GroupPattern) -or ($ct.Name -match $NamePattern)
}
function Get-Prop($obj, $name) { try { $v = $obj.$name; return $v } catch { return $null } }

Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $ClientId

$libs = Get-PnPList | Where-Object { $_.BaseTemplate -eq 101 -and -not $_.Hidden }
foreach ($lib in $libs) {
    Write-Output "[$($lib.Title)]"

    # --- VIEWS: reset default, delete content-type views ------------------
    $views = Get-PnPView -List $lib.Title
    $wanted = $views | Where-Object { $_.Title -eq $DefaultViewName } | Select-Object -First 1
    if ($wanted -and -not (Get-Prop $wanted "DefaultView")) {
        if ($PSCmdlet.ShouldProcess("$($lib.Title)", "Set default view -> '$DefaultViewName'")) {
            Set-PnPView -List $lib.Title -Identity $DefaultViewName -Values @{ DefaultView = $true }
        }
        else { Write-Output "  would set default view -> '$DefaultViewName'" }
    }
    $viewTargets = $views | Where-Object {
        $_.Title -match $ViewNamePattern -and -not (Get-Prop $_ "Hidden") -and -not (Get-Prop $_ "PersonalView")
    }
    foreach ($v in $viewTargets) {
        if ($PSCmdlet.ShouldProcess("$($lib.Title)/$($v.Title)", "Remove view")) {
            try { Remove-PnPView -List $lib.Title -Identity $v.Title -Force }
            catch { Write-Warning "  could not remove view '$($v.Title)': $($_.Exception.Message)" }
        }
        else { Write-Output "  would remove view: '$($v.Title)'" }
    }

    # --- BINDINGS: unbind content types (clears the New menu) --------------
    $listCts = Get-PnPContentType -List $lib.Title
    $targets = @($listCts | Where-Object { Test-Target $_ })
    if (-not $targets) { continue }

    Write-Output "  unbinding $($targets.Count) CT(s): $($targets.Name -join ', ')"

    # If the default (first) content type is a target, reset default first.
    if ($listCts.Count -gt 0 -and (Test-Target $listCts[0])) {
        $fallback = $listCts | Where-Object { $_.Name -eq $FallbackDefault } | Select-Object -First 1
        if ($fallback -and $PSCmdlet.ShouldProcess("$($lib.Title)", "Set default CT -> '$FallbackDefault'")) {
            Set-PnPDefaultContentTypeToList -List $lib.Title -ContentType $FallbackDefault
        }
        elseif (-not $fallback) {
            Write-Warning "  '$FallbackDefault' not bound to '$($lib.Title)'; cannot reset default."
        }
    }

    foreach ($ct in $targets) {
        if ($PSCmdlet.ShouldProcess("$($lib.Title)/$($ct.Name)", "Remove content type from library")) {
            try { Remove-PnPContentTypeFromList -List $lib.Title -ContentType $ct.Name }
            catch { Write-Warning "  could not remove '$($ct.Name)' (items may still use it): $($_.Exception.Message)" }
        }
        else { Write-Output "  would remove: '$($ct.Name)'" }
    }
}

Write-Output "`nDone. The New menu should now show only Document/Folder."
