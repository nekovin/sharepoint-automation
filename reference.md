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

## Quality tooling

- PSScriptAnalyzer rules — https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/rules/readme
- pre-commit — https://pre-commit.com/
- gitleaks — https://github.com/gitleaks/gitleaks

## Other tooling

- CLI for Microsoft 365 — https://pnp.github.io/cli-microsoft365/
- PnP Framework (.NET) — https://github.com/pnp/pnpframework
- PnP Core SDK (.NET) — https://pnp.github.io/pnpcore/
- SharePoint site provisioning (PnP templates) — https://pnp.github.io/powershell/cmdlets/Invoke-PnPSiteTemplate.html
