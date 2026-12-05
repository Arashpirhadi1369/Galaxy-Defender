# Galaxy Defender v1.0: actual Godot parser, wave tests, smoke tests on Windows.
# Example: .\tools\RUN_GODOT_CHECKS.ps1 -GodotExe "C:\Tools\Godot_v4.7.2-stable_win64.exe"
param([Parameter(Mandatory=$true)][string]$GodotExe)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
python (Join-Path $root 'tools\check_indent.py')
if ($LASTEXITCODE -ne 0) { throw 'GDScript indentation check failed.' }
python (Join-Path $root 'tools\check_structure.py')
if ($LASTEXITCODE -ne 0) { throw 'Offline structure check failed.' }
python (Join-Path $root 'tools\test_progression_data.py')
if ($LASTEXITCODE -ne 0) { throw 'Offline progression check failed.' }
python (Join-Path $root 'tools\test_phase7_static.py')
if ($LASTEXITCODE -ne 0) { throw 'Phase 7 static check failed.' }
python (Join-Path $root 'tools\test_phase8_static.py')
if ($LASTEXITCODE -ne 0) { throw 'Phase 8 static check failed.' }
python (Join-Path $root 'tools\test_v101_touch_static.py')
if ($LASTEXITCODE -ne 0) { throw 'v1.0.1 touch UI static check failed.' }
if (-not (Test-Path $GodotExe)) { throw "Godot executable not found: $GodotExe" }
$failed = $false
Write-Host "Checking Galaxy Defender at $root" -ForegroundColor Cyan
& $GodotExe --headless --path $root --import 2>&1 | Out-Host
if ($LASTEXITCODE -ne 0) { $failed = $true }
Get-ChildItem (Join-Path $root 'scripts') -Filter '*.gd' | ForEach-Object {
    Write-Host "CHECK $($_.Name)" -ForegroundColor Yellow
    $output = (& $GodotExe --headless --path $root --check-only --script "res://scripts/$($_.Name)" 2>&1 | Out-String)
    Write-Host $output
    if ($LASTEXITCODE -ne 0 -or $output -match '(SCRIPT ERROR|Parser Error|Parse Error)') { $script:failed = $true }
}
Write-Host 'Checking campaign and endless wave data...' -ForegroundColor Yellow
$output = (& $GodotExe --headless --path $root --script 'res://tools/test_wave_data.gd' 2>&1 | Out-String)
Write-Host $output
if ($LASTEXITCODE -ne 0 -or $output -match '(SCRIPT ERROR|Parser Error|Parse Error)') { $failed = $true }
Write-Host 'Running 120-frame headless smoke test...' -ForegroundColor Yellow
$output = (& $GodotExe --headless --path $root --quit-after 120 2>&1 | Out-String)
Write-Host $output
if ($LASTEXITCODE -ne 0 -or $output -match '(SCRIPT ERROR|Parser Error|Parse Error)') { $failed = $true }
Write-Host 'Running phase 7 pool/reuse and FPS-mode headless smoke test...' -ForegroundColor Yellow
$output = (& $GodotExe --headless --path $root --script 'res://tools/phase7_smoke.gd' 2>&1 | Out-String)
Write-Host $output
if ($LASTEXITCODE -ne 0 -or $output -match '(SCRIPT ERROR|Parser Error|Parse Error|PHASE7 FAIL)') { $failed = $true }
Write-Host 'Running final-phase countdown / menu smoke test...' -ForegroundColor Yellow
$output = (& $GodotExe --headless --path $root --script 'res://tools/phase8_smoke.gd' 2>&1 | Out-String)
Write-Host $output
if ($LASTEXITCODE -ne 0 -or $output -match '(SCRIPT ERROR|Parser Error|Parse Error|PHASE8 FAIL)') { $failed = $true }
if ($failed) { throw 'Godot checks FAILED; inspect the output above.' }
Write-Host 'Godot headless checks passed; visually test F5 and on Android.' -ForegroundColor Green
