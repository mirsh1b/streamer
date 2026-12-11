param([Parameter(Mandatory=$true)][string]$Launcher)
$ErrorActionPreference = 'Stop'
$env:NR_LAUNCHER_TEST = '1'
$source = (Resolve-Path $Launcher).Path
$work = Join-Path $env:RUNNER_TEMP ('NR self update test ' + [Guid]::NewGuid().ToString('N'))
$jobs = Join-Path $env:APPDATA 'Godot/app_userdata/NEXT ROUND Launcher/launcher_updates'
New-Item -ItemType Directory -Force $work,$jobs | Out-Null
$original = (Get-FileHash $source -Algorithm SHA256).Hash.ToLowerInvariant()
function Check-Update([string]$mode) {
    $target = Join-Path $work "$mode.exe"
    Copy-Item $source $target -Force
    $token = [Guid]::NewGuid().ToString('N')
    $part = "$target.$token.part"
    $backup = "$target.$token.previous.exe"
    $helper = Join-Path $jobs "$token.exe"
    Copy-Item $source $helper
    if ($mode -eq 'rollback') { Copy-Item "$env:SystemRoot\System32\where.exe" $part }
    else { Copy-Item $source $part }
    $hash = (Get-FileHash $part -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($mode -eq 'corrupt') { $hash = 'f' * 64 }
    $parent = Start-Process -FilePath $target -ArgumentList '--headless' -PassThru
    try {
        Start-Sleep -Milliseconds 600
        if ($parent.HasExited) { throw 'Original exited before update' }
        $job = @{
            target=$target; parent=$parent.Id; old_sha=$original; headless=$true
            manifest=@{number=2;attempt=1;tag='nr-launcher-build-2-1';commit=('d'*40);size=(Get-Item $part).Length;sha256=$hash}
        }
        # Windows PowerShell 5.1 has no utf8NoBOM encoding name.
        # Write BOM-free JSON in both Windows PowerShell and pwsh.
        $jobJson = $job | ConvertTo-Json -Depth 5
        [System.IO.File]::WriteAllText((Join-Path $jobs "$token.json"), $jobJson, (New-Object System.Text.UTF8Encoding($false)))
        $worker = Start-Process -FilePath $helper -ArgumentList @('--headless','--','--apply-launcher-update',$token) -PassThru
        if ($mode -ne 'corrupt') {
            Start-Sleep -Milliseconds 500
            if ($worker.HasExited) { throw 'Helper exited before old process closed' }
            Stop-Process -Id $parent.Id -Force
            $parent.WaitForExit()
        }
        if (!$worker.WaitForExit(70000)) { Stop-Process -Id $worker.Id -Force; throw 'Helper timeout' }
        $resultPath = Join-Path $jobs "$token.result.json"
        if (!(Test-Path $resultPath)) { throw "No update result; exit $($worker.ExitCode)" }
        $result = Get-Content $resultPath -Raw | ConvertFrom-Json
        Write-Host "$mode : $($result.message)"
        if ($mode -eq 'success') {
            if (!$result.ok -or $worker.ExitCode -ne 0 -or (Test-Path $backup) -or !(Test-Path (Join-Path $jobs "$token.ready"))) { throw 'Replacement, boot acknowledgement or backup cleanup failed' }
        } elseif ($mode -eq 'corrupt') {
            if ($result.ok -or (Test-Path $backup) -or $parent.HasExited) { throw 'Corrupt asset changed running launcher' }
        } else {
            if ($result.ok -or $result.message -notmatch 'original restored') { throw 'Failed boot did not restore original' }
        }
        if ((Get-FileHash $target -Algorithm SHA256).Hash.ToLowerInvariant() -ne $original) { throw 'Unexpected target hash' }
    } finally {
        if (!$parent.HasExited) { Stop-Process -Id $parent.Id -Force -ErrorAction SilentlyContinue }
        # A repeated success case deliberately reuses the same executable.
        # Stop-Process requests termination, but the Windows image can remain
        # locked until the exact process has exited. Wait before the next copy.
        $children = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $target })
        foreach ($child in $children) {
            if (!$child.HasExited) { Stop-Process -Id $child.Id -Force -ErrorAction SilentlyContinue }
            if (!$child.WaitForExit(10000)) { throw "Launcher fixture process $($child.Id) did not exit" }
        }
        if (!$parent.WaitForExit(10000)) { throw 'Original launcher fixture did not exit' }
        # The file can also be briefly held by the OS after process exit.
        # Require exclusive access to the actual fixture before reusing it.
        $deadline = [DateTime]::UtcNow.AddSeconds(10)
        do {
            try {
                $handle = [System.IO.File]::Open($target, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::None)
                $handle.Dispose()
                break
            } catch [System.IO.IOException] {
                if ([DateTime]::UtcNow -ge $deadline) { throw }
                Start-Sleep -Milliseconds 100
            }
        } while ($true)
    }
}
Check-Update 'corrupt'
Check-Update 'success'
Check-Update 'success'
Check-Update 'rollback'
if (Get-ChildItem -LiteralPath $work -Filter 'success.exe.*.previous.exe') { throw 'Successful updates accumulated backup EXEs' }
Write-Host 'PASS: Windows locked EXE handoff, boot acknowledgement, rejected corrupt update and automatic rollback; no duplicate backups after repeated updates'
