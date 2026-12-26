# Validates, then compiles for the FR265 with the SDK chosen in Garmin's SDK Manager.
# Usage: powershell -File tools\build.ps1 -Key C:\path\to\developer_key.der [-Run | -Test]
param([Parameter(Mandatory)][string]$Key, [switch]$Run, [switch]$Test)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$ciq = Join-Path $env:APPDATA 'Garmin\ConnectIQ'
$cfg = Join-Path $ciq 'current-sdk.cfg'

if (-not (Test-Path $cfg)) { throw "No active Connect IQ SDK ($cfg). Install one with SDK Manager." }
$sdk = (Get-Content $cfg -Raw).Trim()
$bin = Join-Path $sdk 'bin'
if (-not (Test-Path (Join-Path $bin 'monkeyc.bat'))) { throw "monkeyc.bat not found in $bin" }
if (-not (Test-Path (Join-Path $ciq 'Devices\fr265'))) { throw 'fr265 device files missing. Download them in SDK Manager.' }
if (-not (Test-Path $Key)) { throw "Developer key not found: $Key" }

python (Join-Path $root 'tools\validate_project.py')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$name = if ($Test) { 'MinimalRings-test.prg' } else { 'MinimalRings.prg' }
$out = Join-Path $root "bin\$name"
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null
$compile = @('-d', 'fr265', '-f', (Join-Path $root 'monkey.jungle'), '-o', $out, '-y', $Key, '-w', '-l', '3')
if ($Test) { $compile += '-t' }
& (Join-Path $bin 'monkeyc.bat') @compile
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Output "Built $out"

if (-not ($Run -or $Test)) { exit 0 }

if (-not (Get-Process simulator -ErrorAction SilentlyContinue)) {
    Start-Process (Join-Path $bin 'simulator.exe')
    Start-Sleep -Seconds 5
}
if ($Test) {
    # monkeydo's exit code does not reflect test failures, so read its summary line.
    & (Join-Path $bin 'monkeydo.bat') $out fr265 /t | Tee-Object -Variable log
    if (-not ($log -match '^PASSED \(')) { throw 'Unit tests did not pass.' }
} else {
    & (Join-Path $bin 'monkeydo.bat') $out fr265
    exit $LASTEXITCODE
}
