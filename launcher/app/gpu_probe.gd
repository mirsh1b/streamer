extends RefCounted
# Driver-only local capability query, without Toolkit or gameplay.
const Selector = preload("res://cuda_device_select.gd")
const PS = """
$ErrorActionPreference='Stop'
$r=@{adapters=@();devices=@();driver=0;state='unknown'}
try {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class NrCudaProbe {
    [DllImport("nvcuda.dll"),DefaultDllImportSearchPaths(DllImportSearchPath.System32)] public static extern int cuInit(uint flags);
    [DllImport("nvcuda.dll"),DefaultDllImportSearchPaths(DllImportSearchPath.System32)] public static extern int cuDriverGetVersion(out int version);
    [DllImport("nvcuda.dll"),DefaultDllImportSearchPaths(DllImportSearchPath.System32)] public static extern int cuDeviceGetCount(out int count);
    [DllImport("nvcuda.dll"),DefaultDllImportSearchPaths(DllImportSearchPath.System32)] public static extern int cuDeviceGet(out int device,int ordinal);
    [DllImport("nvcuda.dll"),DefaultDllImportSearchPaths(DllImportSearchPath.System32)] public static extern int cuDeviceGetAttribute(out int value,int attribute,int device);
    [DllImport("nvcuda.dll",CharSet=CharSet.Ansi,ExactSpelling=true),DefaultDllImportSearchPaths(DllImportSearchPath.System32)] public static extern int cuDeviceGetName(StringBuilder name,int len,int device);
}
'@
    $driver=0; $count=0
    $init=[NrCudaProbe]::cuInit(0)
    if ($init -eq 100) { $r.state='no_device' }
    elseif ($init -ne 0) { $r.state='driver_error' }
    elseif ([NrCudaProbe]::cuDriverGetVersion([ref]$driver) -eq 0 -and [NrCudaProbe]::cuDeviceGetCount([ref]$count) -eq 0) {
        $r.driver=$driver; $r.state='ok'
        for ($i=0; $i -lt [Math]::Min(64,$count); $i++) {
            $dev=0; $major=0; $minor=0; $sms=0; $mode=0
            if ([NrCudaProbe]::cuDeviceGet([ref]$dev,$i) -ne 0) { $r.state='partial'; continue }
            if ([NrCudaProbe]::cuDeviceGetAttribute([ref]$major,75,$dev) -ne 0 -or [NrCudaProbe]::cuDeviceGetAttribute([ref]$minor,76,$dev) -ne 0 -or [NrCudaProbe]::cuDeviceGetAttribute([ref]$sms,16,$dev) -ne 0 -or [NrCudaProbe]::cuDeviceGetAttribute([ref]$mode,20,$dev) -ne 0) { $r.state='partial'; continue }
            $name=New-Object System.Text.StringBuilder 256
            if ([NrCudaProbe]::cuDeviceGetName($name,256,$dev) -ne 0) { $r.state='partial'; continue }
            $r.devices+=@{ordinal=$i;major=$major;minor=$minor;sms=$sms;mode=$mode;name=$name.ToString()}
        }
    }
} catch { $r.state='driver_error' }
try { $r.adapters=@(Get-CimInstance Win32_VideoController -OperationTimeoutSec 3 -ErrorAction Stop | Select-Object -First 16 -ExpandProperty Name) } catch {}
[IO.File]::WriteAllText($output,($r | ConvertTo-Json -Depth 5 -Compress),[Text.UTF8Encoding]::new($false))
"""
static func start(path: String) -> int:
	if OS.get_name()!="Windows": return -1
	var root:=OS.get_environment("SystemRoot")
	if root.is_empty(): return -1
	var shell:=root.path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	if not FileAccess.file_exists(shell): return -1
	var script: String="$output='"+path.replace("'","''")+"'; "+PS
	return OS.create_process(shell,PackedStringArray(["-NoLogo","-NoProfile","-NonInteractive","-WindowStyle","Hidden","-EncodedCommand",Marshalls.raw_to_base64(script.to_utf16_buffer())]))

