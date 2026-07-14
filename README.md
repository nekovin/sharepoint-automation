# sharepoint-site-automation

A knowledge repository of reusable **PnP PowerShell v3** scripts for SharePoint
Online automation, run interactively.

## Prerequisites

- **PowerShell 7.4+** (`pwsh`). Windows PowerShell 5.1 is not supported by PnP v3.
- **PnP.PowerShell**: `Install-Module PnP.PowerShell -Scope CurrentUser`
- **Your own Entra ID app** — mandatory since 2024-09-09 (the shared PnP
  Management Shell app was removed). Register once:

  ```powershell
  Register-PnPEntraIDAppForInteractiveLogin -ApplicationName "PnP-Automation" -Tenant "contoso.onmicrosoft.com"
  ```

  Then export the client ID so scripts pick it up automatically:

  ```powershell
  $env:ENTRAID_CLIENT_ID = "<application-client-id>"
  $env:ENTRAID_TENANT    = "contoso.onmicrosoft.com"   # optional
  ```

## Usage

Every script assumes an active connection made via the shared helper:

```powershell
. ./scripts/_shared/Connect-Tenant.ps1
Connect-Tenant -Url "https://contoso.sharepoint.com/sites/Marketing"

./scripts/lists/New-ListWithColumns.ps1 -ListName "Campaigns"
```

State-changing scripts support `-WhatIf` — preview before running for real.

## Layout

| Path | Purpose |
|---|---|
| `scripts/_shared/` | Connection + common helpers |
| `scripts/provisioning/` | Sites, hubs, templates |
| `scripts/lists/` | Lists, libraries, columns, content types |
| `scripts/permissions/` | Groups, sharing, governance reports |
| `scripts/content/` | Files, metadata, bulk operations |

## Quality gates

- **pre-commit** (`pre-commit run --all-files`) — whitespace, EOF, YAML, secret scan.
- **CI** — PSScriptAnalyzer lint over `scripts/` (see `.github/workflows/ci.yml`).

See `reference.md` for official documentation links.
