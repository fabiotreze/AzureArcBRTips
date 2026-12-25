#Requires -Version 7.0
<#
.SYNOPSIS
  Offline tests for Test-ArcWorkbookContract.ps1 (in-memory schemas; no network, no Azure).
  Testes offline do Test-ArcWorkbookContract.ps1 (schemas em memoria; sem rede, sem Azure).
.EXAMPLE
  pwsh -NoProfile -File .\scripts\Test-ArcWorkbookContract.Tests.ps1
#>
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
Assert-Equal (Get-Status 'properties.status') 'Found' 'direct property'
Assert-Equal (Get-Status 'properties.agentVersion') 'Found' 'property from allOf in another file'
Assert-Equal (Get-Status 'properties.nested.list.id') 'Found' 'property through array items'
Assert-Equal (Get-Status 'properties.settings.Anything.Deep') 'Freeform' 'free-form object'
Assert-Equal (Get-Status 'properties.Status') 'CaseOnly' 'case mismatch'
Assert-Equal (Get-Status 'properties.agentVersionX') 'Missing' 'unknown property'
Assert-Equal (Get-Status 'properties.brokenRef') 'Unknown' 'an unresolved $ref is Unknown, not treated as a missing property'
Assert-Equal ((Resolve-SpecRef -Ref 'b.json' -File 'a.json' -Spec $spec).File) 'b.json' '$ref without a # fragment resolves the whole referenced document, instead of throwing'
Assert-Equal ((Get-EnumValues (Find-SchemaPath -Root $root -File 'a.json' -Spec $spec -Segments 'properties', 'status').Leaf) -join ',') 'Connected,Disconnected,Error,AwaitingConnection' 'enum values'

$q = "resources`n| where type =~ 'microsoft.hybridcompute/machines'`n| extend s=tostring(properties.status), v=properties['agentVersion']`n| where s =~ 'Healthy' and properties.status in~ ('Connected','Expired')"
Assert-Equal ((Get-QueryPropertyPaths $q | ForEach-Object Text | Sort-Object -Unique) -join ',') 'properties.agentVersion,properties.status' 'property paths incl. bracket syntax'
Assert-Equal ((Get-QueryEnumChecks $q | ForEach-Object Literal | Sort-Object -Unique) -join ',') 'Connected,Expired,Healthy' 'enum literals incl. alias'
Assert-Equal (Get-QueryTypes $q) 'microsoft.hybridcompute/machines' 'type literal'
$aliasQuery = "resources | extend p = properties | extend s=tostring(p.status), a=p['agentVersion'], c=p.settings.architecture | where s == 'Expired'"
Assert-Equal ((Get-QueryPropertyPaths $aliasQuery | ForEach-Object Text | Sort-Object -Unique) -join ',') 'properties.agentVersion,properties.settings.architecture,properties.status' 'root property alias paths'
Assert-Equal ((Get-QueryEnumChecks $aliasQuery | ForEach-Object Literal) -join ',') 'Expired' 'enum through root property alias'
Assert-Equal (@(Get-QueryPropertyPaths "resources | extend p=properties | project x=other.p.status, y=somep.status").Count) 0 'alias does not match suffixes or nested fields'

