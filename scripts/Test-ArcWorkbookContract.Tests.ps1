#Requires -Version 7.0
<#
.SYNOPSIS
  Offline tests for Test-ArcWorkbookContract.ps1 (in-memory schemas; no network, no Azure).
  Testes offline do Test-ArcWorkbookContract.ps1 (schemas em memoria; sem rede, sem Azure).
.EXAMPLE
  pwsh -NoProfile -File .\scripts\Test-ArcWorkbookContract.Tests.ps1
#>
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'Console test runner: Write-Host is used deliberately for [OK]/[FAIL] status lines, never for a function''s return value.')]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Test-ArcWorkbookContract.ps1')

$script:fail = 0
function Assert-Equal($Actual, $Expected, [string]$Name) {
  if ("$Actual" -ceq "$Expected") { Write-Host "[OK]   $Name" }
  else { Write-Host "[FAIL] $Name (expected '$Expected', got '$Actual')"; $script:fail++ }
}

$spec = [pscustomobject]@{
  Service = 'x'; Version = 'v'; Track = 'stable'
  Files = @{
    'a.json' = @{ definitions = @{
        Res   = @{ type = 'object'; properties = @{ properties = @{ '$ref' = '#/definitions/Props' } } }
        Props = @{ type = 'object'; allOf = @(@{ '$ref' = 'b.json#/definitions/Base' }); properties = @{
            status   = @{ type = 'string'; enum = @('Connected', 'Disconnected', 'Error', 'AwaitingConnection') }
            settings = @{ type = 'object' }
            nested   = @{ type = 'object'; properties = @{ list = @{ type = 'array'; items = @{ type = 'object'; properties = @{ id = @{ type = 'string' } } } } } }
          } }
      } }
    'b.json' = @{ definitions = @{ Base = @{ type = 'object'; properties = @{ agentVersion = @{ type = 'string' } } } } }
  }
}
$root = $spec.Files['a.json'].definitions.Res
$spec.Files['a.json'].definitions.Props.properties.brokenRef = @{ '$ref' = '#/definitions/DoesNotExist' }

function Get-Status($path) { (Find-SchemaPath -Root $root -File 'a.json' -Spec $spec -Segments ($path -split '\.')).Status }
Assert-Equal -Actual (Get-Status -path 'properties.status') -Expected 'Found' -Name 'direct property'
Assert-Equal -Actual (Get-Status -path 'properties.agentVersion') -Expected 'Found' -Name 'property from allOf in another file'
Assert-Equal -Actual (Get-Status -path 'properties.nested.list.id') -Expected 'Found' -Name 'property through array items'
Assert-Equal -Actual (Get-Status -path 'properties.settings.Anything.Deep') -Expected 'Freeform' -Name 'free-form object'
Assert-Equal -Actual (Get-Status -path 'properties.Status') -Expected 'CaseOnly' -Name 'case mismatch'
Assert-Equal -Actual (Get-Status -path 'properties.agentVersionX') -Expected 'Missing' -Name 'unknown property'
Assert-Equal -Actual (Get-Status -path 'properties.brokenRef') -Expected 'Unknown' -Name 'an unresolved $ref is Unknown, not treated as a missing property'
Assert-Equal -Actual ((Resolve-SpecRef -Ref 'b.json' -File 'a.json' -Spec $spec).File) -Expected 'b.json' -Name '$ref without a # fragment resolves the whole referenced document, instead of throwing'
Assert-Equal -Actual ((Get-EnumValues (Find-SchemaPath -Root $root -File 'a.json' -Spec $spec -Segments 'properties', 'status').Leaf) -join ',') -Expected 'Connected,Disconnected,Error,AwaitingConnection' -Name 'enum values'

