extends RefCounted
const Auth = preload("res://account_auth.gd")
const U = preload("res://updater.gd")
const STATE := "user://remembered-account.json"
const MAX_BLOB := 8192
# DPAPI CurrentUser binds encrypted credentials to the Windows profile.
# The static helper source is passed on the command line; secrets are sent
# only through an anonymous stdin pipe, never in arguments or plaintext files.
const PS_PREFIX := "$ErrorActionPreference='Stop'; $ProgressPreference='SilentlyContinue'; try { Add-Type -AssemblyName System.Security; $inputBytes=[Convert]::FromBase64String([Console]::ReadLine()); $entropy=[Text.Encoding]::UTF8.GetBytes('FTL.Launcher.RememberedAccount.v1'); "
const PS_SUFFIX := "; [Console]::WriteLine([Convert]::ToBase64String($result)); exit 0 } catch { exit 1 }"

static func supported() -> bool:
	return OS.get_name()=="Windows" and FileAccess.file_exists(_powershell())

static func _powershell() -> String:
	return OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")

static func read_state() -> Dictionary:
	if not FileAccess.file_exists(STATE): return {}
	var file:=FileAccess.open(STATE,FileAccess.READ)
	if file==null or file.get_length()>16384: return {}
	var parsed: Variant=JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary or parsed.get("version")!=1: return {}
	if not str(parsed.get("account","")) in Auth.ACCOUNTS: return {}
	return parsed

static func clear() -> bool:
	var ok:=true
	for path in [STATE,STATE+".tmp"]:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK: ok=false
	return ok

static func _dpapi(input: String, protect: bool) -> String:
	if not supported() or input.is_empty() or input.length()>MAX_BLOB: return ""
	var method:="Protect" if protect else "Unprotect"
	var command:=PS_PREFIX+"$result=[Security.Cryptography.ProtectedData]::"+method+"($inputBytes,$entropy,[Security.Cryptography.DataProtectionScope]::CurrentUser)"+PS_SUFFIX
	var process:=OS.execute_with_pipe(_powershell(),PackedStringArray(["-NoLogo","-NoProfile","-NonInteractive","-WindowStyle","Hidden","-Command",command]),false)
	if process.is_empty(): return ""
	var pid:=int(process.get("pid",-1))
	var pipe: FileAccess=process.get("stdio")
	if pid<=0 or pipe==null:
		if pid>0: OS.kill(pid)
		return ""
	if not pipe.store_line(input):
		OS.kill(pid)
		return ""
	var output:=PackedByteArray()
	var deadline:=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		var available:=pipe.get_length()
		if available>0:
			if output.size()+available>MAX_BLOB+16:
				OS.kill(pid)
				return ""
			output.append_array(pipe.get_buffer(available))
		var finished:=not OS.is_process_running(pid)
		if finished:
			# Drain the final bytes after the process has closed stdout.
			available=pipe.get_length()
			if available>0 and output.size()+available<=MAX_BLOB+16:
				output.append_array(pipe.get_buffer(available))
			if OS.get_process_exit_code(pid)!=0: return ""
			var answer:=output.get_string_from_utf8().strip_edges()
			if answer.is_empty() or answer.length()>MAX_BLOB or answer.contains("\n") or answer.contains("\r"): return ""
			return answer
		OS.delay_msec(15)
	OS.kill(pid)
	return ""

# Called only from the login worker, after a real password check.
static func authenticate(account: String, password: String, remember: bool) -> Dictionary:
	if not Auth.verify(account,password): return {"accepted":false}
	# Never retain a previous account credential when the new login succeeds.
	if not clear(): return {"accepted":true,"saved":false}
	var state: Dictionary={"version":1,"account":account}
	if remember and supported():
		var encrypted:=_dpapi(Marshalls.raw_to_base64(password.to_utf8_buffer()),true)
		if not encrypted.is_empty(): state["protected"]=encrypted
	var written:=U.atomic_write(STATE,state)
	if not written: clear()
	return {"accepted":true,"saved":written and (not remember or state.has("protected"))}

# Decrypt only for the current Windows user, then recheck the actual password
# against the current build's embedded verifier. No login-name-only bypass.
static func restore() -> String:
	if not supported(): return ""
	var state:=read_state()
	var account:=str(state.get("account",""))
	var blob:=str(state.get("protected",""))
	if not account in Auth.ACCOUNTS or blob.is_empty(): return ""
	var decoded:=_dpapi(blob,false)
	if not decoded.is_empty():
		var secret:=Marshalls.base64_to_raw(decoded).get_string_from_utf8()
		if Auth.verify(account,secret): return account
	# Password changes, foreign Windows profiles, and damaged ciphertext all
	# fall back to normal sign-in. Keep only the harmless username.
	clear()
	U.atomic_write(STATE,{"version":1,"account":account})
	return ""
