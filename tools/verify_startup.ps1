param([string]$Godot = "")
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $Godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command godot4 -ErrorAction SilentlyContinue }
    if ($cmd) { $Godot = $cmd.Source }
}
if (-not $Godot -or -not (Test-Path -LiteralPath $Godot)) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = 'Select your Godot 4.7.2 executable'
    $dialog.Filter = 'Godot executable (*.exe)|*.exe'
    if ($dialog.ShowDialog() -ne 'OK') { throw 'Godot executable not selected.' }
    $Godot = $dialog.FileName
}
$console = $Godot -replace '\.exe$', '_console.exe'
if (Test-Path -LiteralPath $console) { $Godot = $console }
$out = Join-Path $root 'test-output'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$log = Join-Path $out 'startup-local.log'
$old = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
"Project: $root" | Set-Content -Encoding UTF8 $log
& $Godot --version 2>&1 | Tee-Object -FilePath $log -Append
& $Godot --headless --editor --path $root --quit 2>&1 | Tee-Object -FilePath $log -Append
$importExit = $LASTEXITCODE
if ($importExit -eq 0 -and -not (Select-String -Path $log -Pattern 'SCRIPT ERROR:|Parse Error:|Failed to load script' -Quiet)) {
    & $Godot --headless --path $root --script res://tests/startup_test.gd 2>&1 | Tee-Object -FilePath $log -Append
    $runExit = $LASTEXITCODE
} else { $runExit = 1 }
$ErrorActionPreference = $old
$ok = $importExit -eq 0 -and $runExit -eq 0 -and (Select-String -Path $log -Pattern 'PASS: actual menu-to-career transition' -Quiet) -and -not (Select-String -Path $log -Pattern 'SCRIPT ERROR:|Parse Error:|Failed to load script' -Quiet)
if ($ok) { Write-Host "PASS: startup test" -ForegroundColor Green } else { Write-Host "FAIL: startup test; see $log" -ForegroundColor Red }
Write-Host "Report: $log"
if (-not $ok) { exit 1 }
