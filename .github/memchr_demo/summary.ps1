# Writes a table of each variant's outcomes, from the results.json run-variant.ps1 saves, to the
# job summary. Its heading is the environment variable TITLE.
#   pwsh summary.ps1 C:\w <probe outcome: success or failure>
param([Parameter(Mandatory)][string]$Root, [Parameter(Mandatory)][string]$ProbeOutcome)

$variants = [ordered]@{
  before = 'Before the fix (jazzy)'
  pr = 'PR #625'
  loop = 'PR #625 + loop'
}
$cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
$runtime = (Get-Item "$env:SystemRoot\System32\vcruntime140.dll").VersionInfo.FileVersion
$memchr = switch ($ProbeOutcome) {
  'failure' { '**faulty**: memchr(s, 0, SIZE_MAX) misses the NUL, so the bug shows on this runner' }
  'success' {
    'right: the bug cannot show on this runner. Only the mocked test ' +
    '(memchr_misses_null_terminator) fails before the fix; run again to land on an affected CPU'
  }
  default { "not known (probe $ProbeOutcome)" }
}

$results = @{}
foreach ($v in $variants.Keys) {
  $file = Join-Path $Root "$v\results.json"
  $results[$v] = if (Test-Path $file) { Get-Content $file -Raw | ConvertFrom-Json } else { $null }
}
$names = @(
  'test_strdup.various_lengths',
  'test_strdup.memchr_misses_null_terminator',
  'test_strdup, the other tests',
  'strdup_demo.exe'
)

$lines = @(
  "### $env:TITLE",
  '',
  "- CPU: $cpu",
  "- vcruntime140.dll: $runtime",
  "- Runtime memchr: $memchr",
  '',
  '| | ' + ($variants.Values -join ' | ') + ' |',
  '|---|' + ('---|' * $variants.Count)
)
foreach ($name in $names) {
  $cells = foreach ($v in $variants.Keys) {
    if ($null -eq $results[$v]) { 'not run' } else { $results[$v].$name }
  }
  $lines += "| $name | " + ($cells -join ' | ') + ' |'
}
$lines += ''
$lines | Tee-Object -Append -FilePath $env:GITHUB_STEP_SUMMARY
