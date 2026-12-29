#Requires -Version 7.0
<#
.SYNOPSIS
  Offline regression tests with mocked Azure commands; no Azure connection or Pester required.
  Testes de regressao offline com mocks; sem conexao ao Azure ou dependencia do Pester.
  Status assertions use UTF-8 CSV; console checks use ASCII markers only.
  Status validado pelo CSV UTF-8; verificacoes do console usam apenas marcadores ASCII.
.EXAMPLE
  pwsh -NoProfile -File .\scripts\Test-ArcWorkbookQueries.Tests.ps1
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidOverwritingBuiltInCmdlets', '', Justification = 'Intentional: -Worker mode replaces Write-Host, Invoke-WebRequest, Invoke-RestMethod, and Start-Sleep with offline mocks so the regression suite never touches the network, sleeps for real, or prints unstructured console output -- that substitution is the whole point of this harness.')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'The mocked Start-Sleep just logs a WAIT_SECONDS marker instead of sleeping for real; the New-Parameter/New-Query/New-ArmQuery test-fixture builders below return in-memory objects only.')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Console test runner: Write-Host is used deliberately for PASS/FAIL status and the -Worker mock of the real cmdlet, never for a function''s return value.')]
param(
  [switch]$Worker,
  [string]$Case,
  [string]$TestRoot
)

$ErrorActionPreference = 'Stop'
$harness = Join-Path $PSScriptRoot 'Test-ArcWorkbookQueries.ps1'