$q = "resources`n| where type =~ 'microsoft.hybridcompute/machines'`n| extend s=tostring(properties.status), v=properties['agentVersion']`n| where s =~ 'Healthy' and properties.status in~ ('Connected','Expired')"
Assert-Equal -Actual ((Get-QueryPropertyPaths $q | ForEach-Object Text | Sort-Object -Unique) -join ',') -Expected 'properties.agentVersion,properties.status' -Name 'property paths incl. bracket syntax'
Assert-Equal -Actual ((Get-QueryEnumChecks $q | ForEach-Object Literal | Sort-Object -Unique) -join ',') -Expected 'Connected,Expired,Healthy' -Name 'enum literals incl. alias'
Assert-Equal -Actual (Get-QueryTypes $q) -Expected 'microsoft.hybridcompute/machines' -Name 'type literal'
$aliasQuery = "resources | extend p = properties | extend s=tostring(p.status), a=p['agentVersion'], c=p.settings.architecture | where s == 'Expired'"
Assert-Equal -Actual ((Get-QueryPropertyPaths $aliasQuery | ForEach-Object Text | Sort-Object -Unique) -join ',') -Expected 'properties.agentVersion,properties.settings.architecture,properties.status' -Name 'root property alias paths'
Assert-Equal -Actual ((Get-QueryEnumChecks $aliasQuery | ForEach-Object Literal) -join ',') -Expected 'Expired' -Name 'enum through root property alias'
Assert-Equal -Actual (@(Get-QueryPropertyPaths "resources | extend p=properties | project x=other.p.status, y=somep.status").Count) -Expected 0 -Name 'alias does not match suffixes or nested fields'

$literalQuery = "resources | where SomeColumn == 'properties.inexistente'"
Assert-Equal -Actual (@(Get-QueryPropertyPaths $literalQuery | Where-Object { -not $_.InLiteral }).Count) -Expected 0 -Name 'a quoted literal is flagged InLiteral, not treated as a code reference'
$quotedPath = 'resources | project x=properties["status"]'
Assert-Equal -Actual (Get-QueryPropertyPaths $quotedPath).Text -Expected 'properties.status' -Name 'double-quoted property accessors are also recognized'
$enumPaths = "resources | where properties.status == 'Connected' or properties.Status == 'WrongCase' // properties.status == 'comment'"
Assert-Equal -Actual ((Get-QueryEnumChecks $enumPaths | Sort-Object Literal | ForEach-Object { "$($_.Path)=$($_.Literal)" }) -join ',') -Expected 'properties.status=Connected,properties.Status=WrongCase' -Name 'enum checks keep property casing and ignore comments'
$indexQuery = "resources | where properties.lista[0].inexistente == 'x'"
$idxPath = @(Get-QueryPropertyPaths $indexQuery)[0]
Assert-Equal -Actual $idxPath.Text -Expected 'properties.lista' -Name 'a numeric index still stops segment parsing at the bracket'
Assert-Equal -Actual $idxPath.Unparsed -Expected $true -Name 'a numeric index after a path is flagged Unparsed instead of silently truncated'
Assert-Equal -Actual (Get-QueryFirstLine "// c`nNotATable | take 1") -Expected 'NotATable | take 1' -Name 'Get-QueryFirstLine skips leading comments like Get-QueryTable does'
Assert-Equal -Actual (Get-PropertyAccessExpression @('properties', 'foo.bar')) -Expected "properties['foo.bar']" -Name "a bracket segment with an embedded dot stays bracketed, it is not re-joined into a nested properties.foo.bar path"
Assert-Equal -Actual (Get-PropertyAccessExpression @('properties', 'status')) -Expected 'properties.status' -Name 'a simple identifier segment uses dot notation'
Assert-Equal -Actual ((Get-QueryEnumChecks "resources | where properties.status == 'connected'")[0].CaseSensitive) -Expected $true -Name '== is a case-sensitive KQL comparison'
Assert-Equal -Actual ((Get-QueryEnumChecks "resources | where properties.status =~ 'connected'")[0].CaseSensitive) -Expected $false -Name '=~ is a case-insensitive KQL comparison'
Assert-Equal -Actual ((Get-QueryEnumChecks "resources | where tolower(properties.status) == 'connected'")[0].CaseSensitive) -Expected $false -Name 'tolower() on the key makes an == comparison case-insensitive in practice'
Assert-Equal -Actual (Get-QueryTable 'resources') -Expected 'resources' -Name 'table of a single-line query'
Assert-Equal -Actual (Get-QueryTable "// c`nAdvisorResources | take 1") -Expected 'advisorresources' -Name 'table after comment, case-insensitive'
Assert-Equal -Actual (Get-QueryTable "// c`nresourcechanges | where properties.targetResourceType =~ 'microsoft.azurearcdata/sqlserverlicenses'") -Expected 'resourcechanges' -Name 'table of a change-history query'
Assert-Equal -Actual (Test-ArmPathInSpec -ArmPath '/providers/Microsoft.HybridCompute/osType/linux/agentVersions/latest' -Spec ([pscustomobject]@{ Files = @{ 'p.json' = @{ paths = @{ '/providers/Microsoft.HybridCompute/osType/{osType}/agentVersions/{version}' = @{ get = @{} } } } } })) -Expected '/providers/Microsoft.HybridCompute/osType/{osType}/agentVersions/{version}' -Name 'ARM path template match'
Assert-Equal -Actual (Get-SourceNote -PathText 'properties.impactedField' -Types @('microsoft.resources/subscriptions', 'microsoft.advisor/recommendations')) -Expected 'Learn Resource Graph samples (Advisor, FinOps) and Advisor REST spec 2025-01-01' -Name 'documented source, Advisor field'
Assert-Equal -Actual ([bool](Get-SourceNote -PathText 'properties.impactedField' -Types @('microsoft.policyinsights/policystates'))) -Expected $false -Name 'source is scoped by resource type'
Assert-Equal -Actual ([bool](Get-SourceNote -PathText 'properties.hardwareProfile.vmSize' -Types @('microsoft.compute/virtualmachines'))) -Expected $true -Name 'vmSize documented by Azure Policy alias'
Assert-Equal -Actual ([bool](Get-SourceNote -PathText 'properties.hardwareProfile.vmsize' -Types @('microsoft.compute/virtualmachines'))) -Expected $false -Name 'a misspelled property casing does not inherit documented evidence'

