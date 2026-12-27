$script:PaygSnapshotColumns = 'Snapshot', 'CapturedAtUtc', 'HostId', 'MachineName', 'SubscriptionId', 'ResourceGroup',
  'Scenario', 'Check', 'Findings', 'LicenseType', 'UsePhysicalCoreLicense', 'PhysicalCoreLicensePlans', 'EnableESU',
  'ArcStatus', 'ExtensionState', 'ExtensionVersion', 'Instances', 'TopEdition', 'Editions', 'Versions',
  'CoreEstimateNotBilling', 'LastInstanceInventory'

function Export-PaygCsv {
  param([string]$Path, [object[]]$Rows, [string[]]$Columns)
  if ($Rows.Count) {
    $Rows | Select-Object -Property $Columns | Export-Csv -LiteralPath $Path -NoClobber -Encoding utf8NoBOM
  } else {
    $header = '"' + ($Columns -join '","') + '"' + [Environment]::NewLine
    $file = [IO.File]::Open($Path, [IO.FileMode]::CreateNew)
    try {
      $bytes = [Text.Encoding]::UTF8.GetBytes($header)
      $file.Write($bytes, 0, $bytes.Length)
    } finally { $file.Dispose() }
  }
}

function Get-PaygScopeHash {
  param([string[]]$Subscriptions)
  $normalized = [string[]]@($Subscriptions | ForEach-Object { $_.Trim().ToLowerInvariant() } | Sort-Object -Unique)
  [array]::Sort($normalized, [StringComparer]::Ordinal)
  $stream = [IO.MemoryStream]::new([Text.Encoding]::UTF8.GetBytes($normalized -join "`n"))
  try { (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
  finally { $stream.Dispose() }
}