if ($Worker) {
  function Write-Host {
    param($Object, $ForegroundColor)
    if ($ForegroundColor -eq 'Red') { [Console]::WriteLine("<Red>$Object</Red>") }
    else { [Console]::WriteLine([string]$Object) }
  }
  function Get-AzContext { [pscustomobject]@{ Mock = $true } }
  function Get-AzSubscription { throw 'Unexpected subscription discovery' }
  function Get-AzAccessToken { throw 'Azure token requests are disabled in tests' }
  function Invoke-WebRequest { throw 'HTTP requests are disabled in tests' }
  function Invoke-RestMethod { throw 'HTTP requests are disabled in tests' }
  function Start-Sleep {
    param([int]$Seconds)
    [Console]::WriteLine("WAIT_SECONDS=$Seconds")
  }
  $script:retriedPage = $false
  $script:retried500 = $false
  function Search-AzGraph {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mock must accept -First/-Subscription/-SkipToken/-ErrorAction to match real Search-AzGraph call sites, even though this mock body only needs -Query.')]
    param($Query, $First, $Subscription, $SkipToken, $ErrorAction)
    if ($Query -eq 'fail-whitespace') { throw ('Mock error:' + (' ' * 500) + 'details') }
    if ($Query -like 'fail-*') { [Console]::WriteLine("FAILED_PARAMETER_QUERY=$Query"); throw "Mock error: $Query" }
    if ($Query -like 'derive:*') {
      [pscustomobject]@{ value = $Query.Substring(7) }
      if ($Case -eq 'override-dependent') { [pscustomobject]@{ value = 'second row' } }
    } elseif ($Query -like 'observe:*') {
      [Console]::WriteLine("OBSERVED=$($Query.Substring(8))")
      [pscustomobject]@{ value = $Query.Substring(8) }
    } elseif ($Query -eq 'extensions') {
      [pscustomobject]@{ Publisher = 'MockPublisher'; ExtensionType = 'MockType'; Location = 'MockLocation'; CatalogSubscription = '00000000-0000-0000-0000-000000000001'; CatalogMinInstalledRank = '1000020000000000' }
    } elseif ($Query -eq 'catalog-minimum:1.69') {
      [pscustomobject]@{ value = '-2'; selected = $false }
      [pscustomobject]@{ value = '-1'; selected = $true }
    } elseif ($Query -eq 'extension-versions:-1/1000020000000000') {
      [pscustomobject]@{ Version = '1.69' }
    } elseif ($Query -eq 'choices') {
      [pscustomobject]@{ value = 'first'; selected = $false }
      [pscustomobject]@{ value = 'chosen'; selected = $true }
    } elseif ($Query -eq 'ordinal-dropdown') {
      [pscustomobject][ordered]@{ id = 'stable-key'; value = 'Display label'; selected = $true }
    } elseif ($Query -eq 'apostrophe') {
      [pscustomobject]@{ value = "C:\O'Brien`t" }
    } elseif ($Query -eq 'multi-selected') {
      [pscustomobject]@{ value = 'linux'; selected = $true }
      [pscustomobject]@{ value = 'windows'; selected = $false }
    } elseif ($Case -like 'workbook-*') {
      [pscustomobject]@{ value = '1.69' }
    } elseif ($Query -ne 'empty') {
      [pscustomobject]@{ value = 'ok' }
    }
  }
  function Invoke-AzRestMethod {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Mock must accept -Method/-ErrorAction to match real Invoke-AzRestMethod call sites, even though this mock body does not need their values.')]
    param($Method, $Path, $Payload, $ErrorAction)
    if ($Path -like '/providers/Microsoft.ResourceGraph/resources?*') {
      $request = $Payload | ConvertFrom-Json
      $query = $request.query
      [Console]::WriteLine("ARG_CALL=$query")
      $data = @(Search-AzGraph -Query $query)
      $total = $data.Count; $truncated = $false; $skip = $null
      switch ($query) {
        'paged' {
          $data = @(if ($request.options.'$skipToken') { @{ value = 'third' } } else { @{ value = 'first' }; @{ value = 'second' } })
          $total = 3
          if (-not $request.options.'$skipToken') { $skip = 'page2'; $truncated = $true }
        }
        'incomplete' { $total = 1001; $truncated = $true }
        'retry-500' {
          # A transient 500 followed by a 200 must count as a Retry, not a 429 - OK_AFTER_429 would be misleading.
          if (-not $script:retried500) {
            $script:retried500 = $true
            return [pscustomobject]@{ StatusCode = 500; Content = '{"error":{"code":"InternalServerError"}}'; Headers = @{} }
          }
          $data = @(@{ value = 'ok' }); $total = 1
        }
        'retry-page' {
          if ($request.options.'$skipToken') {
            [Console]::WriteLine('ARG_PAGE=second')
            if (-not $script:retriedPage) {
              $script:retriedPage = $true
              return [pscustomobject]@{ StatusCode = 429; Content = '{"error":{"code":"TooManyRequests"}}'; Headers = @{ 'Retry-After' = @('7') } }
            }
            $data = @(@{ value = 'second' })
          } else {
            [Console]::WriteLine('ARG_PAGE=first')
            $data = @(@{ value = 'first' }); $skip = 'page2'; $truncated = $true
          }
          $total = 2
        }
        'exact-cap' {
          $offset = [int]$request.options.'$skipToken'
          $data = @(1..1000 | ForEach-Object { @{ value = $offset + $_ } }); $total = 10000
          if ($offset -lt 9000) { $skip = [string]($offset + 1000); $truncated = $true }
        }
        'repeated-token' { $total = 10000; $skip = 'repeat'; $truncated = $true }
      }
      $body = @{ count = $data.Count; totalRecords = $total; data = $data; resultTruncated = $truncated }
      if ($query -eq 'missing-count') { $body.Remove('count') }
      if ($skip) { $body.'$skipToken' = $skip }
      $headers = if ($query -eq 'scope-truncated') { @{ 'x-ms-tenant-subscription-limit-hit' = @('true') } } else { @{} }
      return [pscustomobject]@{ StatusCode = 200; Content = ($body | ConvertTo-Json -Depth 20); Headers = $headers }
    }
    [Console]::WriteLine("ARM_PATH=$Path")
    if ($Case -eq 'selection-drill-failure' -and $Path -like '*/selected/*') { throw 'Mock selected extension failure' }
    if ($Path -like '/fail-*') { throw "Mock error: $Path" }
    if ($Case -eq 'arm-nested-column') {
      return [pscustomobject]@{ StatusCode = 200; Content = '{"value":[{"properties":{"publisher":"contoso","version":"9.9"}}]}' }
    }
    if ($Case -eq 'arm-nonarray-value') {
      return [pscustomobject]@{ StatusCode = 200; Content = '{"value":{"x":1}}' }
    }
    if ($Case -eq 'arm-missing-value') {
      return [pscustomobject]@{ StatusCode = 200; Content = '{"osType":"windows"}' }
    }
    if ($Case -eq 'version-filter-semantic') {
      return [pscustomobject]@{ StatusCode = 200; Content = '{"value":[{"agentVersion":"1.10"},{"agentVersion":"1.5"}]}' }
    }
    if ($Case -match '^arm-catalog-(envelope|root)-(pt|en)$' -or $Case -eq 'arm-catalog-empty') {
      $array = '[{"properties":{"version":"1.2"}},{"properties":{"version":"1.10"}}]'
      $body = switch -Wildcard ($Case) {
        'arm-catalog-envelope-*' { '{"value":' + $array + '}' }
        'arm-catalog-root-*' { $array }
        'arm-catalog-empty' { '[]' }
      }
      return [pscustomobject]@{ StatusCode = 200; Content = $body }
    }
    if ($Case -in 'arm-array-paged-aggregate', 'arm-catalog-paged') {
      $body = @{ value = @(@{ properties = @{ version = $(if ($Path -like '/catalog*') { '1.68' } else { '1.69' }) } }) }
      if ($Path -like '/catalog*') { $body.nextLink = 'https://management.azure.com/next' }
      return [pscustomobject]@{ StatusCode = 200; Content = ($body | ConvertTo-Json -Depth 10) }
    }
    if ($Case -like 'arm-paging-*') {
      $body = @{ value = @(@{ value = 'first' }) }
      if ($Path -like '/catalog*' -or $Case -eq 'arm-paging-cycle') { $body.nextLink = 'https://management.azure.com/next' }
      return [pscustomobject]@{ StatusCode = 200; Content = ($body | ConvertTo-Json -Depth 10) }
    }
    [pscustomobject]@{
      StatusCode = 200
      Content = '{"osType":"windows","agentVersion":"1.69","downloadLink":"https://example.com/agent","value":[{"value":"1.69","agentVersion":"1.69","properties":{"version":"1.69"}}]}'
    }
  }
  function New-Parameter($Name, $Query, $Value, $QueryType = 1) {
    [pscustomobject]@{ name = $Name; type = 1; query = $Query; queryType = $QueryType; value = $Value }
  }
  function New-Query($Query, $Name = 'query') {
    [pscustomobject]@{ type = 3; name = $Name; content = @{ query = $Query; queryType = 1 } }
  }
  function New-ArmQuery($Path) {
    @{
      method = 'GET'; path = $Path; urlParams = @()
      transformers = @(@{
        settings = @{ tablePath = '$.value'; columns = @(@{ path = '$.value'; columnid = 'value' }) }
      })
    } | ConvertTo-Json -Depth 10 -Compress
  }

  $parameters = @()
  $items = @()
  $arguments = @{ MaxRetries = 0 }
  switch ($Case) {
    'success' { $items = @(New-Query -Query 'ok') }
    'empty-success' { $items = @(New-Query -Query 'empty') }
    'arg-paged' { $items = @(New-Query -Query 'paged') }
    'arg-retry-page' { $items = @(New-Query -Query 'retry-page'); $arguments.MaxRetries = 1 }
    'arg-retry-500' { $items = @(New-Query -Query 'retry-500'); $arguments.MaxRetries = 1 }
    'arg-incomplete' { $items = @(New-Query -Query 'incomplete') }
    'arg-incomplete-scope' { $items = @(New-Query -Query 'scope-truncated') }
    'arg-missing-count' { $items = @(New-Query -Query 'missing-count') }
    'arg-exact-cap' { $items = @(New-Query -Query 'exact-cap') }
    'arg-repeated-token' { $items = @(New-Query -Query 'repeated-token') }
    'arg-parameter-incomplete' { $parameters = @(New-Parameter -Name 'Incomplete' -Query 'incomplete') }
    'cached-query' {
      $items = @((New-Query -Query 'ok' -Name 'first'), (New-Query -Query 'ok' -Name 'second'))
      $arguments.CacheQueries = $true
    }
    'burst-cache-rejected' {
      # -Burst runspaces cannot see $queryCache; the combination must fail loudly, not silently report CacheHit=false.
      $items = @(New-Query -Query 'ok')
      $arguments.Burst = $true
      $arguments.CacheQueries = $true
    }
    'subset-combinations' {
      $parameters = @([pscustomobject]@{
        name = 'OsFilter'; type = 2; multiSelect = $true; quote = "'"; delimiter = ','
        value = @('value::all'); jsonData = '["windows","linux"]'; typeSettings = @{ selectAllValue = 'All' }
      })
      $items = @(New-Query -Query 'observe:{OsFilter}')
      $arguments.FilterCombos = 'Subsets'
    }
    'combo-dependent-recompute' {
      # A query-backed 'Always' parameter that reads {OsFilter} (like LatestSummary in the real workbook) must be
      # recomputed per filter combo, not stuck at the base ("All") value.
      $parameters = @(
        [pscustomobject]@{ name = 'OsFilter'; type = 2; multiSelect = $true; quote = "'"; delimiter = ','; value = @('value::all'); jsonData = '["windows","linux"]'; typeSettings = @{ selectAllValue = 'All' } },
        (New-Parameter -Name 'DerivedSummary' -Query 'derive:{OsFilter}')
      )
      $items = @(New-Query -Query 'observe:{DerivedSummary}')
      $arguments.FilterCombos = 'OneFactor'
    }
    'combo-dependency-chain' {
      $parameters = @(
        [pscustomobject]@{ name = 'OsFilter'; type = 2; quote = "'"; value = @('windows'); jsonData = '["linux"]' },
        (New-Parameter -Name 'Derived' -Query 'derive:{OsFilter}'),
        (New-Parameter -Name 'Final' -Query 'derive:resolved {Derived}'),
        (New-Parameter -Name 'Manual' -Query 'fail-{OsFilter}')
      )
      $items = @(New-Query -Query 'observe:{Final}/{Manual}')
      $arguments.FilterCombos = 'OneFactor'
      $arguments.SetParam = @{ Manual = 'manual' }
    }
    'combo-explosion-capped' {
      # Two filters x 51 selections (50 values + "All") = 2601 scenarios, over the overall cap, even though
      # neither filter alone exceeds any per-filter limit (that only applies to -FilterCombos Subsets).
      $optionsJson = (1..50 | ForEach-Object { "v$_" }) | ConvertTo-Json -Compress
      $parameters = @(
        [pscustomobject]@{ name = 'OsFilter'; type = 2; multiSelect = $true; quote = "'"; delimiter = ','; value = @('value::all'); jsonData = $optionsJson; typeSettings = @{ selectAllValue = 'All' } },
        [pscustomobject]@{ name = 'StatusFilter'; type = 2; multiSelect = $true; quote = "'"; delimiter = ','; value = @('value::all'); jsonData = $optionsJson; typeSettings = @{ selectAllValue = 'All' } }
      )
      $items = @(New-Query -Query 'observe:ok')
      $arguments.FilterCombos = 'Full'
    }
    'nested-language' {
      $items = @([pscustomobject]@{
        type = 12; conditionalVisibility = @{ parameterName = 'Language'; comparison = 'isEqualTo'; value = 'EN' }
        content = @{ items = @(New-Query -Query 'fail-hidden') }
      })
      $arguments.Language = 'PT'
    }
    'hidden-language-parameter-no-overwrite' {
      # A static parameter group hidden by Language must not leak its value even though it sits in a non-Always
      # tab (whose own tab-gating condition is legitimately not resolved yet at this stage).
      $items = @([pscustomobject]@{
        type = 12; conditionalVisibility = @{ parameterName = 'SelectedTab'; value = 'MockTab' }
        content = @{ items = @(
          [pscustomobject]@{ type = 9; conditionalVisibility = @{ parameterName = 'Language'; comparison = 'isEqualTo'; value = 'PT' }; content = @{ parameters = @(New-Parameter -Name 'Greeting' -Query $null -Value 'Oi') } },
          [pscustomobject]@{ type = 9; conditionalVisibility = @{ parameterName = 'Language'; comparison = 'isEqualTo'; value = 'EN' }; content = @{ parameters = @(New-Parameter -Name 'Greeting' -Query $null -Value 'Hello') } },
          (New-Query -Query 'observe:{Greeting}')
        ) }
      })
      $arguments.Language = 'PT'
    }
    'unsupported-comparison' {
      $items = @([pscustomobject]@{
        type = 12; conditionalVisibility = @{ parameterName = 'SelectedTab'; value = 'MockTab' }
        content = @{ items = @(
          [pscustomobject]@{ type = 3; name = 'query'; conditionalVisibility = @{ parameterName = 'Language'; comparison = 'isGreaterThan'; value = 'A' }; content = @{ query = 'ok'; queryType = 1 } }
        ) }
      })
    }
    { $_ -like 'arm-paging-*' } {
      $query = New-ArmQuery -Path '/catalog'
      if ($Case -ne 'arm-paging-get') {
        $query = $query.Replace('"GET"', '"GETARRAY"')
        if ($Case -ne 'arm-paging-envelope') { $query = $query.Replace('"tablePath":"$.value"', '"tablePath":"$[*]"') }
      }
      $items = @([pscustomobject]@{ type = 3; name = 'arm'; content = @{ queryType = 12; query = $query } })
    }
    'arm-array-single-page' {
      $query = (New-ArmQuery -Path '/single').Replace('"GET"', '"GETARRAY"').Replace('"tablePath":"$.value"', '"tablePath":"$[*]"')
      $parameters = @(New-Parameter -Name 'Catalog' -Query $query -Value '' -QueryType 12)
      $items = @(New-Query -Query 'observe:{Catalog}')
    }
    { $_ -in 'arm-array-aggregate','arm-array-paged-aggregate' } {
      $query = New-ArmQuery -Path $(if ($Case -eq 'arm-array-paged-aggregate') { '/catalog' } else { '/single' }) | ConvertFrom-Json -Depth 20
      $query.method = 'GETARRAY'
      $query.transformers[0].settings.tablePath = '$'
      $query.transformers[0].settings.columns[0].path = '$[*].properties.version'
      $parameters = @(New-Parameter -Name 'Catalog' -Query ($query | ConvertTo-Json -Depth 20 -Compress) -Value '' -QueryType 12)
      $items = @(New-Query -Query 'observe:{Catalog}')
    }
    { $_ -match '^arm-catalog-(envelope|root)-(pt|en)$' } {
      $suffix = if ($Case.EndsWith('-pt')) { '-pt-br' } else { '' }
      $sourcePath = Join-Path $PSScriptRoot "..\workbooks\arc-agent-support-workbook$suffix.json"
      $source = Get-Content -LiteralPath $sourcePath -Raw | ConvertFrom-Json -Depth 100
      $extensions = ($source.items | Where-Object name -eq 'tab-group-Extensions').content.items
      $catalog = ($extensions | Where-Object name -eq 'parameters-ext').content.parameters |
        Where-Object name -eq 'ExtAvailableJson'
      if (-not $catalog) { throw 'The shipped extension catalog parameter was not found.' }
      $parameters = @(
        New-Parameter -Name 'ExtSubscription' -Value 'fixture'
        New-Parameter -Name 'ExtLocation' -Value 'test-region'
        New-Parameter -Name 'ExtPublisher' -Value 'Fixture.Publisher'
        New-Parameter -Name 'ExtType' -Value 'FixtureExtension'
        New-Parameter -Name 'ExtApiVersion' -Value '2026-09-01'
        $catalog
      )
      $items = @(New-Query -Query 'observe:[{ExtAvailableJson}]')
    }
    { $_ -in 'arm-catalog-empty','arm-catalog-paged' } {
      $query = New-ArmQuery -Path '/catalog' | ConvertFrom-Json -Depth 20
      $query.method = 'GETARRAY'
      $query.transformers[0].settings.tablePath = '$'
      $query.transformers[0].settings.columns[0].path = '$..properties.version'
      $parameters = @(New-Parameter -Name 'Catalog' -Query ($query | ConvertTo-Json -Depth 20 -Compress) -Value '' -QueryType 12)
      $items = @(New-Query -Query 'observe:[{Catalog}]')
    }
    'arm-nested-column' {
      # $.value[*].properties.publisher must read "publisher", not hardcode "version" like a sibling column path.
      $query = @{
        method = 'GET'; path = '/nested'; urlParams = @()
        transformers = @(@{ settings = @{ tablePath = '$'; columns = @(@{ path = '$.value[*].properties.publisher'; columnid = 'value' }) } })
      } | ConvertTo-Json -Depth 10 -Compress
      $parameters = @(New-Parameter -Name 'Catalog' -Query $query -Value '' -QueryType 12)
      $items = @(New-Query -Query 'observe:{Catalog}')
    }
    'arm-nonarray-value' {
      $query = (New-ArmQuery -Path '/notarray').Replace('"GET"', '"GETARRAY"')
      $parameters = @(New-Parameter -Name 'BadArray' -Query $query -Value $null -QueryType 12)
      $items = @(New-Query -Query 'observe:{BadArray}')
    }
    'arm-missing-value' {
      $query = New-ArmQuery -Path '/missingvalue'
      $parameters = @(New-Parameter -Name 'MissingValue' -Query $query -Value $null -QueryType 12)
      $items = @(New-Query -Query 'observe:{MissingValue}')
    }
    'version-filter-semantic' {
      # Judgment call: the agentVersion >= filter must compare semantically (1.10 >= 1.9), not as text.
      $query = @{
        method = 'GET'; path = '/versionfilter'; urlParams = @()
        transformers = @(@{ settings = @{ tablePath = "`$.value[?(@.agentVersion >= '1.9')]"; columns = @(@{ path = '$.agentVersion'; columnid = 'value' }) } })
      } | ConvertTo-Json -Depth 10 -Compress
      $parameters = @(New-Parameter -Name 'Filtered' -Query $query -Value '' -QueryType 12)
      $items = @(New-Query -Query 'observe:{Filtered}')
    }
    'arm-urlencode' {
      $query = @{
        method = 'GET'; path = '/encode'
        urlParams = @(@{ key = 'api-version'; value = '2026-09-01' }, @{ key = 'filter'; value = 'a&b' })
        transformers = @(@{ settings = @{ tablePath = '$.value'; columns = @(@{ path = '$.value'; columnid = 'value' }) } })
      } | ConvertTo-Json -Depth 10 -Compress
      $parameters = @(New-Parameter -Name 'Encoded' -Query $query -Value '' -QueryType 12)
      $items = @(New-Query -Query 'observe:{Encoded}')
    }
    'quote-escaping' {
      $parameters = @([pscustomobject]@{ name = 'Choice'; type = 2; query = 'apostrophe'; queryType = 1; quote = "'" })
      $items = @(New-Query -Query 'observe:{Choice}')
    }
    'multiselect-selected-rows' {
      $parameters = @([pscustomobject]@{ name = 'Choice'; type = 2; multiSelect = $true; quote = "'"; delimiter = ','; query = 'multi-selected'; queryType = 1; typeSettings = @{ selectAllValue = 'All' } })
      $items = @(New-Query -Query 'observe:{Choice}')
    }
    'empty-rows-select-all' {
      $parameters = @([pscustomobject]@{ name = 'Choice'; type = 2; multiSelect = $true; quote = "'"; delimiter = ','; query = 'empty'; queryType = 1; typeSettings = @{ selectAllValue = 'All' } })
      $items = @(New-Query -Query 'observe:{Choice}')
    }
    'failed-query' { $items = @(New-Query -Query 'fail-query') }
    'failed-query-whitespace' { $items = @(New-Query -Query 'fail-whitespace') }
    'unresolved-dry' { $items = @(New-Query -Query '{Missing}'); $arguments.DryRun = $true }
    'unresolved-live' { $items = @(New-Query -Query '{Missing}') }
    'operator-limit-dry' { $items = @(New-Query -Query ('T | join (A) on k | join (B) on k | join (C) on k | join (D) on k')); $arguments.DryRun = $true }
    'operator-limit-let-union' {
      # A union right after "let x =" must still count toward the join/union limit.
      $items = @(New-Query -Query 'let x = union A, B; x | join (C) on k | join (D) on k | join (E) on k')
      $arguments.DryRun = $true
    }
    'arg-mv-apply-panel' {
      $items = @(New-Query -Query 'resources | mv-apply x = y on (summarize count())')
      $arguments.DryRun = $true
    }
    'arg-mv-apply-parameter' {
      $parameters = @(New-Parameter -Name 'Unsupported' -Query 'resources | mv-apply x = y on (summarize count())')
      $arguments.DryRun = $true
    }
    { $_ -in 'combined-limit-dry', 'combined-limit-burst', 'combined-limit-parameter' } {
      $text = 'union A, B | join (C) on k | union (D) | join (E) on k'
      if ($Case -eq 'combined-limit-parameter') { $parameters = @(New-Parameter -Name 'OverLimit' -Query $text) }
      else { $items = @(New-Query -Query $text) }
      $arguments.DryRun = $Case -eq 'combined-limit-dry'
      $arguments.Burst = $Case -eq 'combined-limit-burst'
    }
    'operator-limit-ok' {
      $text = ('T | where x == "{0}" // | union (B)' -f '| join | union | join | join | mv-apply') + "`n| join (A) on k | union (B) | union (C) | mv-expand y"
      $items = @(New-Query -Query $text)
      $arguments.DryRun = $true
    }
    'unresolved-burst' { $items = @(New-Query -Query '{Missing}'); $arguments.Burst = $true }
    'override-dependent' {
      $parameters = @(
        (New-Parameter -Name 'LatestOverride' -Query $null -Value '1.69'),
        (New-Parameter -Name 'Derived' -Query 'derive:{LatestOverride}')
      )
      $items = @(New-Query -Query 'observe:{Derived}')
      $arguments.SetParam = @{ LatestOverride = '1.70' }
    }
    'scalar-arg' {
      $parameters = @(New-Parameter -Name 'Derived' -Query 'derive:1.69')
      $items = @(New-Query -Query 'observe:{Derived}')
    }
    'language-casing-normalized' {
      # -SetParam @{Language='pt'} must not leak lowercase into {Language}; KQL's == is case-sensitive.
      $items = @(New-Query -Query 'observe:{Language}')
      $arguments.SetParam = @{ Language = 'pt' }
    }
    'scalar-arm' {
      $parameters = @(New-Parameter -Name 'Derived' -Query (New-ArmQuery -Path '/ok') -Value $null -QueryType 12)
      $items = @(New-Query -Query 'observe:{Derived}')
    }
    'selected-dropdown' {
      $parameters = @([pscustomobject]@{ name = 'Choice'; type = 2; query = 'choices'; queryType = 1 })
      $items = @(New-Query -Query 'observe:{Choice}')
    }
    'ordinal-dropdown' {
      $parameters = @([pscustomobject]@{ name = 'Choice'; type = 2; query = 'ordinal-dropdown'; queryType = 1 })
      $items = @(New-Query -Query 'observe:{Choice}')
    }
    'lazy-selected-dropdown' {
      $items = @([pscustomobject]@{
        type = 12; conditionalVisibility = @{ parameterName = 'SelectedTab'; comparison = 'isEqualTo'; value = 'MockTab' }
        content = @{ items = @(
          [pscustomobject]@{ type = 9; content = @{ parameters = @([pscustomobject]@{ name = 'Choice'; type = 2; query = 'choices'; queryType = 1 }) } },
          (New-Query -Query 'observe:{Choice}')
        ) }
      })
    }
    'global-arg-failure' { $parameters = @(New-Parameter -Name 'GlobalFailure' -Query 'fail-global') }
    'global-arm-failure' { $parameters = @(New-Parameter -Name 'GlobalFailure' -Query (New-ArmQuery -Path '/fail-global') -Value $null -QueryType 12) }
    'parameter-dependency-failure' {
      $parameters = @(
        (New-Parameter -Name 'GlobalFailure' -Query 'fail-global'),
        (New-Parameter -Name 'Dependent' -Query 'derive:{GlobalFailure}')
      )
      $items = @(New-Query -Query 'observe:{Dependent}')
    }
    { $_ -in 'selection-default-multi', 'selection-default-single', 'selection-unknown' } {
      $selection = New-Query -Query 'ok' -Name 'selection-source'
      if ($Case -eq 'selection-default-single') {
        $selection.content.exportParameterName = 'ClickedBuild'
        $selection.content.exportFieldName = 'Version'
        $parameters = @(New-Parameter -Name 'Waiting' -Query 'derive:{ClickedBuild}')
      } else {
        $selection.content.exportedParameters = @(
          @{ fieldName = 'Region'; parameterName = 'ClickedRegion' },
          @{ fieldName = 'Publisher'; parameterName = 'ClickedPublisher' }
        )
        $query = 'derive:{ClickedRegion}/{ClickedPublisher}'
        if ($Case -eq 'selection-unknown') { $query += '/{Missing}' }
        $parameters = @(New-Parameter -Name 'Waiting' -Query $query)
      }
      $items = @($selection)
    }
    { $_ -in 'selection-lazy-default', 'selection-drill-success', 'selection-drill-failure', 'selection-drill-unresolved', 'selection-drill-targets' } {
      $selection = New-Query -Query 'extensions' -Name 'extensions'
      $selection.content.exportedParameters = @(
        @{ fieldName = 'Location'; parameterName = 'ExtLocation' },
        @{ fieldName = 'Publisher'; parameterName = 'ExtPublisher' },
        @{ fieldName = 'ExtensionType'; parameterName = 'ExtType' },
        @{ fieldName = 'CatalogSubscription'; parameterName = 'ExtSubscription' }
      )
      $path = '/subscriptions/{ExtSubscription}/selected/{ExtLocation}/{ExtPublisher}/{ExtType}'
      if ($Case -eq 'selection-drill-unresolved') {
        $selection.content.exportedParameters += @{ fieldName = 'Other'; parameterName = 'UnfilledSelection' }
        $path += '/{UnfilledSelection}'
      }
      $items = @([pscustomobject]@{
        type = 12; conditionalVisibility = @{ parameterName = 'SelectedTab'; value = 'Extensions' }
        content = @{ items = @(
          [pscustomobject]@{ type = 9; content = @{ parameters = @(
            (New-Parameter -Name 'ExtAvailableJson' -Query (New-ArmQuery -Path $path) -Value $null -QueryType 12)
          ) } },
          $selection
        ) }
      })
      if ($Case -eq 'selection-drill-targets') {
        $selection.content.exportedParameters += @{ fieldName = 'CatalogMinInstalledRank'; parameterName = 'ExtMinInstalledRank' }
        $visible = @{ parameterName = 'ExtType'; comparison = 'isNotEqualTo' }
        $tabItems = $items[0].content.items
        $tabItems[0] | Add-Member -NotePropertyName conditionalVisibility -NotePropertyValue $visible
        $minimum = New-Parameter -Name 'ExtCatalogMinimum' -Query 'catalog-minimum:{ExtAvailableJson}'
        $minimum.type = 2
        $tabItems[0].content.parameters += @(
          (New-Parameter -Name 'ExtLatestPublished' -Query 'derive:{ExtAvailableJson}'),
          (New-Parameter -Name 'ExtLatestInstalled' -Query 'derive:{ExtLatestPublished}'),
          $minimum
        )
        $items[0].content.items += @(foreach ($name in 'ext-available', 'ext-target-summary', 'ext-detail') {
          $query = if ($name -eq 'ext-available') { 'extension-versions:{ExtCatalogMinimum}/{ExtMinInstalledRank}' }
          else { 'observe:{ExtAvailableJson}/{ExtLatestPublished}/{ExtLatestInstalled}/{ExtTargetVersion}' }
          $item = New-Query -Name $name -Query $query
          $item | Add-Member -NotePropertyName conditionalVisibility -NotePropertyValue $visible
          $item
        })
        $arguments.AllExtensionTargets = $true
      }
      if ($Case -like 'selection-drill-*') { $arguments.ExtensionDrill = 1 }
    }
    { $_ -like 'workbook-*' } {
      $project = if ($Case -like 'workbook-agent-*') { 'arc-agent-support' } elseif ($Case -like 'workbook-recon-*') { 'arc-sql-resource-reconciliation' } else { 'arc-sql-payg-readiness' }
      $arguments.Language = if ($Case -like '*-en') { 'EN' } else { 'PT' }
      $suffix = if ($arguments.Language -eq 'PT') { '-pt-br' } else { '' }
      $workbookPath = Join-Path $PSScriptRoot "..\workbooks\$project-workbook$suffix.json"
      if ($Case -like '*-dry-*') { $arguments.DryRun = $true }
    }
    { $_ -in 'lazy-arg-failure', 'lazy-arm-failure', 'lazy-override' } {
      $parameter = if ($Case -eq 'lazy-arm-failure') {
        New-Parameter -Name 'LazyFailure' -Query (New-ArmQuery -Path '/fail-lazy') -Value $null -QueryType 12
      } else { New-Parameter -Name 'LazyFailure' -Query 'fail-lazy' }
      $items = @([pscustomobject]@{
        type = 12; conditionalVisibility = @{ parameterName = 'SelectedTab'; value = 'MockTab' }
        content = @{ items = @(
          [pscustomobject]@{ type = 9; content = @{ parameters = @($parameter) } },
          (New-Query -Query 'observe:{LazyFailure}')
        ) }
      })
      if ($Case -eq 'lazy-override') { $arguments.SetParam = @{ LazyFailure = 'manual' } }
    }
    'drill-failure' {
      $items = @([pscustomobject]@{
        type = 12; conditionalVisibility = @{ parameterName = 'SelectedTab'; value = 'Extensions' }
        content = @{ items = @(
          [pscustomobject]@{ type = 9; content = @{ parameters = @(
            (New-Parameter -Name 'ExtAvailable' -Query (New-ArmQuery -Path '/fail-drill') -Value $null -QueryType 12),
            (New-Parameter -Name 'ExtAvailableJson' -Query (New-ArmQuery -Path '/fail-drill') -Value $null -QueryType 12)
          ) } },
          (New-Query -Query 'extensions' -Name 'extensions')
        ) }
      })
      $arguments.ExtensionDrill = 1
    }
    default { throw "Unknown test case: $Case" }
  }
  if ($items.Count -and -not @($items | Where-Object type -eq 12).Count) {
    $items = @([pscustomobject]@{
      type = 12; conditionalVisibility = @{ parameterName = 'SelectedTab'; value = 'MockTab' }
      content = @{ items = $items }
    })
  }
  if ($Case -notlike 'workbook-*') {
    $workbook = @{ items = @([pscustomobject]@{ type = 9; content = @{ parameters = $parameters } }) + $items }
    $workbookPath = Join-Path $TestRoot 'workbook.json'
    if (Test-Path -LiteralPath $workbookPath) { throw "Fixture already exists: $workbookPath" }
    $workbook | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $workbookPath -Encoding utf8
  }
  & $harness -WorkbookPath $workbookPath -Subscriptions '00000000-0000-0000-0000-000000000000' -OutDir $TestRoot @arguments
  exit $LASTEXITCODE
}

