# Runs one variant's test_strdup, test by test, and strdup_demo.exe, as build-variant.bat built
# them. Saves the outcomes in the variant's results.json for summary.ps1, and exits 1 if any
# failed. A program that crashes exits with an NTSTATUS such as 0xC0000005 (access violation) or
# 0xC0000374 (heap corruption).
#   pwsh run-variant.ps1 C:\w\before
param([Parameter(Mandatory)][string]$Dir)
# Report the programs' exit codes rather than stopping at the first that fails
$PSNativeCommandUseErrorActionPreference = $false

$build = Join-Path $Dir build
# The new tests one by one, so that a crash in one does not hide the other's outcome
$checks = [ordered]@{
  'test_strdup.various_lengths' = @('test_strdup.exe', '--gtest_filter=test_strdup.various_lengths')
  'test_strdup.memchr_misses_null_terminator' =
    @('test_strdup.exe', '--gtest_filter=test_strdup.memchr_misses_null_terminator')
  'test_strdup, the other tests' =
    @('test_strdup.exe', '--gtest_filter=-test_strdup.various_lengths:test_strdup.memchr_misses_null_terminator')
  'strdup_demo.exe' = @('strdup_demo.exe')
}

$results = [ordered]@{}
foreach ($name in $checks.Keys) {
  $exe, $arguments = $checks[$name]
  "::group::$name"
  # From the build directory, so Windows loads that directory's rcutils.dll first
  Push-Location $build
  $output = & ".\$exe" @arguments 2>&1
  $code = $LASTEXITCODE
  Pop-Location
  # strdup_demo prints a line per wrong copy: keep the log short
  $output | Select-Object -Last 40
  "::endgroup::"
  $outcome = switch ($code) {
    0 { 'pass' }
    1 { 'FAIL' }
    default { 'CRASH 0x{0:X8}' -f $code }
  }
  "{0,-45} {1}" -f $name, $outcome
  $results[$name] = $outcome
}

$results | ConvertTo-Json | Set-Content (Join-Path $Dir results.json)
if ($results.Values | Where-Object { $_ -ne 'pass' }) { exit 1 }
