# Runs one variant's test_strdup, each test in a process of its own, and strdup_demo.exe, as
# build-variant.bat built them. Saves the outcomes in the variant's results.json for summary.ps1,
# and exits 1 if any failed. A program that crashes exits with an NTSTATUS such as 0xC0000005
# (access violation) or 0xC0000374 (heap corruption); 3 is abort().
#   pwsh run-variant.ps1 C:\w\before
param([Parameter(Mandatory)][string]$Dir)
# Report the programs' exit codes rather than stopping at the first that fails
$PSNativeCommandUseErrorActionPreference = $false

$build = Join-Path $Dir build
# From the build directory, so Windows loads that directory's rcutils.dll first
Set-Location $build

function Invoke-Check([string]$Name, [string]$Exe, [string[]]$Arguments) {
  # Write-Host: the function's output is its outcome alone
  Write-Host "::group::$Name"
  $output = & $Exe @Arguments 2>&1
  $code = $LASTEXITCODE
  # strdup_demo prints a line per wrong copy: keep the log short
  $output | Select-Object -Last 40 | ForEach-Object { Write-Host "$_" }
  Write-Host '::endgroup::'
  if ($code -eq 0) { return 'pass' }
  if ($code -eq 1) { return 'FAIL' }
  return ('CRASH 0x{0:X8}' -f $code)
}

# The tests, from gtest's listing: "suite." lines, each followed by "  test" lines
$tests = [System.Collections.Generic.List[string]]::new()
$suite = ''
foreach ($line in (& .\test_strdup.exe --gtest_list_tests)) {
  if ($line -match '^(\S+\.)$') { $suite = $Matches[1] }
  elseif ($line -match '^\s+(\S+)') { $tests.Add($suite + $Matches[1]) }
}
if ($tests.Count -eq 0) { Write-Error 'test_strdup listed no tests'; exit 2 }

$results = [ordered]@{}
foreach ($test in $tests) {
  $results[$test] = Invoke-Check $test '.\test_strdup.exe' @("--gtest_filter=$test")
}
$results['strdup_demo.exe'] = Invoke-Check 'strdup_demo.exe' '.\strdup_demo.exe' @()

foreach ($name in $results.Keys) { '{0,-45} {1}' -f $name, $results[$name] }
$results | ConvertTo-Json | Set-Content (Join-Path $Dir results.json)
if (@($results.Values | Where-Object { $_ -ne 'pass' }).Count -gt 0) { exit 1 }
exit 0
