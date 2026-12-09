param(
    [string]$Godot = $env:GODOT_EXE,
    [switch]$Launch,
    [switch]$Deep
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
if (-not $Godot) {
    foreach ($name in @('godot4_console.exe','godot_console.exe','godot4.exe','godot.exe','godot4','godot')) {
        $command = Get-Command $name -ErrorAction SilentlyContinue
        if ($command) { $Godot = $command.Source; break }
    }
}
if (-not $Godot) {
    Write-Host 'Set GODOT_EXE or pass -Godot "C:\path\Godot_v4.7.2-stable_win64_console.exe".'
    exit 2
}
if (Test-Path -LiteralPath $Godot -PathType Leaf) {
    $Godot = (Resolve-Path -LiteralPath $Godot).Path
} else {
    $command = Get-Command $Godot -ErrorAction SilentlyContinue
    if (-not $command) { Write-Host 'Godot executable not found.'; exit 2 }
    $Godot = $command.Source
}
$report = Join-Path $root 'test-output'
New-Item -ItemType Directory -Force -Path $report | Out-Null
$bad = 'SCRIPT ERROR:|Parse Error:|Compile Error:|Failed to load script|Failed to instantiate an autoload|Failed to create an autoload|Assertion failed'
function Test-Step {
    param([string]$Name,[string[]]$Arguments,[string]$PassMarker,[int]$TimeoutSeconds)
    $out = Join-Path $report "$Name.stdout.log"
    $err = Join-Path $report "$Name.stderr.log"
    Write-Host "Checking $Name..."
    $p = Start-Process -FilePath $Godot -ArgumentList $Arguments -WorkingDirectory $root -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    if (-not $p.WaitForExit($TimeoutSeconds * 1000)) {
        Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
        Write-Host "FAIL: $Name timed out. Logs: $report"
        return $false
    }
    $p.WaitForExit()
    $log = (Get-Content -LiteralPath $out -Raw) + "`n" + (Get-Content -LiteralPath $err -Raw)
    if ($p.ExitCode -ne 0 -or $log -match $bad -or ($PassMarker -and -not $log.Contains($PassMarker))) {
        Write-Host "FAIL: $Name (exit $($p.ExitCode))"
        Write-Host $log
        return $false
    }
    Write-Host "PASS: $Name"
    return $true
}
if (-not (Test-Step -Name 'engine' -Arguments @('--version') -PassMarker '' -TimeoutSeconds 20)) { exit 1 }
if (-not (Test-Step -Name 'import' -Arguments @('--headless','--editor','--path','.','--quit') -PassMarker '' -TimeoutSeconds 180)) { exit 1 }
if (-not (Test-Step -Name 'compile' -Arguments @('--headless','--path','.','--script','res://tests/compile_all.gd') -PassMarker 'PASS: all production scripts loaded' -TimeoutSeconds 120)) { exit 1 }
if (-not (Test-Step -Name 'save-recovery' -Arguments @('--headless','--path','.','--script','res://tests/save_recovery_boot_test.gd') -PassMarker 'PASS: independent save autoload' -TimeoutSeconds 60)) { exit 1 }
if (-not (Test-Step -Name 'menu-boot' -Arguments @('--headless','--path','.','--script','res://tests/menu_boot_test.gd') -PassMarker 'PASS: main menu boot' -TimeoutSeconds 60)) { exit 1 }
if ($Deep) {
    if (-not (Test-Step -Name 'career-startup' -Arguments @('--headless','--path','.','--script','res://tests/startup_test.gd') -PassMarker 'PASS: actual menu-to-career transition' -TimeoutSeconds 600)) { exit 1 }
}
Write-Host "PASS: startup preflight. Logs: $report"
if ($Launch) {
    Start-Process -FilePath $Godot -ArgumentList @('--path','.') -WorkingDirectory $root
}
exit 0