$literalQuery = "resources | where SomeColumn == 'properties.inexistente'"
Assert-Equal (@(Get-QueryPropertyPaths $literalQuery | Where-Object { -not $_.InLiteral }).Count) 0 'a quoted literal is flagged InLiteral, not treated as a code reference'
$quotedPath = 'resources | project x=properties["status"]'
Assert-Equal (Get-QueryPropertyPaths $quotedPath).Text 'properties.status' 'double-quoted property accessors are also recognized'
$enumPaths = "resources | where properties.status == 'Connected' or properties.Status == 'WrongCase' // properties.status == 'comment'"
Assert-Equal ((Get-QueryEnumChecks $enumPaths | Sort-Object Literal | ForEach-Object { "$($_.Path)=$($_.Literal)" }) -join ',') 'properties.status=Connected,properties.Status=WrongCase' 'enum checks keep property casing and ignore comments'
$indexQuery = "resources | where properties.lista[0].inexistente == 'x'"
$idxPath = @(Get-QueryPropertyPaths $indexQuery)[0]
Assert-Equal $idxPath.Text 'properties.lista' 'a numeric index still stops segment parsing at the bracket'
Assert-Equal $idxPath.Unparsed $true 'a numeric index after a path is flagged Unparsed instead of silently truncated'
Assert-Equal (Get-QueryFirstLine "// c`nNotATable | take 1") 'NotATable | take 1' 'Get-QueryFirstLine skips leading comments like Get-QueryTable does'
Assert-Equal (Get-PropertyAccessExpression @('properties', 'foo.bar')) "properties['foo.bar']" "a bracket segment with an embedded dot stays bracketed, it is not re-joined into a nested properties.foo.bar path"
Assert-Equal (Get-PropertyAccessExpression @('properties', 'status')) 'properties.status' 'a simple identifier segment uses dot notation'
Assert-Equal ((Get-QueryEnumChecks "resources | where properties.status == 'connected'")[0].CaseSensitive) $true '== is a case-sensitive KQL comparison'
Assert-Equal ((Get-QueryEnumChecks "resources | where properties.status =~ 'connected'")[0].CaseSensitive) $false '=~ is a case-insensitive KQL comparison'
Assert-Equal ((Get-QueryEnumChecks "resources | where tolower(properties.status) == 'connected'")[0].CaseSensitive) $false 'tolower() on the key makes an == comparison case-insensitive in practice'
Assert-Equal (Get-QueryTable 'resources') 'resources' 'table of a single-line query'
Assert-Equal (Get-QueryTable "// c`nAdvisorResources | take 1") 'advisorresources' 'table after comment, case-insensitive'
Assert-Equal (Get-QueryTable "// c`nresourcechanges | where properties.targetResourceType =~ 'microsoft.azurearcdata/sqlserverlicenses'") 'resourcechanges' 'table of a change-history query'
Assert-Equal (Test-ArmPathInSpec -ArmPath '/providers/Microsoft.HybridCompute/osType/linux/agentVersions/latest' -Spec ([pscustomobject]@{ Files = @{ 'p.json' = @{ paths = @{ '/providers/Microsoft.HybridCompute/osType/{osType}/agentVersions/{version}' = @{ get = @{} } } } } })) '/providers/Microsoft.HybridCompute/osType/{osType}/agentVersions/{version}' 'ARM path template match'
Assert-Equal (Get-SourceNote -PathText 'properties.impactedField' -Types @('microsoft.resources/subscriptions', 'microsoft.advisor/recommendations')) 'Learn Resource Graph samples (Advisor, FinOps) and Advisor REST spec 2025-01-01' 'documented source, Advisor field'
Assert-Equal ([bool](Get-SourceNote -PathText 'properties.impactedField' -Types @('microsoft.policyinsights/policystates'))) $false 'source is scoped by resource type'
Assert-Equal ([bool](Get-SourceNote -PathText 'properties.hardwareProfile.vmSize' -Types @('microsoft.compute/virtualmachines'))) $true 'vmSize documented by Azure Policy alias'
Assert-Equal ([bool](Get-SourceNote -PathText 'properties.hardwareProfile.vmsize' -Types @('microsoft.compute/virtualmachines'))) $false 'a misspelled property casing does not inherit documented evidence'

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
Assert-Equal $documented.Count 4 'four SQL extension settings have public evidence for the change-key check'
Assert-Equal (@($documented | Where-Object Detail -match 'https://learn.microsoft.com/').Count) 4 'each documented setting reports a first-party reference'
Assert-Equal (($findings | Where-Object Item -like '*UnknownExample').Status) 'UNVERIFIED' 'unfamiliar settings remain unverified'
Assert-Equal (($findings | Where-Object { $_.Workbook -eq 'other' -and $_.Item -like '*LicenseType' }).Status) 'UNVERIFIED' 'other target types do not inherit SQL setting evidence'
Assert-Equal (@($findings | Where-Object { $_.Workbook -eq 'sentinels' -and $_.Status -eq 'DEFENSIVE' }).Count) 2 'two missing-value sentinels are reported outside the API enum'
Assert-Equal (($findings | Where-Object { $_.Workbook -eq 'bad-table' }).Status) 'FAIL' 'a comment before an unrecognized table still produces a finding, not silence'
Assert-Equal (($findings | Where-Object { $_.Workbook -eq 'bad-arm' }).Status) 'FAIL' 'malformed ARM query JSON produces a FAIL finding, not silence'
Assert-Equal (($findings | Where-Object { $_.Workbook -eq 'bad-method' }).Status) 'FAIL' 'a non-GET/GETARRAY ARM method fails even when the endpoint supports GET'
Assert-Equal (($findings | Where-Object { $_.Workbook -eq 'literal-before-path' -and $_.Layer -eq 'Property' }).Status) 'FAIL' 'a preceding string literal cannot suppress a real property reference'
$ambiguous = $findings | Where-Object { $_.Workbook -eq 'join-ambiguous' -and $_.Item -like '*properties.status' }
Assert-Equal $ambiguous.Status 'UNVERIFIED' 'a property found under only one of several joined/covered types is UNVERIFIED, not OK'
Assert-Equal ([bool]($ambiguous.Detail -match 'cannot be confirmed statically')) $true 'the ambiguous-join finding explains why the source type could not be confirmed'
Assert-Equal (($findings | Where-Object Item -like "*= 'Other'").Status) 'WARN' 'other non-enum values still warn'
$expired = $findings | Where-Object { $_.Workbook -eq 'agent-status' -and $_.Item -like "*= 'Expired'" }
Assert-Equal $expired.Status 'DOCUMENTED' 'Expired is documented for Arc machines in ARG outside the typed REST enum'
Assert-Equal ([bool]($expired.Detail -match 'learn\.microsoft\.com/azure/azure-arc/servers/resource-graph-samples')) $true 'Expired finding links to the ARG sample'
Assert-Equal (($findings | Where-Object Item -like "*= 'UnknownState'").Status) 'WARN' 'other undocumented machine states still warn'

function Invoke-AzRestMethod { [pscustomobject]@{ StatusCode = 400; Content = '{"error":{"code":"InvalidQuery"}}' } }
$failedLive = $false
try { $null = Invoke-LiveCheck -Workbooks 'live.json' -Subs '00000000-0000-0000-0000-000000000001' }
catch { $failedLive = $_.Exception.Message -match 'HTTP 400' }
Assert-Equal $failedLive $true 'a failed live query does not pass as zero populated fields'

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
  Assert-Equal $statusFound 'WARN' "case-mismatch outranks free-form regardless of spec order (($($order[0].Version) checked first))"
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
Assert-Equal ([bool]($avFinding.Detail -match 'only in preview')) $false 'a property found in both stable and preview specs is not reported as preview-only'

if ($script:fail) { Write-Host "$script:fail contract test(s) failed"; exit 1 }
Write-Host 'All contract tests passed'