$spec.Files['a.json'].definitions.Machine = $root
$spec.Files['a.json'].definitions.MachineExtension = @{ type = 'object'; properties = @{ properties = @{ type = 'object'; properties = @{
  typeHandlerVersion = @{ type = 'string' }
} } } }
$spec.Files['a.json'].definitions.SqlVirtualMachine = @{ properties = @{ properties = @{ properties = @{
  sqlImageSku = @{ type = 'string'; enum = @('Developer', 'Enterprise') }
  sqlServerLicenseType = @{ type = 'string'; enum = @('AHUB', 'DR', 'PAYG') }
} } } }
function Get-AllSpecs { @{ hybridcompute = @($spec); sqlvirtualmachine = @($spec) } }
function Get-ArgTableMap { @{ resources = @('microsoft.hybridcompute/machines/extensions', 'microsoft.hybridcompute/machines', 'microsoft.sqlvirtualmachine/sqlvirtualmachines'); resourcechanges = @() } }
function Get-WorkbookQueries([string]$Path) {
  $query = switch ($Path) {
    'changes.json' {
      "resourcechanges | where properties.targetResourceType =~ 'microsoft.hybridcompute/machines/extensions' | mv-expand Key = bag_keys(properties.changes) | where Key in~ ('properties.settings.LicenseType','properties.settings.enableExtendedSecurityUpdates','properties.settings.UsePhysicalCoreLicense.IsApplied','properties.settings.ConsentToRecurringPAYG.Consented','properties.settings.UnknownExample')"
    }
    'other.json' {
      "resourcechanges | where properties.targetResourceType =~ 'microsoft.hybridcompute/machines' | mv-expand Key = bag_keys(properties.changes) | where Key =~ 'properties.settings.LicenseType'"
    }
    'sentinels.json' {
      "resources | where type =~ 'microsoft.sqlvirtualmachine/sqlvirtualmachines' | where properties.sqlImageSku in ('Unknown', 'Other') or properties.sqlServerLicenseType =~ 'NotSet'"
    }
    'agent-status.json' {
      "resources | where type =~ 'microsoft.hybridcompute/machines' | where tostring(properties.status) in~ ('Expired', 'UnknownState')"
    }
    'live.json' { "resources | where type =~ 'microsoft.hybridcompute/machines' | project properties.status" }
    'literal-before-path.json' {
      "resources | where type =~ 'microsoft.hybridcompute/machines' | extend label='properties.notInSpec' | project x=properties.notInSpec"
    }
    'bad-table.json' { "// a comment`nNotATable | take 1" }
    'bad-arm.json' { '{not valid json' }
    'bad-method.json' { '{"method":"DELETE","path":"/providers/Microsoft.HybridCompute/machines/x","urlParams":[]}' }
    'join-ambiguous.json' {
      "resources | where type =~ 'microsoft.hybridcompute/machines' | join (resources | where type =~ 'microsoft.hybridcompute/machines/extensions') on id | where properties.status == 'Connected'"
    }
  }
  [pscustomobject]@{ Queries = @([pscustomobject]@{ Name = 'fixture'; Query = $query }) }
}
$findings = Invoke-ContractCheck -Workbooks @('changes.json', 'other.json', 'sentinels.json', 'agent-status.json', 'bad-table.json', 'bad-arm.json', 'bad-method.json', 'join-ambiguous.json', 'literal-before-path.json')
$documented = @($findings | Where-Object { $_.Workbook -eq 'changes' -and $_.Item -like '*settings.*' -and $_.Status -eq 'DOCUMENTED' })
Assert-Equal -Actual $documented.Count -Expected 4 -Name 'four SQL extension settings have public evidence for the change-key check'
Assert-Equal -Actual (@($documented | Where-Object Detail -match 'https://learn.microsoft.com/').Count) -Expected 4 -Name 'each documented setting reports a first-party reference'
Assert-Equal -Actual (($findings | Where-Object Item -like '*UnknownExample').Status) -Expected 'UNVERIFIED' -Name 'unfamiliar settings remain unverified'
Assert-Equal -Actual (($findings | Where-Object { $_.Workbook -eq 'other' -and $_.Item -like '*LicenseType' }).Status) -Expected 'UNVERIFIED' -Name 'other target types do not inherit SQL setting evidence'
Assert-Equal -Actual (@($findings | Where-Object { $_.Workbook -eq 'sentinels' -and $_.Status -eq 'DEFENSIVE' }).Count) -Expected 2 -Name 'two missing-value sentinels are reported outside the API enum'
Assert-Equal -Actual (($findings | Where-Object { $_.Workbook -eq 'bad-table' }).Status) -Expected 'FAIL' -Name 'a comment before an unrecognized table still produces a finding, not silence'
Assert-Equal -Actual (($findings | Where-Object { $_.Workbook -eq 'bad-arm' }).Status) -Expected 'FAIL' -Name 'malformed ARM query JSON produces a FAIL finding, not silence'
Assert-Equal -Actual (($findings | Where-Object { $_.Workbook -eq 'bad-method' }).Status) -Expected 'FAIL' -Name 'a non-GET/GETARRAY ARM method fails even when the endpoint supports GET'
Assert-Equal -Actual (($findings | Where-Object { $_.Workbook -eq 'literal-before-path' -and $_.Layer -eq 'Property' }).Status) -Expected 'FAIL' -Name 'a preceding string literal cannot suppress a real property reference'
$ambiguous = $findings | Where-Object { $_.Workbook -eq 'join-ambiguous' -and $_.Item -like '*properties.status' }
Assert-Equal -Actual $ambiguous.Status -Expected 'UNVERIFIED' -Name 'a property found under only one of several joined/covered types is UNVERIFIED, not OK'
Assert-Equal -Actual ([bool]($ambiguous.Detail -match 'cannot be confirmed statically')) -Expected $true -Name 'the ambiguous-join finding explains why the source type could not be confirmed'
Assert-Equal -Actual (($findings | Where-Object Item -like "*= 'Other'").Status) -Expected 'WARN' -Name 'other non-enum values still warn'
$expired = $findings | Where-Object { $_.Workbook -eq 'agent-status' -and $_.Item -like "*= 'Expired'" }
Assert-Equal -Actual $expired.Status -Expected 'DOCUMENTED' -Name 'Expired is documented for Arc machines in ARG outside the typed REST enum'
Assert-Equal -Actual ([bool]($expired.Detail -match 'learn\.microsoft\.com/azure/azure-arc/servers/resource-graph-samples')) -Expected $true -Name 'Expired finding links to the ARG sample'
Assert-Equal -Actual (($findings | Where-Object Item -like "*= 'UnknownState'").Status) -Expected 'WARN' -Name 'other undocumented machine states still warn'

