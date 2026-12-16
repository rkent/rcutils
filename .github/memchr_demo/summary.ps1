# Writes a table of each variant's outcomes, from the results.json run-variant.ps1 saves, to the
# job summary. Its heading is the environment variable TITLE.
#   pwsh summary.ps1 C:\w <probe: failure if the runtime's memchr is faulty, success if not>
param([Parameter(Mandatory)][string]$Root, [Parameter(Mandatory)][string]$Probe)

$variants = [ordered]@{
  before = 'Before the fix (jazzy)'
  pr = 'PR #625'
  loop = 'PR #625 + loop'
}
$cpu = [string](Get-CimInstance Win32_Processor | Select-Object -First 1).Name
$runtime = [string](Get-Item "$env:SystemRoot\System32\vcruntime140.dll").VersionInfo.FileVersion
$memchr = switch ($Probe) {
  'failure' { '**faulty**: memchr(s, 0, SIZE_MAX) misses the NUL, so the bug shows on this runner' }
  'success' {
    'right: the bug cannot show on this runner, so only mocked tests fail before the fix. ' +
    'Run again to land on an affected CPU'
  }
  default { "not known (probe: $Probe)" }
}

# Each variant's outcomes, and every check any variant ran, in the order first seen
$results = @{}
$names = [System.Collections.Generic.List[string]]::new()
foreach ($v in $variants.Keys) {
  $file = Join-Path $Root "$v\results.json"
  if (-not (Test-Path $file)) { continue }
  $results[$v] = Get-Content $file -Raw | ConvertFrom-Json
  foreach ($p in $results[$v].PSObject.Properties) {
    if (-not $names.Contains($p.Name)) { $names.Add($p.Name) }
  }
}

$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add("### $env:TITLE")
$lines.Add('')
$lines.Add("- CPU: $($cpu.Trim())")
$lines.Add("- vcruntime140.dll: $runtime")
$lines.Add("- Runtime memchr: $memchr")
$lines.Add('')
$lines.Add([string]::Join(' | ', [string[]](@('|') + @($variants.Values) + @(''))).Trim())
$lines.Add([string]::Join('|', [string[]](@('') + @('---') * ($variants.Count + 1) + @(''))))
foreach ($name in $names) {
  $cells = [System.Collections.Generic.List[string]]::new()
  $cells.Add($name)
  foreach ($v in $variants.Keys) {
    if (-not $results.ContainsKey($v)) { $cells.Add('not run'); continue }
    $value = $results[$v].$name
    $cells.Add($(if ($null -eq $value) { '-' } else { [string]$value }))
  }
  $lines.Add('| ' + [string]::Join(' | ', $cells) + ' |')
}
$lines.Add('')
$lines | Tee-Object -Append -FilePath $env:GITHUB_STEP_SUMMARY
