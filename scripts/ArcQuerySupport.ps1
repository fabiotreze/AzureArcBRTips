function Invoke-ArcReadRequest {
  param(
    [string]$Method, [string]$Path, [string]$Payload,
    [int]$MaxRetries = 5, [ref]$Throttles = [ref]0, [ref]$OtherRetries = [ref]0
  )

  $arguments = @{ Method = $Method; Path = $Path; ErrorAction = 'Stop' }
  if ($Payload) { $arguments.Payload = $Payload }
  for ($attempt = 0; ; $attempt++) {
    $response = Invoke-AzRestMethod @arguments
    if ($response.StatusCode -eq 200) { return $response }
    if ($response.StatusCode -notin 408, 429, 500, 502, 503, 504) { break }
    # Count real 429 (rate limiting) separately from the other transient codes, so a 500-then-200 retry is not
    # reported as if the service had throttled us.
    if ($response.StatusCode -eq 429) { $Throttles.Value++ } else { $OtherRetries.Value++ }
    if ($attempt -ge $MaxRetries) { break }

    $delay = [math]::Min(30, [math]::Pow(2, $attempt + 1))
    if ($response.Headers) {
      $retryAfter = [string]($response.Headers['Retry-After'] | Select-Object -First 1)
      $seconds = 0; $retryAt = [DateTimeOffset]::MinValue; $reset = [TimeSpan]::Zero
      if ([int]::TryParse($retryAfter, [ref]$seconds) -and $seconds -ge 0) { $delay = $seconds }
      elseif ([DateTimeOffset]::TryParse($retryAfter, [ref]$retryAt)) {
        $delay = [math]::Max(0, ($retryAt - [DateTimeOffset]::UtcNow).TotalSeconds)
      }
      $quotaReset = [string]($response.Headers['x-ms-user-quota-resets-after'] | Select-Object -First 1)
      if ([TimeSpan]::TryParse($quotaReset, [Globalization.CultureInfo]::InvariantCulture, [ref]$reset)) {
        $delay = [math]::Max($delay, $reset.TotalSeconds)
      }
    }
    Start-Sleep -Seconds ([math]::Ceiling($delay))
  }
  throw "HTTP $($response.StatusCode): $($response.Content)"
}

function Invoke-ArcGraphQuery {
  param([string]$Query, [string[]]$Subs, [int]$RowLimit = [int]::MaxValue,
        [int]$MaxRetries = 5, [ref]$Throttles = [ref]0, [ref]$OtherRetries = [ref]0)

  if ($Subs.Count -gt 1000) { throw 'ARG accepts at most 1,000 explicit subscriptions per query. Narrow the scope.' }
  $rows = [Collections.Generic.List[object]]::new()
  $skip = $null; $expected = $null
  $scopeTruncated = $false
  $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
  do {
    $options = @{ '$top' = [math]::Min(1000, $RowLimit - $rows.Count); resultFormat = 'objectArray' }
    if ($skip) { $options.'$skipToken' = $skip }
    $request = @{ query = $Query; options = $options }
    if ($Subs) { $request.subscriptions = @($Subs) }
    $payload = $request | ConvertTo-Json -Depth 10
    $response = Invoke-ArcReadRequest -Method POST -Path '/providers/Microsoft.ResourceGraph/resources?api-version=2022-10-01' `
      -Payload $payload -MaxRetries $MaxRetries -Throttles $Throttles -OtherRetries $OtherRetries
    if ($response.Headers -and [string]($response.Headers['x-ms-tenant-subscription-limit-hit'] | Select-Object -First 1) -eq 'true') {
      $scopeTruncated = $true
    }
    $page = $response.Content | ConvertFrom-Json -Depth 100
    if (-not $page.PSObject.Properties['count'] -or $page.count -isnot [long] -or $page.totalRecords -isnot [long] -or
        $page.data -isnot [array] -or [string]$page.resultTruncated -notin @('true', 'false')) {
      throw 'Invalid ARG response: expected count, totalRecords, resultTruncated and a data array.'
    }
    if ($page.count -ne $page.data.Count -or $page.count -gt $options.'$top' -or
        $page.totalRecords -lt ($rows.Count + $page.data.Count) -or
        ($null -ne $expected -and $page.totalRecords -ne $expected)) { throw 'Inconsistent ARG pagination metadata.' }
    $expected = $page.totalRecords
    foreach ($row in $page.data) { $rows.Add($row) }
    $skip = [string]$page.'$skipToken'
    $more = [string]$page.resultTruncated -eq 'true' -or $expected -gt $rows.Count -or [bool]$skip
    if ($skip -and -not $seen.Add($skip)) { throw 'ARG returned a repeated continuation token.' }
    if ($skip -and $page.count -eq 0) { throw 'ARG returned an empty page with a continuation token.' }
    if ($rows.Count -ge $RowLimit) { break }
  } while ($skip)

  [pscustomobject]@{ Rows = $rows.ToArray(); Truncated = $more -or $scopeTruncated }
}
