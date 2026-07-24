<#
.SYNOPSIS
    Restore the default view and delete content-type-named views from libraries.

.DESCRIPTION
    Paste-and-run. Fixes libraries where an old flow created one view per content
    type (e.g. "00. LR Basic Word Document", "01.Administration...") and set the
    content-type view as the library DEFAULT. Per library it:
      1. Sets -DefaultViewName ("All Documents") back as the default view.
         (Required first: SharePoint will NOT delete the current default view.)
      2. Deletes every non-hidden, non-personal view whose title matches
         -ViewNamePattern (defaults to the "NN." content-type naming).

    ALWAYS dry-run first with -WhatIf, eyeball the "Would remove" list, then re-run
    without -WhatIf to apply.

.EXAMPLE
    ./Repair-LibraryViews.ps1 -SiteUrl "https://lonerganresearch.sharepoint.com/sites/SomeProject" -WhatIf
    ./Repair-LibraryViews.ps1 -SiteUrl "https://lonerganresearch.sharepoint.com/sites/SomeProject"

.LINK
    https://pnp.github.io/powershell/cmdlets/Set-PnPView.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Remove-PnPView.html
.LINK
    https://learn.microsoft.com/previous-versions/office/sharepoint-server/ms469089(v=office.15)
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string] $SiteUrl,
    [string] $ClientId = $env:ENTRAID_CLIENT_ID,

    # Libraries to repair. Empty = all visible document libraries.
    [string[]] $Libraries = @("ActiveJobs", "ArchivedJobs", "Documents"),

    # The view that should be the default.
    [string] $DefaultViewName = "All Documents",

    # Titles matching this regex are deleted. "^\d{2}[.\s]" = the "00.", "01.",
    # "07." content-type view names; it does NOT match All/Merge/Relink Documents.
    [string] $ViewNamePattern = "^\d{2}[.\s]"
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
    Write-Output "`n== [$($lib.Title)] =="
    $views = Get-PnPView -List $lib.Title

    # 1. Make the wanted view default (must happen before deleting the old default).
    $wanted = $views | Where-Object { $_.Title -eq $DefaultViewName } | Select-Object -First 1
    if (-not $wanted) {
        Write-Warning "  '$DefaultViewName' not found; skipping default reset (deletion of the current default will fail)."
    }
    elseif (-not (Get-Prop $wanted "DefaultView")) {
        if ($PSCmdlet.ShouldProcess("$($lib.Title)", "Set default view -> '$DefaultViewName'")) {
            Set-PnPView -List $lib.Title -Identity $DefaultViewName -Values @{ DefaultView = $true }
        }
        else {
            Write-Output "  Would set default view -> '$DefaultViewName'"
        }
    }
    else {
        Write-Output "  Default view already '$DefaultViewName'."
    }

    # 2. Delete content-type-named views.
    $targets = $views | Where-Object {
        $_.Title -match $ViewNamePattern -and
        -not (Get-Prop $_ "Hidden") -and
        -not (Get-Prop $_ "PersonalView")
    }
    foreach ($v in $targets) {
        if ($PSCmdlet.ShouldProcess("$($lib.Title)/$($v.Title)", "Remove view")) {
            try { Remove-PnPView -List $lib.Title -Identity $v.Title -Force }
            catch { Write-Warning "  Could not remove '$($v.Title)': $($_.Exception.Message)" }
        }
        else {
            Write-Output "  Would remove view: '$($v.Title)'"
        }
    }
}

Write-Output "`nDone. Re-run Inspect-LibraryViews.ps1 to confirm."
