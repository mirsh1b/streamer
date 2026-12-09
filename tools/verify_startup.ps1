param([string]$Godot = $env:GODOT_EXE)
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
& (Join-Path $root 'check-startup.ps1') -Godot $Godot -Deep
exit $LASTEXITCODE
