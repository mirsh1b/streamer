extends RefCounted
# Godot's Windows process map only tracks children created by OS.create_process.
# Keep a native PowerShell supervisor alive until its exact game process exits.
# Never use the unregistered game's PID with OS.is_process_running().
static func literal(value: String) -> String:
	return "'"+value.replace("'","''")+"'"

static func command(path: String,log_path: String,standalone: bool,headless: bool,session: String) -> String:
	var args := '--log-file "'+log_path+'"'
	if not standalone:
		args+=' --main-pack "'+path.get_base_dir().path_join("NextRound.pck")+'"'
	if headless: args+=" --headless --max-fps 60"
	var prefix := "$ErrorActionPreference='Stop'; $state="+literal(session+".started")+"; $end="+literal(session+".ended")+"; $cancel="+literal(session+".cancel")+"; $reply="+literal(session+".reply")+"; $log="+literal(log_path)+"; "
	var script := """
function Record($file,$value) {
    try { [IO.File]::WriteAllText($file,($value | ConvertTo-Json -Compress),[Text.UTF8Encoding]::new($false)) } catch {}
}
try {
    $p=Start-Process -FilePath %s -WorkingDirectory %s -ArgumentList %s -WindowStyle Normal -PassThru
    Record $state @{pid=$p.Id}
    $cancelled=$false
    while (-not $p.HasExited) {
        if ([IO.File]::Exists($cancel)) {
            Remove-Item -LiteralPath $cancel -ErrorAction SilentlyContinue
            try {
                $ready=$false
                if ([IO.File]::Exists($log)) { $ready=([IO.File]::ReadAllText($log)).Contains('MENU READY:') }
                if ($ready) { Record $reply @{ready=$true} }
                else { $p.Kill(); $p.WaitForExit(); $cancelled=$true; break }
            } catch { Record $reply @{error=$_.Exception.Message} }
        }
        Start-Sleep -Milliseconds 250
        $p.Refresh()
    }
    $p.WaitForExit()
    Record $end @{code=$p.ExitCode;cancelled=$cancelled}
    exit 0
} catch {
    Record $end @{error=$_.Exception.Message;cancelled=$false}
    exit 1
}
"""
	return prefix + (script % [literal(path),literal(path.get_base_dir()),literal(args)])

static func start(path: String,log_path: String,standalone: bool,headless: bool,session: String) -> int:
	var shell := OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	if not FileAccess.file_exists(shell): return -1
	if DirAccess.make_dir_recursive_absolute(session.get_base_dir())!=OK: return -1
	var probe := FileAccess.open(session+".probe",FileAccess.WRITE)
	if probe==null: return -1
	probe.close()
	DirAccess.remove_absolute(session+".probe")
	var encoded := Marshalls.raw_to_base64(command(path,log_path,standalone,headless,session).to_utf16_buffer())
	return OS.create_process(shell,PackedStringArray(["-NoLogo","-NoProfile","-NonInteractive","-WindowStyle","Hidden","-EncodedCommand",encoded]))

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path))!=OK: return {}
	return json.data if json.data is Dictionary else {}

static func cancel(session: String) -> int:
	DirAccess.remove_absolute(session+".reply")
	var file := FileAccess.open(session+".cancel",FileAccess.WRITE)
	if file==null: return FileAccess.get_open_error()
	file.store_string("cancel")
	file.flush()
	return file.get_error()

static func cleanup(session: String) -> void:
	if session.is_empty(): return
	for suffix in [".started",".ended",".cancel",".reply",".probe"]:
		DirAccess.remove_absolute(session+suffix)
