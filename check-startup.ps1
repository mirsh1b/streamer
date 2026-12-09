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
    $local = Get-ChildItem -LiteralPath $root -Filter 'Godot*.exe' -File | Sort-Object Name | Select-Object -First 1
    if ($local) { $Godot = $local.FullName }
}
if (-not $Godot) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = 'Select your Godot executable'
    $dialog.Filter = 'Godot executable (*.exe)|*.exe'
    if ($dialog.ShowDialog() -ne 'OK') { exit 2 }
    $Godot = $dialog.FileName
}
if (Test-Path -LiteralPath $Godot -PathType Leaf) {
    $Godot = (Resolve-Path -LiteralPath $Godot).Path
} else {
    $command = Get-Command $Godot -ErrorAction SilentlyContinue
    if (-not $command) { Write-Host 'Godot executable not found.'; exit 2 }
    $Godot = $command.Source
}
$gameExe = $Godot
if ($Godot -notmatch '_console\.exe$') {
    $console = $Godot -replace '\.exe$', '_console.exe'
    if (Test-Path -LiteralPath $console -PathType Leaf) { $Godot = $console }
}
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$report = Join-Path $root "test-output\startup-$stamp"
New-Item -ItemType Directory -Force -Path $report | Out-Null
New-Item -ItemType File -Force -Path (Join-Path $root 'test-output\.gdignore') | Out-Null
$bad = 'SCRIPT ERROR:|Parse Error:|Compile Error:|Failed to load script|Failed to instantiate an autoload|Failed to create an autoload|Assertion failed|Failed to load resource|has no resource loaders'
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
    $log = [string](Get-Content -LiteralPath $out -Raw) + "`n" + [string](Get-Content -LiteralPath $err -Raw)
    if ($p.ExitCode -ne 0 -or $log -match $bad -or ($PassMarker -and -not $log.Contains($PassMarker))) {
        Write-Host "FAIL: $Name (exit $($p.ExitCode))"
        Write-Host $log
        return $false
    }
    Write-Host "PASS: $Name"
    return $true
}
function Test-Preflight {
    param([string]$Pass)
    if (-not (Test-Step -Name "$Pass-import" -Arguments @('--headless','--path','.','--import') -PassMarker '' -TimeoutSeconds 240)) { return $false }
    if (-not (Test-Step -Name "$Pass-compile" -Arguments @('--headless','--path','.','--script','res://tests/compile_all.gd') -PassMarker 'PASS: all production scripts loaded' -TimeoutSeconds 120)) { return $false }
    if (-not (Test-Step -Name "$Pass-art" -Arguments @('--headless','--path','.','--script','res://tests/optional_art_test.gd') -PassMarker 'PASS: optional AIM artwork' -TimeoutSeconds 60)) { return $false }
    if (-not (Test-Step -Name "$Pass-save-recovery" -Arguments @('--headless','--path','.','--script','res://tests/save_recovery_boot_test.gd') -PassMarker 'PASS: independent save autoload' -TimeoutSeconds 60)) { return $false }
    if (-not (Test-Step -Name "$Pass-menu" -Arguments @('--headless','--path','.','--script','res://tests/menu_boot_test.gd') -PassMarker 'PASS: main menu boot' -TimeoutSeconds 60)) { return $false }
    if (-not (Test-Step -Name "$Pass-career-boot" -Arguments @('--headless','--path','.','--script','res://tests/career_boot_fast_test.gd') -PassMarker 'PASS: fast saved-career boot and four AIM tabs' -TimeoutSeconds 180)) { return $false }
    if ($Deep) {
        if (-not (Test-Step -Name "$Pass-career-startup" -Arguments @('--headless','--path','.','--script','res://tests/startup_test.gd') -PassMarker 'PASS: actual menu-to-career transition' -TimeoutSeconds 600)) { return $false }
    }
    # Recompile in a fresh process, not the same resource cache.
    if (-not (Test-Step -Name "$Pass-recheck" -Arguments @('--headless','--path','.','--script','res://tests/compile_all.gd') -PassMarker 'PASS: all production scripts loaded' -TimeoutSeconds 120)) { return $false }
    return $true
}
# Prevent diagnostic runs from reading or writing normal Windows user:// data.
# Restore environment before launching the actual game.
$originalAppData = $env:APPDATA
$originalLocal = $env:LOCALAPPDATA
$isolated = Join-Path $report 'isolated-user-data'
New-Item -ItemType Directory -Force -Path $isolated | Out-Null
$ok = $false
try {
    $env:APPDATA = $isolated
    $env:LOCALAPPDATA = $isolated
    if (-not (Test-Step -Name 'engine' -Arguments @('--version') -PassMarker '' -TimeoutSeconds 20)) { exit 1 }
    $ok = Test-Preflight 'first'
    if (-not $ok) {
        # Only the project's generated .godot directory is moved. Never delete
        # source assets, .import descriptors, or any user career files.
        $cache = Join-Path $root '.godot'
        if (Test-Path -LiteralPath $cache) {
            $item = Get-Item -LiteralPath $cache -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Refusing to move linked .godot directory.' }
            $running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'Godot*' }
            if ($running) { throw 'Close other Godot processes before automatic import-cache recovery.' }
            Move-Item -LiteralPath $cache -Destination (Join-Path $report 'original-godot-cache')
        }
        Write-Host 'Rebuilding generated import cache and repeating all startup checks.'
        $ok = Test-Preflight 'recovery'
    }
} finally {
    $env:APPDATA = $originalAppData
    $env:LOCALAPPDATA = $originalLocal
}
if (-not $ok) {
    Write-Host "FAIL: startup validation. Logs: $report"
    exit 1
}
Write-Host "PASS: startup preflight and independent recheck. Logs: $report"
if ($Launch) {
    Start-Process -FilePath $gameExe -ArgumentList @('--path','.') -WorkingDirectory $root
}
exit 0
