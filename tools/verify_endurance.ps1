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
    $dialog.Title = 'Select Godot executable'
    $dialog.Filter = 'Godot executable (*.exe)|*.exe'
    if ($dialog.ShowDialog() -ne 'OK') { throw 'Godot not selected' }
    $Godot = $dialog.FileName
}
$console = $Godot -replace '\.exe$', '_console.exe'
if (Test-Path -LiteralPath $console) { $Godot = $console }
$out = Join-Path $root 'test-output'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$log = Join-Path $out 'endurance-local.log'
"Project: $root" | Set-Content -Encoding UTF8 $log
$ErrorActionPreference = 'Continue'
function Invoke-Check([string[]]$Arguments, [string]$Marker) {
    $lines = @(& $Godot @Arguments 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $lines | Tee-Object -FilePath $log -Append | Out-Host
    $bad = $lines -match 'SCRIPT ERROR:|Parse Error:|Failed to load script|Assertion failed'
    if ($code -ne 0 -or $bad -or ($Marker -and -not ($lines -match [regex]::Escape($Marker)))) {
        Write-Host "FAIL: see $log" -ForegroundColor Red
        exit 1
    }
}
Invoke-Check @('--version') ''
Invoke-Check @('--headless','--editor','--path',$root,'--quit') ''
foreach ($test in @('performance_model_test','match_engine_test','player_form_test','role_system_test','player_attributes_test')) {
    Invoke-Check @('--headless','--path',$root,'--script',"res://tests/$test.gd") 'PASS:'
}
for ($shard=0; $shard -lt 10; $shard++) {
    Invoke-Check @('--headless','--path',$root,'--script','res://tests/release_matches.gd','--',"$shard") "PASS: release shard $shard; 1000 matches"
}
"PASS: 10000 complete Godot matches, plus targeted regressions" | Tee-Object -FilePath $log -Append
