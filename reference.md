# Reference

Official documentation for technical topics used in this project. Read these before/while working.

## PnP PowerShell (v3)

- Authentication overview — https://pnp.github.io/powershell/articles/authentication.html
- Register an Entra ID app (app-only) — https://pnp.github.io/powershell/articles/registerapplication.html
- `Register-PnPEntraIDApp` (app-only, cert) — https://pnp.github.io/powershell/cmdlets/Register-PnPEntraIDApp.html
- `Register-PnPEntraIDAppForInteractiveLogin` — https://pnp.github.io/powershell/cmdlets/Register-PnPEntraIDAppForInteractiveLogin.html
- Set a default Client ID (env var) — https://pnp.github.io/powershell/articles/defaultclientid.html
- Cmdlet index — https://pnp.github.io/powershell/cmdlets/
- Install / getting started — https://pnp.github.io/powershell/

## Key breaking change (context)

- The multi-tenant "PnP Management Shell" Entra app was deleted 2024-09-09; you must register your own app and pass `-ClientId`. Background: https://office365itpros.com/2024/08/29/pnp-powershell-changes-app/

## Cmdlets used in scripts/

- `Connect-PnPOnline` — https://pnp.github.io/powershell/cmdlets/Connect-PnPOnline.html
- `New-PnPSite` — https://pnp.github.io/powershell/cmdlets/New-PnPSite.html
- `New-PnPList` — https://pnp.github.io/powershell/cmdlets/New-PnPList.html
- `Add-PnPField` — https://pnp.github.io/powershell/cmdlets/Add-PnPField.html
- `Get-PnPGroup` — https://pnp.github.io/powershell/cmdlets/Get-PnPGroup.html
- `Get-PnPGroupPermissions` — https://pnp.github.io/powershell/cmdlets/Get-PnPGroupPermissions.html
- `Set-PnPListItem` — https://pnp.github.io/powershell/cmdlets/Set-PnPListItem.html
- `Get-PnPListItem` — https://pnp.github.io/powershell/cmdlets/Get-PnPListItem.html

### Content types & hub / site-design provisioning

- `Get-PnPContentType` — https://pnp.github.io/powershell/cmdlets/Get-PnPContentType.html
- `Get-PnPContentTypePublishingHubUrl` — https://pnp.github.io/powershell/cmdlets/Get-PnPContentTypePublishingHubUrl.html
- `Set-PnPDefaultContentTypeToList` (fixes the New button) — https://pnp.github.io/powershell/cmdlets/Set-PnPDefaultContentTypeToList.html
- `Remove-PnPContentTypeFromList` — https://pnp.github.io/powershell/cmdlets/Remove-PnPContentTypeFromList.html
- `Remove-PnPContentType` (site gallery) — https://pnp.github.io/powershell/cmdlets/Remove-PnPContentType.html
- `Get-PnPHubSite` — https://pnp.github.io/powershell/cmdlets/Get-PnPHubSite.html
- `Get-PnPSiteDesign` — https://pnp.github.io/powershell/cmdlets/Get-PnPSiteDesign.html
- `Get-PnPSiteScript` / `Set-PnPSiteScript` — https://pnp.github.io/powershell/cmdlets/Get-PnPSiteScript.html
- Site design JSON schema (verbs: createSPList, addContentType, addSiteColumn…) — https://learn.microsoft.com/sharepoint/dev/declarative-customization/site-design-json-schema
- `Get-PnPView` / `Set-PnPView` / `Remove-PnPView` — https://pnp.github.io/powershell/cmdlets/Get-PnPView.html
- SPView properties (DefaultView, RowLimit, ViewQuery…) — https://learn.microsoft.com/previous-versions/office/sharepoint-server/ms469089(v=office.15)
- Deleting a hub-published content type orphans copies (background) — https://learn.microsoft.com/troubleshoot/sharepoint/administration/deleting-content-type-from-hub

### Push content types to a hub (THE root cause of auto-views)

- Push content types to a hub (feature; auto-adds CTs + auto-creates views + changes default view) — https://learn.microsoft.com/en-us/microsoft-365/syntex/push-content-type-to-hub
- Graph `contentType: associateWithHubSites` (set/replace pushed hubs; empty = un-push) — https://learn.microsoft.com/en-us/graph/api/contenttype-associatewithhubsites?view=graph-rest-1.0
- Graph `contentType` resource (`associatedHubsUrls` property) — https://learn.microsoft.com/en-us/graph/api/resources/contenttype
- `Invoke-PnPGraphMethod` (call Graph from PnP) — https://pnp.github.io/powershell/cmdlets/Invoke-PnPGraphMethod.html
- `Join-MgSiteContentTypeWithHubSite` (Graph SDK equivalent) — https://learn.microsoft.com/en-us/powershell/module/microsoft.graph.sites/join-mgsitecontenttypewithhubsite
- `Get-PnPGraphAccessToken` (token for direct Invoke-RestMethod Graph calls) — https://pnp.github.io/powershell/cmdlets/Get-PnPGraphAccessToken.html
- `Set-PnPTenantSite` (`-Owners` = add secondary site collection admins) — https://pnp.github.io/powershell/cmdlets/Set-PnPTenantSite.html
- `Remove-PnPSiteCollectionAdmin` — https://pnp.github.io/powershell/cmdlets/Remove-PnPSiteCollectionAdmin.html

## PowerShell language

- `$PSCommandPath` / automatic variables — https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_automatic_variables
- `Split-Path` — https://learn.microsoft.com/powershell/module/microsoft.powershell.management/split-path

## Quality tooling

- PSScriptAnalyzer rules — https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/rules/readme
- pre-commit — https://pre-commit.com/
- gitleaks — https://github.com/gitleaks/gitleaks

## Other tooling

- CLI for Microsoft 365 — https://pnp.github.io/cli-microsoft365/
- PnP Framework (.NET) — https://github.com/pnp/pnpframework
- PnP Core SDK (.NET) — https://pnp.github.io/pnpcore/
- SharePoint site provisioning (PnP templates) — https://pnp.github.io/powershell/cmdlets/Invoke-PnPSiteTemplate.html
