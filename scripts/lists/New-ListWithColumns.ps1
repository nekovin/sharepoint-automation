<#
.SYNOPSIS
    Create a list and add typed columns to it.

.DESCRIPTION
    Creates a generic list (if missing) then adds fields defined in a hashtable
    array. Idempotent-ish: skips the list creation if it already exists.

.EXAMPLE
    . ./scripts/_shared/Connect-Tenant.ps1
    Connect-Tenant -Url "https://contoso.sharepoint.com/sites/Marketing"
    ./scripts/lists/New-ListWithColumns.ps1 -ListName "Campaigns"

.LINK
    https://pnp.github.io/powershell/cmdlets/New-PnPList.html
.LINK
    https://pnp.github.io/powershell/cmdlets/Add-PnPField.html
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string] $ListName
)

# Define your schema here. Type is a Microsoft.SharePoint.Client.FieldType value.
$columns = @(
    @{ DisplayName = "Owner";      InternalName = "CampaignOwner"; Type = "Text" }
    @{ DisplayName = "Start Date"; InternalName = "StartDate";     Type = "DateTime" }
    @{ DisplayName = "Budget";     InternalName = "Budget";        Type = "Currency" }
)

$existing = Get-PnPList -Identity $ListName -ErrorAction SilentlyContinue
if (-not $existing) {
    if ($PSCmdlet.ShouldProcess($ListName, "Create list")) {
        New-PnPList -Title $ListName -Template GenericList -OnQuickLaunch | Out-Null
    }
}

foreach ($col in $columns) {
    $field = Get-PnPField -List $ListName -Identity $col.InternalName -ErrorAction SilentlyContinue
    if (-not $field -and $PSCmdlet.ShouldProcess("$ListName/$($col.InternalName)", "Add column")) {
        Add-PnPField -List $ListName -DisplayName $col.DisplayName -InternalName $col.InternalName -Type $col.Type -AddToDefaultView | Out-Null
    }
}