function Invoke-AzRestMethod { [pscustomobject]@{ StatusCode = 400; Content = '{"error":{"code":"InvalidQuery"}}' } }
$failedLive = $false
try { $null = Invoke-LiveCheck -Workbooks 'live.json' -Subs '00000000-0000-0000-0000-000000000001' }
catch { $failedLive = $_.Exception.Message -match 'HTTP 400' }
Assert-Equal -Actual $failedLive -Expected $true -Name 'a failed live query does not pass as zero populated fields'

# A case-mismatched property (CaseOnly) is real, stronger evidence than a free-form container (Freeform); the
# winner must not depend on which covered spec version happens to be checked first.
$specFreeform = [pscustomobject]@{ Service = 'hybridcompute'; Version = 'v1'; Track = 'stable'; Files = @{
  'f.json' = @{ definitions = @{ Machine = @{ type = 'object'; properties = @{ properties = @{ type = 'object'; additionalProperties = $true } } } } }
} }
$specCaseOnly = [pscustomobject]@{ Service = 'hybridcompute'; Version = 'v2'; Track = 'stable'; Files = @{
  'g.json' = @{ definitions = @{ Machine = @{ type = 'object'; properties = @{ properties = @{ type = 'object'; properties = @{ Status = @{ type = 'string' } } } } } } }
} }
function Get-ArgTableMap { @{ resources = @('microsoft.hybridcompute/machines') } }
function Get-WorkbookQueries([string]$Path) {
  [pscustomobject]@{ Queries = @([pscustomobject]@{ Name = 'fixture'; Query = "resources | where type =~ 'microsoft.hybridcompute/machines' | where properties.status == 'Connected'" }) }
}
foreach ($order in @(@($specFreeform, $specCaseOnly), @($specCaseOnly, $specFreeform))) {
  $script:specOrder = $order
  function Get-AllSpecs { @{ hybridcompute = $script:specOrder } }
  $orderFindings = Invoke-ContractCheck -Workbooks @('order-test.json')
  $statusFound = ($orderFindings | Where-Object Item -like '*properties.status').Status
  Assert-Equal -Actual $statusFound -Expected 'WARN' -Name "case-mismatch outranks free-form regardless of spec order (($($order[0].Version) checked first))"
}

