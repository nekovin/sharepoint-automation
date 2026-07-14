<#
.SYNOPSIS
    Bulk-update document library item metadata from a CSV.

.DESCRIPTION
    Reads a CSV where each row has a FileRef (server-relative URL) plus one column
    per field to set, and applies the values with Set-PnPListItem. Use -WhatIf to
    preview.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso.sharepoint.com/sites/Marketing"
    ./scripts/content/Set-BulkFileMetadata.ps1 -List "Documents" -CsvPath ./updates.csv -WhatIf

    # updates.csv:
    # FileRef,Status,Owner
    # /sites/Marketing/Shared Documents/plan.docx,Approved,you@contoso.com

.LINK
    https://pnp.github.io/powershell/cmdlets/Set-PnPListItem.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Get-PnPListItem.html
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string] $List,
    [Parameter(Mandatory)][string] $CsvPath
)

$rows = Import-Csv -Path $CsvPath
foreach ($row in $rows) {
    $item = Get-PnPListItem -List $List -PageSize 500 | Where-Object { $_.FieldValues.FileRef -eq $row.FileRef } | Select-Object -First 1
    if (-not $item) {
        Write-Warning "Not found: $($row.FileRef)"
        continue
    }

    $values = @{}
    foreach ($prop in $row.PSObject.Properties.Name | Where-Object { $_ -ne "FileRef" }) {
        $values[$prop] = $row.$prop
    }

    if ($PSCmdlet.ShouldProcess($row.FileRef, "Set metadata: $($values.Keys -join ', ')")) {
        Set-PnPListItem -List $List -Identity $item.Id -Values $values | Out-Null
    }
}