$cases = @(
  @{ Name = 'success'; Exit = 0 },
  @{ Name = 'empty-success'; Exit = 0 },
  @{ Name = 'arg-paged'; Exit = 0; Rows = 3 },
  @{ Name = 'arg-retry-page'; Exit = 0; Status = 'OK_AFTER_429'; Rows = 2; N429 = 1; Required = 'ARG_PAGE=first'; RequiredCount = 1; RequiredWait = 'WAIT_SECONDS=7' },
  @{ Name = 'arg-retry-500'; Exit = 0; Status = 'OK'; Rows = 1; Retries = 1 },
  @{ Name = 'arg-incomplete'; Exit = 1; Status = 'INCOMPLETE' },
  @{ Name = 'arg-incomplete-scope'; Exit = 1; Status = 'INCOMPLETE' },
  @{ Name = 'arg-missing-count'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'arg-exact-cap'; Exit = 0; Rows = 10000 },
  @{ Name = 'arg-repeated-token'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'arg-parameter-incomplete'; Exit = 1; Parameter = 'Incomplete' },
  @{ Name = 'cached-query'; Exit = 0; Required = 'ARG_CALL=ok'; RequiredCount = 1; CacheHits = 1 },
  @{ Name = 'burst-cache-rejected'; Exit = 1 },
  @{ Name = 'subset-combinations'; Exit = 0; Required = "OBSERVED='windows','linux'"; QueryCount = 5 },
  @{ Name = 'combo-dependent-recompute'; Exit = 0; Required = "OBSERVED='windows'" },
  @{ Name = 'combo-dependency-chain'; Exit = 0; Required = "OBSERVED=resolved 'linux'/manual"; Forbidden = 'FAILED_PARAMETER_QUERY=' },
  @{ Name = 'combo-explosion-capped'; Exit = 1 },
  @{ Name = 'nested-language'; Exit = 0; Forbidden = 'ARG_CALL=fail-hidden' },
  @{ Name = 'hidden-language-parameter-no-overwrite'; Exit = 0; Observed = 'Oi' },
  @{ Name = 'unsupported-comparison'; Exit = 1 },
  @{ Name = 'arm-paging-get'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'arm-paging-array'; Exit = 0; Rows = 2 },
  @{ Name = 'arm-paging-envelope'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'arm-paging-cycle'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'arm-array-single-page'; Exit = 0; Observed = '1.69' },
  @{ Name = 'arm-array-aggregate'; Exit = 0; Observed = '1.69' },
  @{ Name = 'arm-catalog-envelope-pt'; Exit = 0; Observed = '[1.2,1.10]' },
  @{ Name = 'arm-catalog-root-pt'; Exit = 0; Observed = '[1.2,1.10]' },
  @{ Name = 'arm-catalog-envelope-en'; Exit = 0; Observed = '[1.2,1.10]' },
  @{ Name = 'arm-catalog-root-en'; Exit = 0; Observed = '[1.2,1.10]' },
  @{ Name = 'arm-catalog-empty'; Exit = 0; Observed = '[]' },
  @{ Name = 'arm-catalog-paged'; Exit = 0; Observed = '[1.68,1.69]' },
  @{ Name = 'arm-array-paged-aggregate'; Exit = 0; Observed = '1.68,1.69' },
  @{ Name = 'arm-nested-column'; Exit = 0; Observed = 'contoso' },
  @{ Name = 'arm-nonarray-value'; Exit = 1; Parameter = 'BadArray' },
  @{ Name = 'arm-missing-value'; Exit = 1; Parameter = 'MissingValue' },
  @{ Name = 'version-filter-semantic'; Exit = 0; Observed = '1.10' },
  @{ Name = 'arm-urlencode'; Exit = 0; Required = 'ARM_PATH=/encode?api-version=2026-09-01&filter=a%26b' },
  @{ Name = 'quote-escaping'; Exit = 0; Observed = "'C:\\O\'Brien\t'" },
  @{ Name = 'multiselect-selected-rows'; Exit = 0; Observed = "'linux'" },
  @{ Name = 'empty-rows-select-all'; Exit = 0; Observed = "'All'" },
  @{ Name = 'failed-query'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'failed-query-whitespace'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'unresolved-dry'; Exit = 1; Status = 'UnresolvedTokens' },
  @{ Name = 'unresolved-live'; Exit = 1; Status = 'UnresolvedTokens' },
  @{ Name = 'operator-limit-dry'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'operator-limit-let-union'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'arg-mv-apply-panel'; Exit = 1; Status = 'FAILED'; Forbidden = 'ARG_CALL=' },
  @{ Name = 'arg-mv-apply-parameter'; Exit = 1; Parameter = 'Unsupported'; Forbidden = 'ARG_CALL=' },
  @{ Name = 'combined-limit-dry'; Exit = 1; Status = 'FAILED' },
  @{ Name = 'combined-limit-burst'; Exit = 1; Status = 'FAILED'; Forbidden = 'token requests are disabled' },
  @{ Name = 'combined-limit-parameter'; Exit = 1; Parameter = 'OverLimit'; Forbidden = 'ARG_CALL=' },
  @{ Name = 'operator-limit-ok'; Exit = 0; Status = 'DryRunOK' },
  @{ Name = 'unresolved-burst'; Exit = 1; Status = 'UnresolvedTokens' },
  @{ Name = 'override-dependent'; Exit = 0; Observed = '1.70' },
  @{ Name = 'scalar-arg'; Exit = 0; Observed = '1.69' },
  @{ Name = 'language-casing-normalized'; Exit = 0; Observed = 'PT' },
  @{ Name = 'scalar-arm'; Exit = 0; Observed = '1.69' },
  @{ Name = 'selected-dropdown'; Exit = 0; Observed = 'chosen' },
  @{ Name = 'ordinal-dropdown'; Exit = 0; Observed = 'stable-key' },
  @{ Name = 'lazy-selected-dropdown'; Exit = 0; Observed = 'chosen' },
  @{ Name = 'global-arg-failure'; Exit = 1; Parameter = 'GlobalFailure' },
  @{ Name = 'global-arm-failure'; Exit = 1; Parameter = 'GlobalFailure' },
  @{ Name = 'parameter-dependency-failure'; Exit = 1; Parameter = 'Dependent'; Status = 'UnresolvedTokens' },
  @{ Name = 'lazy-arg-failure'; Exit = 1; Parameter = 'LazyFailure' },
  @{ Name = 'lazy-arm-failure'; Exit = 1; Parameter = 'LazyFailure' },
  @{ Name = 'lazy-override'; Exit = 0; Observed = 'manual'; Forbidden = 'FAILED_PARAMETER_QUERY=' },
  @{ Name = 'drill-failure'; Exit = 1; Parameter = 'ExtAvailable'; Scenario = 'drill:MockType' },
  @{ Name = 'selection-default-multi'; Exit = 0; Skipped = 1; Forbidden = '<Red>' },
  @{ Name = 'selection-default-single'; Exit = 0; Skipped = 1; Forbidden = '<Red>' },
  @{ Name = 'selection-lazy-default'; Exit = 0; Skipped = 1; Forbidden = '<Red>' },
  @{ Name = 'selection-unknown'; Exit = 1; Parameter = 'Waiting' },
  @{ Name = 'selection-drill-success'; Exit = 0; Skipped = 1; Required = 'ARM_PATH=/subscriptions/00000000-0000-0000-0000-000000000001/selected/MockLocation/MockPublisher/MockType'; RequiredCount = 1; Forbidden = "ARG_CALL=$([Environment]::NewLine)" },
  @{ Name = 'selection-drill-failure'; Exit = 1; Skipped = 1; Parameter = 'ExtAvailableJson'; Scenario = 'drill:MockType' },
  @{ Name = 'selection-drill-unresolved'; Exit = 1; Skipped = 1; Parameter = 'ExtAvailableJson'; Scenario = 'drill:MockType' },
  @{ Name = 'selection-drill-targets'; Exit = 0; Required = 'OBSERVED=1.69/1.69/1.69/1.69'; RequiredCount = 2 },
  @{ Name = 'workbook-agent-dry-pt'; Exit = 0; Status = 'DryRunOK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-agent-dry-en'; Exit = 0; Status = 'DryRunOK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-agent-default-pt'; Exit = 0; Status = 'OK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-agent-default-en'; Exit = 0; Status = 'OK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-sql-dry-pt'; Exit = 0; Status = 'DryRunOK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-sql-dry-en'; Exit = 0; Status = 'DryRunOK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-sql-default-pt'; Exit = 0; Status = 'OK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-sql-default-en'; Exit = 0; Status = 'OK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-recon-dry-pt'; Exit = 0; Status = 'DryRunOK'; QueryCount = 19; Forbidden = '<Red>' },
  @{ Name = 'workbook-recon-dry-en'; Exit = 0; Status = 'DryRunOK'; QueryCount = 19; Forbidden = '<Red>' },
  @{ Name = 'workbook-recon-default-pt'; Exit = 0; Status = 'OK'; Forbidden = '<Red>' },
  @{ Name = 'workbook-recon-default-en'; Exit = 0; Status = 'OK'; Forbidden = '<Red>' }
)
$root = Join-Path ([IO.Path]::GetTempPath()) "arc-workbook-mocks-$([guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Path $root | Out-Null
$failed = 0
try {
  foreach ($test in $cases) {
    $caseRoot = Join-Path $root $test.Name
    New-Item -ItemType Directory -Path $caseRoot | Out-Null
    $start = [Diagnostics.ProcessStartInfo]::new((Get-Process -Id $PID).Path)
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($argument in @('-NoProfile', '-File', $PSCommandPath, '-Worker', '-Case', $test.Name, '-TestRoot', $caseRoot)) {
      $start.ArgumentList.Add($argument)
    }
    $process = [Diagnostics.Process]::Start($start)
    try {
      $stdout = $process.StandardOutput.ReadToEndAsync()
      $stderr = $process.StandardError.ReadToEndAsync()
      $process.WaitForExit()
      $output = $stdout.GetAwaiter().GetResult() + $stderr.GetAwaiter().GetResult()
      $csv = @(Get-ChildItem -LiteralPath $caseRoot -Filter 'results_*.csv')
      $rows = if ($csv.Count) { @(Import-Csv -LiteralPath $csv[0].FullName -Encoding utf8) } else { @() }
      $problems = @()
      if ($process.ExitCode -ne $test.Exit) { $problems += "exit=$($process.ExitCode), expected=$($test.Exit)" }
      if ($test.Status -and -not @($rows | Where-Object Status -eq $test.Status).Count) { $problems += "missing $($test.Status) record" }
      if ($test.Rows -and -not @($rows | Where-Object { [int]$_.Rows -eq $test.Rows }).Count) { $problems += "missing row count $($test.Rows)" }
      if ($test.N429 -and [int]$rows[0].N429 -ne $test.N429) { $problems += "expected $($test.N429) HTTP 429 responses" }
      if ($null -ne $test.Retries -and [int]$rows[0].Retries -ne $test.Retries) { $problems += "expected $($test.Retries) other transient retries" }
      if ($test.QueryCount -and $rows.Count -ne $test.QueryCount) { $problems += "queries=$($rows.Count), expected=$($test.QueryCount)" }
      if ($test.CacheHits -and @($rows | Where-Object CacheHit -eq 'True').Count -ne $test.CacheHits) { $problems += 'incorrect cache hit count' }
      if ($test.Observed -and $output -notmatch "(?m)^OBSERVED=$([regex]::Escape($test.Observed))\r?$") {
        $actual = [regex]::Match($output, '(?m)^OBSERVED=.*').Value.Trim()
        $problems += "expected OBSERVED=$($test.Observed); actual $actual"
      }
      if ($test.Forbidden -and $output.Contains($test.Forbidden)) { $problems += "unexpected output: $($test.Forbidden)" }
      if ($test.Required -and -not $output.Contains($test.Required)) { $problems += "missing output: $($test.Required)" }
      if ($test.RequiredWait -and -not $output.Contains($test.RequiredWait)) { $problems += "missing retry delay: $($test.RequiredWait)" }
      if ($test.RequiredCount -and [regex]::Matches($output, [regex]::Escape($test.Required)).Count -ne $test.RequiredCount) {
        $problems += "expected $($test.RequiredCount) occurrences of $($test.Required)"
      }
      if ($test.Skipped) {
        $skipped = @($rows | Where-Object { $_.Kind -eq 'Parameter' -and $_.Status -eq 'Skipped (aguarda seleção)' })
        if ($skipped.Count -ne $test.Skipped) { $problems += "skipped=$($skipped.Count), expected=$($test.Skipped)" }
        if (-not $output.Contains('--- Awaiting row selection /')) { $problems += 'row-selection summary missing' }
      }
      if ($test.Exit -eq 0 -and @($rows | Where-Object { $_.Status -in 'FAILED', 'UnresolvedTokens', 'INCOMPLETE' }).Count) {
        $problems += 'success case contains failures'
      }
      if ($test.Parameter) {
        $records = @($rows | Where-Object { $_.Kind -eq 'Parameter' -and $_.Item -eq $test.Parameter -and $_.Status -eq 'FAILED' })
        if (-not $records.Count) { $problems += 'parameter failure missing from CSV' }
        if ($test.Scenario -and -not @($records | Where-Object Scenario -eq $test.Scenario).Count) { $problems += 'drill failure missing' }
        if ($output -notmatch "(?s)<Red>[^<]*$([regex]::Escape($test.Parameter))[^<]*</Red>") {
          $problems += 'parameter failure missing from red summary'
        }
      }
      if ($problems.Count) {
        $failed++
        Write-Host -Object "FAIL $($test.Name): $($problems -join '; ')" -ForegroundColor Red
      } else { Write-Host -Object "PASS $($test.Name)" -ForegroundColor Green }
      if ($test.Name -like 'workbook-*') {
        $summary = ($rows | Group-Object Status | ForEach-Object { "$($_.Name)=$($_.Count)" }) -join '; '
        Write-Host -Object "  exit=$($process.ExitCode); $summary"
      }
    } finally { $process.Dispose() }
  }
} finally {
  Remove-Item -LiteralPath $root -Recurse -Force
}
Write-Host -Object "$($cases.Count - $failed)/$($cases.Count) mock tests passed."
if ($failed) { exit 1 }
function Get-WorkbookItem($Items) {
  foreach ($item in $Items) {
    $item
    if ($item.type -eq 12) { Get-WorkbookItem -Items $item.content.items }
  }
}
foreach ($project in 'arc-agent-support','arc-sql-payg-readiness','arc-sql-resource-reconciliation') {
  $path = Join-Path $PSScriptRoot "..\workbooks\$project-workbook.json"
  $templatePath = Join-Path $PSScriptRoot "..\templates\$project-azuredeploy.json"
  $raw = [IO.File]::ReadAllText($path)
  $workbook = $raw | ConvertFrom-Json -Depth 100
  $template = Get-Content -LiteralPath $templatePath -Raw -Encoding utf8 | ConvertFrom-Json -Depth 100
  if ($template.resources[0].properties.serializedData.Replace("`r`n", "`n") -cne $raw.Replace("`r`n", "`n")) {
    throw "Embedded workbook mismatch: $project"
  }
  $ptTemplatePath = Join-Path $PSScriptRoot "..\templates\$project-pt-br-azuredeploy.json"
  if (-not (Test-Path -LiteralPath $ptTemplatePath)) { throw "Missing Portuguese template: $ptTemplatePath" }
  $ptPath = Join-Path $PSScriptRoot "..\workbooks\$project-workbook-pt-br.json"
  foreach ($file in $path,$ptPath,$templatePath,$ptTemplatePath) {
    $bytes = [IO.File]::ReadAllBytes($file)
    if ($bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191) { throw "Unexpected UTF-8 BOM: $file" }
  }
  $ptTemplate = Get-Content -LiteralPath $ptTemplatePath -Raw -Encoding utf8 | ConvertFrom-Json -Depth 100
  $ptRaw = [IO.File]::ReadAllText($ptPath)
  if ($ptTemplate.contentVersion -ne $template.contentVersion -or
      $ptTemplate.resources[0].properties.serializedData.Replace("`r`n", "`n") -cne $ptRaw.Replace("`r`n", "`n")) {
    throw "Portuguese template must embed its own workbook JSON at the same candidate version: $project"
  }
  foreach ($edition in @(@{ Lang = 'EN'; Raw = $raw }, @{ Lang = 'PT'; Raw = $ptRaw })) {
    $language = $edition.Lang
    $editionWorkbook = $edition.Raw | ConvertFrom-Json -Depth 100
    $editionItems = @(Get-WorkbookItem -Items $editionWorkbook.items)
    $editionParameters = @($editionItems | Where-Object type -eq 9 | ForEach-Object { $_.content.parameters })
    $globalBlock = $editionWorkbook.items[0]
    $lang = @($editionParameters | Where-Object name -eq 'Language')
    if ($lang.Count -ne 1 -or $lang[0].value -cne $language -or $lang[0].type -ne 1 -or
        -not $lang[0].isHiddenWhenLocked -or $lang[0].jsonData) {
      throw "Expected a fixed hidden Language value in $project/$language"
    }
    $compactGrids = switch ($project) {
      'arc-agent-support' { 'ext-detail' }
      'arc-sql-payg-readiness' { 'review_table'; 'full_inventory' }
    }
    foreach ($grid in $compactGrids) {
      $query = ($editionItems | Where-Object name -ceq $grid).content.query
      if (-not $query -or $query.Contains('{Language}') -or $query.Length -gt 12000) {
        throw "Expected $project/$language/$grid to use one language and stay within 12,000 characters."
      }
      if ($grid -eq 'ext-detail') {
        $sampleCatalog = (1..30 | ForEach-Object { "1.$_.10.1" }) -join ','
        $expanded = $query.Replace('{ExtAvailableJson}', $sampleCatalog).Replace('{ExtPublisher}', 'Microsoft.Azure.Monitor').
          Replace('{ExtType}', 'AzureMonitorWindowsAgent').Replace('{ExtLocation}', 'brazilsouth').
          Replace('{ExtTargetVersion}', '1.30.10.1').Replace('{OsFilter}', "'windows','linux'").
          Replace('{StatusFilter}', "'Connected','Disconnected'").Replace('{AutoUpgradeFilter}', "'Enabled','Disabled'").
          Replace('{ExtLatestPublished}', '1.30.10.1').Replace('{ExtLatestInstalled}', '-')
        if ($expanded -match '\{[A-Za-z][A-Za-z0-9_]*\}' -or $expanded.Length -gt 12000) {
          throw "Extension detail exceeded the offline sample budget ($($expanded.Length) characters) or has unresolved input in $language."
        }
      }
    }
    $otherLanguage = if ($language -eq 'PT') { 'EN' } else { 'PT' }
    $crossEdition = @($editionItems | Where-Object {
        @(@($_.conditionalVisibility) + @($_.conditionalVisibilities) | Where-Object {
            $_ -and $_.parameterName -eq 'Language' -and $_.value -ceq $otherLanguage }).Count })
    if ($crossEdition.Count) {
      throw "Hidden items of the other language remain in $project/${language}: $(($crossEdition.name | Select-Object -First 5) -join ', ')"
    }
    $visibleControls = @($editionWorkbook.items | Where-Object {
        $_.type -eq 9 -and (-not $_.conditionalVisibility -or $_.conditionalVisibility.value -ceq $language) -and
        @($_.content.parameters | Where-Object { -not $_.isHiddenWhenLocked }).Count })
    if ($visibleControls.Count -ne 1 -or $globalBlock.name -ne 'global-controls' -or
        $visibleControls[0].name -ne $globalBlock.name -or $globalBlock.content.style -ne 'pills') {
      throw "Expected one global controls block in $project/$language"
    }
    $groups = @($editionWorkbook.items | Where-Object { $_.type -eq 12 -and $_.conditionalVisibility.parameterName -eq 'SelectedTab' })
    $bars = @($editionItems | Where-Object type -eq 11)
    $targets = @($bars | ForEach-Object { $_.content.links } | ForEach-Object subTarget)
    if ($bars.Count -ne 1 -or $bars[0].conditionalVisibility -or $bars[0].conditionalVisibilities -or
        $bars[0].content.style -cne 'tabs' -or -not $targets.Count -or
        @($targets | Sort-Object -Unique).Count -ne $targets.Count -or
        @($bars[0].content.links | Where-Object {
          $_.cellValue -cne 'SelectedTab' -or $_.linkTarget -cne 'parameter' -or $_.style -cne 'link'
        }).Count -or ($targets -join ',') -cne ($groups.conditionalVisibility.value -join ',')) {
      throw "Expected one native tab bar with all direct targets in $project/$language"
    }
    $selectedTab = @($editionParameters | Where-Object name -ceq 'SelectedTab')
    if ($edition.Raw -match 'SelectedTab(?:EN|PT)' -or $selectedTab.Count -ne 1 -or
        $selectedTab[0].type -ne 1 -or -not $selectedTab[0].isHiddenWhenLocked -or
        $selectedTab[0].criteriaData -or $selectedTab[0].query -or
        $selectedTab[0].value -cne $targets[0] -or $selectedTab[0].defaultValue -cne $targets[0]) {
      throw "Expected one hidden writable SelectedTab initialized to the first tab in $project/$language"
    }
    $prefix = if ($language -eq 'PT') { 'Seção atual' } else { 'Current section' }
    for ($i = 0; $i -lt $groups.Count; $i++) {
      $group = $groups[$i]
      $section = $group.conditionalVisibility.value
      $marker = $group.content.items[0]
      $label = $bars[0].content.links[$i].linkLabel
      if ($group.conditionalVisibility.comparison -cne 'isEqualTo' -or
          $marker.name -cne "current-section-$section" -or $marker.content.json -cne "**${prefix}: $label**") {
        throw "Section visibility or localized marker mismatch: $project/$language/$section"
      }
    }
    $names = @($editionParameters.name) + @($editionItems | Where-Object type -eq 3 | ForEach-Object {
      $_.content.exportedParameters.parameterName; $_.content.exportParameterName
    })
    foreach ($match in [regex]::Matches($edition.Raw, '\{([A-Za-z][A-Za-z0-9_]*)\}')) {
      if ($match.Groups[1].Value -cnotin $names) { throw "Undefined parameter in $project/${language}: $($match.Value)" }
    }
  }
  $items = @(Get-WorkbookItem -Items $workbook.items)
  $parameters = @($items | Where-Object type -eq 9 | ForEach-Object { $_.content.parameters })
  $version = $template.contentVersion -replace '\.0$',''
  $projectDir = Join-Path $PSScriptRoot "..\workbooks\$project"
  foreach ($readme in 'README.md','README.pt-BR.md') {
    $head = (Get-Content -LiteralPath (Join-Path $projectDir $readme) -Encoding utf8 -TotalCount 12) -join "`n"
    $m = [regex]::Match($head, '\*\*(?:Current version|Version|Vers\u00e3o atual|Vers\u00e3o):?\*{0,2}\s*(\d+\.\d+\.\d+)')
    if (-not $m.Success -or $m.Groups[1].Value -ne $version) { throw "Version mismatch in ${project}/${readme}: expected $version" }
  }
  $changelogHead = (Get-Content -LiteralPath (Join-Path $projectDir 'CHANGELOG.md') -Encoding utf8 -TotalCount 8) -join "`n"
  if ($changelogHead -notmatch "(?m)^## $([regex]::Escape($version)) \u2014 \d{4}-\d{2}-\d{2}$") { throw "CHANGELOG.md top entry is not '## $version - YYYY-MM-DD' (em dash) in $project" }
  $versionRow = "(?m)^\|[^\r\n]{0,40}\bv?$([regex]::Escape($version))\b"
  if (-not ($items | Where-Object { $_.type -eq 1 -and $_.content.json -match $versionRow })) {
    throw "In-workbook changelog has no row for $version in $project"
  }
  function Get-QueryCount($Group) {
    $count = 0
    foreach ($item in $Group) {
      if ($item.type -eq 3 -and $item.content.query) { $count++ }
      elseif ($item.type -eq 12) { $count += Get-QueryCount -Group $item.content.items }
    }
    $count
  }
  foreach ($group in $workbook.items | Where-Object { $_.type -eq 12 -and $_.conditionalVisibility.parameterName -eq 'SelectedTab' }) {
    $queryCount = Get-QueryCount -Group $group.content.items
    if ($queryCount -gt 10) { throw "Tab '$($group.conditionalVisibility.value)' in $project has $queryCount queries (limit 10, Resource Graph throttling)." }
  }
  foreach ($query in $items | Where-Object { $_.type -eq 3 -and $_.content.query }) {
    $length = $query.content.query.Length
    if ($length -gt 15000) { throw "Query '$($query.name)' in $project has $length characters (failed in the portal at 15-17k)." }
    if ($length -gt 12000) { Write-Host -Object "WARN query over ~12,000 characters in ${project}: $($query.name) ($length)" }
  }
  if ($project -eq 'arc-agent-support') {
    if ($parameters | Where-Object name -eq 'ExtAvailable') {
      throw 'ExtAvailable is redundant with ExtAvailableJson (duplicate Extension Metadata API call feeding the same catalog string); keep only one.'
    }
    $catalogJson = ($parameters | Where-Object name -eq 'ExtAvailableJson').query | ConvertFrom-Json -Depth 50
    $catalogSettings = $catalogJson.transformers[0].settings
    if ($catalogJson.method -ne 'GETARRAY' -or $catalogSettings.tablePath -ne '$' -or
        @($catalogSettings.columns).Count -ne 1 -or $catalogSettings.columns[0].path -cne '$..properties.version' -or
        $catalogJson.path.Contains('{ExtTargetVersion}')) {
      throw 'Select a version without changing the catalog request. Project both catalog shapes into one cell.'
    }
    $detailQuery = ($items | Where-Object name -eq 'ext-detail').content.query
    if (-not $detailQuery.Contains('Unknown (catalog unavailable; verify manually)') -or $detailQuery.Contains('Auto-upgrade will move it')) {
      throw 'Extension upgrade outlook must preserve catalog uncertainty and avoid upgrade guarantees.'
    }
    if (@($parameters | Where-Object name -match '^Released(Windows|Linux)[234]$').Count) { throw 'Unstable agent list samples returned.' }
    foreach ($name in 'ReleasedWindows','ReleasedLinux') {
      $arm = ($parameters | Where-Object name -eq $name).query | ConvertFrom-Json -Depth 50
      if ($arm.method -ne 'GET' -or $arm.path -notlike '*/agentVersions/latest') { throw "Expected exact latest endpoint: $name" }
    }
    foreach ($name in 'ext-detail','ext-available','ext-target-summary') {
      $query = ($items | Where-Object name -eq $name).content.query
      if (-not $query.Contains("location =~ '{ExtLocation}'")) { throw "Missing regional filter: $name" }
    }
    if (-not ($items | Where-Object name -eq 'extensions').content.query.Contains('by Publisher, ExtensionType, location')) {
      throw 'Extension grouping lost its region.'
    }
    $inventoryQuery = ($items | Where-Object name -eq 'inventory').content.query
    foreach ($required in 'OSName = osName','OSSku = osSku','OSVersion = osVersion','p.detectedProperties.architecture',"'Ahead of reference'","'Outside configured window'") {
      if (-not $inventoryQuery.Contains($required)) { throw "Missing agent inventory evidence: $required" }
    }
    foreach ($item in $items | Where-Object { $_.type -eq 3 -and $_.content.query.Contains('| extend versionComparison =') }) {
      if ($item.content.query.Contains("'Supported'") -or $item.content.query.Contains("'Out of support'") -or
          -not $item.content.query.Contains("agentRank < minAutoRank, 'Below minimum (manual upgrade)'") -or
          -not $item.content.query.Contains("autoUpgradeLabel == 'N/A', 'Unknown enablement'")) {
        throw "Version comparison or automatic-upgrade evidence regression: $($item.name)"
      }
    }
    $diagnosticBlocks = foreach ($name in 'ext-detail','ext-issues') {
      $query = ($items | Where-Object name -eq $name).content.query
      foreach ($required in '_payload.SystemErrors','_payload.InstancesStatus',"'Not assessed'","'Diagnostic review'") {
        if (-not $query.Contains($required)) { throw "Missing extension diagnostic handling in ${name}: $required" }
      }
      if ($query.Contains("'OK'") -or $query.Contains('No longer offered by Azure')) {
        throw "Unsupported extension conclusion in $name"
      }
      $block = [regex]::Match($query, '(?ms)^\| extend _jsonText =.*?^\| extend Issue = replace_regex[^\n]+')
      if (-not $block.Success) { throw "Missing shared extension classifier: $name" }
      $block.Value
    }
    if ($diagnosticBlocks[0] -cne $diagnosticBlocks[1]) { throw 'Extension diagnostic classifiers have diverged.' }
    $pathQuery = ($items | Where-Object name -eq 'upgrade-paths').content.query
    if ($pathQuery.Contains('Auto-upgrade will handle it') -or -not $pathQuery.Contains('FailedAttempts = countif')) {
      throw 'Agent upgrade paths must inspect blockers without guaranteeing rollout.'
    }
    $versionFormatter = ($items | Where-Object name -eq 'inventory').content.gridSettings.formatters |
      Where-Object columnMatch -eq 'VersionComparison' | ConvertTo-Json -Depth 50 -Compress
    if (-not $versionFormatter.Contains('"thresholdValue":"At reference"') -or
        -not $versionFormatter.Contains('"thresholdValue":"Ahead of reference"')) {
      throw 'Inventory color rules must bind the operational version-comparison labels.'
    }
    foreach ($name in 'ext-detail','ext-issues') {
      $diagnosticFormatter = ($items | Where-Object name -eq $name).content.gridSettings.formatters |
        Where-Object columnMatch -eq 'IssueCategory' | ConvertTo-Json -Depth 50 -Compress
      if (-not $diagnosticFormatter.Contains('"thresholdValue":"Diagnostic review","representation":"warning"') -or
          $diagnosticFormatter.Contains('"thresholdValue":"OK"')) {
        throw "Diagnostic color rules must not present unassessed health as success: $name"
      }
    }
    $outlookIcons = @(
      @{ EN = 'Meets target'; PT = 'Atende ao alvo'; Icon = 'success' }
      @{ EN = 'At highest installed version in scope; catalog unavailable'; PT = 'Na maior versão instalada no escopo; catálogo indisponível'; Icon = 'success' }
      @{ EN = 'Ahead of catalog; do not downgrade'; PT = 'Acima do catálogo; não fazer downgrade'; Icon = 'info' }
      @{ EN = 'At catalog reference; support not assessed'; PT = 'Na referência do catálogo; suporte não avaliado'; Icon = 'info' }
      @{ EN = 'Auto-upgrade enabled; rollout not guaranteed'; PT = 'Atualização automática ativada; rollout não garantido'; Icon = 'info' }
      @{ EN = 'Auto-upgrade blocked (not connected)'; PT = 'Atualização automática bloqueada (não conectado)'; Icon = 'warning' }
      @{ EN = 'Manual upgrade or enable auto-upgrade'; PT = 'Upgrade manual ou ativar a atualização automática'; Icon = 'warning' }
      @{ EN = 'Unknown (catalog unavailable; verify manually)'; PT = 'Desconhecido (catálogo indisponível; verificar manualmente)'; Icon = 'unknown' }
      @{ EN = 'Unknown installed version; investigate'; PT = 'Versão instalada desconhecida; investigar'; Icon = 'unknown' }
    )
    foreach ($editionItems in @(@{ Lang = 'EN'; Items = $items }, @{ Lang = 'PT'; Items = @(Get-WorkbookItem -Items ($ptRaw | ConvertFrom-Json -Depth 100).items) })) {
      $agent = @{}; foreach ($item in $editionItems.Items) { $agent[$item.name] = $item.content.query }
      $lang = $editionItems.Lang
      $detail = ($editionItems.Items | Where-Object name -eq 'ext-detail').content
      $formatter = @($detail.gridSettings.formatters | Where-Object columnMatch -ceq 'UpgradeOutlook')
      $outlook = [regex]::Match($detail.query, '(?ms)^\| extend UpgradeOutlook\s*=\s*case\((?<clauses>.*?)\)\s*(?=^\|)')
      $labels = @([regex]::Matches($outlook.Groups['clauses'].Value, ",\s*'([^']+)'\s*(?=,|$)") |
        ForEach-Object { $_.Groups[1].Value })
      $rules = @($formatter.formatOptions.thresholdsGrid | Where-Object operator -ceq '==')
      if (-not $outlook.Success -or $formatter.Count -ne 1 -or $formatter.formatter -ne 18 -or
          $formatter.formatOptions.thresholdsOptions -cne 'icons' -or
          $labels.Count -ne $outlookIcons.Count -or $rules.Count -ne $outlookIcons.Count) {
        throw "UpgradeOutlook must have one icon rule per query result in $lang."
      }
      foreach ($outcome in $outlookIcons) {
        $label = $outcome[$lang]
        $rule = @($rules | Where-Object thresholdValue -ceq $label)
        if ($label -cnotin $labels -or $rule.Count -ne 1 -or
            $rule[0].representation -cne $outcome.Icon -or $rule[0].text -cne '{0}{1}') {
          throw "UpgradeOutlook query/formatter mismatch in ${lang}: $label must show $($outcome.Icon) and the exact text."
        }
      }
      Write-Host "PASS ext-detail UpgradeOutlook query and icon labels ($lang, $($rules.Count) outcomes)"
      foreach ($param in $editionItems.Items.content.parameters | Where-Object name -in 'ExtAvailable','ExtAvailableJson') {
        if (($param.query | ConvertFrom-Json).path -cnotlike '/subscriptions/{ExtSubscription}/providers/Microsoft.HybridCompute/locations/*') {
          throw 'The Extension Metadata API must use a subscription from the selected row.'
        }
      }
      $available = $editionItems.Items | Where-Object name -eq 'ext-available'
      $summary = $editionItems.Items | Where-Object name -eq 'ext-target-summary'
      if ($available.content.exportFieldName -cne 'Version' -or $available.content.exportDefaultValue -cne 'latest' -or
          $available.content.query -match 'TOTAL \(|\{ExtTargetVersion\}' -or
          $available.content.gridSettings.formatters.columnMatch -contains 'Machines' -or $summary.content.visualization -cne 'tiles') {
        throw 'Extension version selection must keep the catalog independent of its target and show the target summary.'
      }
      foreach ($name in 'ext-detail','ext-target-summary','ext-available') {
        foreach ($filter in 'OsFilter','StatusFilter','AutoUpgradeFilter') {
          if (-not $agent[$name].Contains("{$filter}")) { throw "Missing extension scope filter in ${name}: $filter" }
        }
      }
      if (-not $agent['adv-summary'].Contains(') on ScopeKey') -or
          [regex]::Matches($agent['adv-summary'], "'tenant:',tolower\(tenantId\)").Count -ne 2) {
        throw 'Advisor numerator and denominator must share the same scope key.'
      }
    }
  } elseif ($project -eq 'arc-sql-payg-readiness') {
    $estimators = @($items | Where-Object { $_.type -eq 3 -and $_.content.query.Contains('| extend CoreEstimate = case(') })
    if ($estimators.Count -ne 7) { throw 'Unexpected SQL estimator count.' }
    foreach ($item in $estimators) {
      if (-not $item.content.query.Contains("iff(SqlVersionMajor == 'SQL Server 2025', 32, 24)") -or
          -not $item.content.query.Contains('min_of(RawCores, StandardCoreLimit)') -or
          -not $item.content.query.Contains("TopEdition == 'Not identified' or isnull(RawCores)")) {
        throw "SQL capacity regression: $($item.name)"
      }
    }
    foreach ($editionItems in @(@{ Items = $items }, @{ Items = @(Get-WorkbookItem -Items ($ptRaw | ConvertFrom-Json -Depth 100).items) })) {
      $payg = @{}; foreach ($item in $editionItems.Items) { $payg[$item.name] = $item.content.query }
      foreach ($name in 'summary_metrics','license_matrix','review_table','firstwave_table','full_inventory','architecture_options','official_billable_connected') {
        $query = $payg[$name]
        if ($query -notmatch "(?:ActiveLim|ActiveStdLimit)=max\(iff\(EditionRank == 5 and (?:InstLic|InstanceLicenseType) !~ 'HADR'") {
          throw "Only active Standard instances may set the preferred Standard capacity in $name."
        }
      }
      foreach ($name in 'summary_metrics','review_table','firstwave_table','full_inventory','esu_gap') {
        if ($payg[$name] -notmatch "not\(Edition has_any \('Developer','Evaluation','Express','Web'\)\)") {
          throw "ESU edition exclusions diverged in $name."
        }
      }
      foreach ($name in 'summary_metrics','chart_version','license_matrix','version_matrix','review_table','firstwave_table',
          'full_inventory','architecture_options','official_billable_connected','esu_gap') {
        $query = $payg[$name]
        if ($query.Length -gt 12000 -or $query.Replace('{Language}', 'PT').Length -gt 12000) {
          throw "The PAYG query $name exceeded the 12,000-character budget."
        }
      }
      if ($payg['full_inventory'] -cnotmatch '(?m)^\| project .*\bDaysSinceInventory=.*\bEngineInstances,\s*ServiceInstances,\s*Services=.+?,\s*AlwaysOnRoles=.+?,\s*Instances=' -or
          -not $payg['official_billable_connected'].Contains("ServerCALInstances == 0 and ExtensionState =~ 'Succeeded'")) {
        throw 'Inventory must export the split instance counts and roles, and the active grid must keep its Server+CAL and extension exclusions.'
      }
      $firstwave = $payg['firstwave_table']
      $selectBacklog = $firstwave.IndexOf("| where HasReviewReason or (ScriptCode != 'MATCH' and Lic != 'PAYG')")
      $associatedFinding = [regex]::Match($firstwave, 'EngineInstances\s*==\s*0\s+and\s+ServiceInstances\s*>\s*0')
      if ($selectBacklog -lt 0 -or -not $associatedFinding.Success -or $associatedFinding.Index -lt $selectBacklog) {
        throw 'Associated service findings must not change which hosts enter the reconciliation backlog.'
      }
      if ($payg['version_matrix'] -match '\bdcount\(' -or $payg['chart_license'] -match '\bdcount\(' -or
          -not $payg['pcore_alignment'].Contains("set_has_element(RgPlans, strcat(tolower(resourceGroup),'|',toupper(HostLicenseType)))")) {
        throw 'PAYG charts must use exact counts and RG pCore matches must stay in the host RG.'
      }
    }
    $architectureQuery = ($items | Where-Object name -eq 'architecture_options').content.query
    if ($architectureQuery -match 'Standard m[aá]x\.? 24' -or
        -not $architectureQuery.Contains('not a billing cap') -or
        -not $architectureQuery.Contains('teto de cobran')) {
      throw 'Architecture recommendations must not describe Standard capacity as a billing cap.'
    }
    foreach ($token in @('PriorityNum') + @(0x1F534, 0x1F7E0, 0x1F7E2 | ForEach-Object { [char]::ConvertFromUtf32($_) })) {
      if ($raw.Contains($token)) { throw "The PAYG workbook must not compute or show its own priority scale: $token" }
    }
    $backlogQuery = ($items | Where-Object name -eq 'firstwave_table').content.query
    if ($backlogQuery -cnotmatch '(?m)^\| extend HasReviewReason\s*=\s*isnotempty\(ReviewReasons\)' -or
        -not $backlogQuery.Contains("| where HasReviewReason or (ScriptCode != 'MATCH' and Lic != 'PAYG')")) {
      throw 'Reconciliation backlog must keep the factual review-reason filter.'
    }
    foreach ($name in 'review_table','firstwave_table','architecture_options') {
      if (-not ($items | Where-Object name -eq $name).content.query.TrimEnd().EndsWith('| order by CoreEstimateNotBilling desc, MachineName asc')) {
        throw "Rows must be ordered by facts (estimated cores, then name): $name"
      }
    }
    foreach ($footerCase in @(
        @{ Raw = $raw; Notice = 'Created with AI assistance; AI-generated content may be inaccurate.'; Other = 'footer-pt' },
        @{ Raw = $ptRaw; Notice = [regex]::Unescape('Conte\u00fado criado com assist\u00eancia de IA; o conte\u00fado gerado por IA pode conter imprecis\u00f5es.'); Other = 'footer-en' })) {
      $footers = @(Get-WorkbookItem -Items ($footerCase.Raw | ConvertFrom-Json -Depth 100).items | Where-Object { $_.type -eq 1 -and $_.name -like 'footer-*' })
      if ($footers.Count -ne 1 -or $footers[0].conditionalVisibilities -or $footers[0].name -ceq $footerCase.Other -or
          -not $footers[0].content.json.Contains($footerCase.Notice)) {
        throw "Each edition needs exactly one always-visible footer in its own language with the AI notice: $($footerCase.Notice)"
      }
    }
  } else {
    $queries = @($items | Where-Object type -eq 3)
    if ($queries.Count -ne 19) { throw 'Expected nineteen reconciliation queries, including the AG topology and two new license checks.' }
    $allQueryText = ($queries | ForEach-Object { $_.content.query }) -join "`n"
    if (-not $allQueryText.Contains('LinuxAgent.SqlServer') -or
        -not $allQueryText.Contains('Parent instance container absent from ARG') -or
        -not $allQueryText.Contains('Declared FCI host has no node projection') -or
        -not $allQueryText.Contains('SQL extension absent on the host machine') -or
        $allQueryText.Contains('{StaleDays}') -or
        ($parameters | Where-Object name -eq 'StaleDays')) {
      throw 'Reconciliation orphan and Linux extension coverage regressed, or the removed stale-inventory check returned.'
    }
    foreach ($query in $queries) {
      if ($query.content.queryType -ne 1 -or $query.content.gridSettings.rowLimit -ne 10000) {
        throw 'Reconciliation must use read-only ARG queries and explicit grid limits.'
      }
    }
    $fci = $queries | Where-Object name -eq 'fci-summary'
    $ag = $queries | Where-Object name -eq 'ag-summary'
    $license = $queries | Where-Object name -eq 'license-exceptions'
    if (-not $fci.content.query.Contains("| where severity != 'Info'") -or
        -not $ag.content.query.Contains("| where severity != 'Info'") -or
        -not $ag.content.query.Contains('by correlationKey,availabilityGroupId,subscriptionId') -or
        -not $ag.content.query.Contains('missingHealth=countif(isempty(synchronizationHealth))') -or
        -not $license.content.query.Contains('| where isnotempty(finding)')) {
      throw 'Reconciliation exception-only filters or unknown-metadata preservation regressed.'
    }
    foreach ($editionItems in @(@{ Items = $items }, @{ Items = @(Get-WorkbookItem -Items ($ptRaw | ConvertFrom-Json -Depth 100).items) })) {
      $recon = @{}; foreach ($item in $editionItems.Items) { $recon[$item.name] = $item.content.query }
      foreach ($query in $queries) {
        if ($recon[$query.name] -cne $query.content.query) {
          throw "Reconciliation KQL must be identical in both languages: $($query.name)"
        }
        if ($query.content.query -match '\|\s*join\b(?!\s+kind\s*=\s*(?:innerunique|inner|leftouter|fullouter)\b)') {
          throw "Reconciliation joins must declare a kind supported by ARG: $($query.name)"
        }
      }
      foreach ($check in @(@('fci-host-no-node', 'nodeKey'), @('fci-node-not-declared', 'clusterKey'))) {
        $query = $recon[$check[0]]
        if (-not $query.Contains("on subKey,rgKey,$($check[1])") -or
            [regex]::Matches($query, 'rgKey=tolower\(resourceGroup\)').Count -ne 2 -or
            [regex]::Matches($query, "!contains '/providers/microsoft.compute/virtualmachines/'").Count -ne 2) {
          throw "Both sides of $($check[0]) must use the SQL resource scope and exclude Azure VM projections."
        }
      }
      if (-not $recon['license-exceptions'].Contains("activationState !in~ ('Terminated','Completed','Deleted')")) {
        throw 'ESU terminal states must not be counted as license exceptions.'
      }
      $extensionHealth = $recon['conn-extension-health']
      if (-not $extensionHealth.Contains("findingStatus=case(provisioningState =~ 'Failed',")) {
        throw 'A missing extension message must not mask a reported provisioning failure.'
      }
      if (-not $extensionHealth.Contains('lastUploadDay >= startofday(now() - 3d) and lastUploadDay <= startofday(now())') -or
          $extensionHealth.Contains('ago(24h)')) {
        throw 'Extension health must keep its three calendar days, independent of the PAYG upload window.'
      }
      if (-not $extensionHealth.Contains('(?i)\buploadStatus[ \t]*:[ \t]*([^\r\n;]+)') -or
          $extensionHealth -cnotmatch '(?s)\| extend uploadStatus=.*statusMessage\b.*uploadMessage=.*statusMessage\b.*\| extend uploadCause=.*\| project[^\r\n]*\buploadCause\b[^\r\n]*statusSnippet=substring\(statusMessage,0,300\)') {
        throw 'Upload cause must be derived from the full extension status message and shown next to its snippet.'
      }
      $paygUpload = $recon['conn-payg-usage-upload']
      if (-not $paygUpload -or
          -not $paygUpload.Contains("tostring(properties.settings.LicenseType) =~ 'PAYG'") -or
          $paygUpload -cnotmatch '(?m)^.*LastUsageUpload=max\(todatetime\(properties\.lastUsageUploadTime\)\) by hostId\r?\n\| where isnull\(LastUsageUpload\) or LastUsageUpload < ago\(24h\)$' -or
          $paygUpload -cnotmatch '(?m)^\| project .*,ArcStatus,LastUsageUpload,') {
        throw 'The PAYG upload check must filter the latest upload per host, keeping missing data and uploads older than 24 hours.'
      }
    }
  }
  Write-Host -Object "PASS workbook invariants: $project"
}
exit 0