# A property found in BOTH a stable and a preview spec must not be reported as preview-only.
$specStable = [pscustomobject]@{ Service = 'hybridcompute'; Version = 'v1'; Track = 'stable'; Files = @{
  's.json' = @{ definitions = @{ Machine = @{ type = 'object'; properties = @{ properties = @{ type = 'object'; properties = @{ agentVersion = @{ type = 'string' } } } } } } }
} }
$specPreview = [pscustomobject]@{ Service = 'hybridcompute'; Version = 'v2'; Track = 'preview'; Files = @{
  'p2.json' = @{ definitions = @{ Machine = @{ type = 'object'; properties = @{ properties = @{ type = 'object'; properties = @{ agentVersion = @{ type = 'string' } } } } } } }
} }
function Get-AllSpecs { @{ hybridcompute = @($specStable, $specPreview) } }
function Get-WorkbookQueries([string]$Path) {
  [pscustomobject]@{ Queries = @([pscustomobject]@{ Name = 'fixture'; Query = "resources | where type =~ 'microsoft.hybridcompute/machines' | where isnotempty(properties.agentVersion)" }) }
}
$previewFindings = Invoke-ContractCheck -Workbooks @('preview-test.json')
$avFinding = $previewFindings | Where-Object Item -like '*agentVersion'
Assert-Equal -Actual ([bool]($avFinding.Detail -match 'only in preview')) -Expected $false -Name 'a property found in both stable and preview specs is not reported as preview-only'

if ($script:fail) { Write-Host "$script:fail contract test(s) failed"; exit 1 }
Write-Host 'All contract tests passed'