static func evaluate(raw: Dictionary,manifest: Dictionary) -> Dictionary:
	if raw.is_empty(): return {"state":"unknown","name":"","reason":"Не удалось проверить драйвер CUDA"}
	if raw.get("state")=="timeout": return {"state":"unknown","name":"","reason":"Проверка GPU не завершилась · доступен CPU"}
	var adapters: Array[String]=[]
	var raw_adapters: Variant=raw.get("adapters",[])
	if not raw_adapters is Array: raw_adapters=[]
	for name in raw_adapters:
		var clean:=str(name).strip_edges().left(160)
		if not clean.is_empty() and not clean in adapters: adapters.append(clean)
	var version: Variant=raw.get("driver",0)
	if not (version is int or version is float) or not is_finite(float(version)): version=0
	var packet:=PackedFloat64Array([float(version)])
	var names: Dictionary={}
	var detected: Array[String]=[]
	var raw_devices: Variant=raw.get("devices",[])
	if not raw_devices is Array: raw_devices=[]
	for item in raw_devices:
		if not item is Dictionary: continue
		var valid:=true
		for key in ["ordinal","major","minor","sms","mode"]:
			var value: Variant=item.get(key)
			if not (value is int or value is float) or not is_finite(float(value)) or float(value)!=floorf(float(value)) or absf(float(value))>1000000.0: valid=false
		if not valid: continue
		var ordinal:=int(item.get("ordinal",-1))
		var name:=str(item.get("name","")).strip_edges().left(160)
		if not name.is_empty(): detected.append(name)
		if ordinal<0 or ordinal>=64 or name.is_empty() or int(item.get("mode",2))==2: continue
		names[ordinal]=name
		packet.append_array(PackedFloat64Array([ordinal,int(item.get("major",0)),int(item.get("minor",0)),int(item.get("sms",0))]))
	var hardware_name:= " / ".join(detected) if not detected.is_empty() else " / ".join(adapters)
	if detected.is_empty() and not adapters.is_empty():
		var known:=true
		for name in adapters:
			var lower:=name.to_lower()
			if not ("amd" in lower or "radeon" in lower or "intel" in lower) or "nvidia" in lower: known=false
		if known: return {"state":"unsupported","name":hardware_name,"reason":"CUDA требует совместимую NVIDIA"}
	if raw.get("state")=="no_device": return {"state":"unsupported","name":hardware_name,"reason":"Драйвер не обнаружил CUDA-устройство"}
	var required: Dictionary={"cuda_arch":manifest.get("native_cuda_arch",""),"cuda_min_driver":manifest.get("native_cuda_min_driver",0)}
	var minimum: Variant=required["cuda_min_driver"]
	if not required["cuda_arch"] is String or str(required["cuda_arch"]).is_empty() or not (minimum is int or minimum is float) or not is_finite(float(minimum)) or float(minimum)!=floorf(float(minimum)) or float(minimum)<=0:
		return {"state":"unknown","name":hardware_name,"reason":"Требования CUDA-пакета не подтверждены"}
	var selected:=Selector.select(required,packet)
	if not selected.is_empty():
		var cc:=int(selected["cc"])
		var driver:=int(selected["driver"])
		return {"state":"supported","name":str(names.get(int(selected["ordinal"]),hardware_name)),"reason":"Поддерживается · SM %d.%d · CUDA API %d.%d"%[floori(float(cc)/10.0),cc%10,floori(float(driver)/1000.0),floori(float(driver%1000)/10.0)]}
	if packet.size()>1 and packet[0]<float(required["cuda_min_driver"]):
		return {"state":"unsupported","name":hardware_name,"reason":"Драйвер NVIDIA слишком старый"}
	if raw.get("state")=="ok": return {"state":"unsupported","name":hardware_name,"reason":"Нет совместимого CUDA-устройства"}
	return {"state":"unknown","name":hardware_name,"reason":"Драйвер CUDA недоступен · проверь драйвер NVIDIA"}
