extends RefCounted
# Driver probe from the original CPU module. No CUDA module is loaded until
# a real device, matching machine code/PTX and sufficiently new driver exist.
static func select(manifest: Dictionary, devices: PackedFloat64Array) -> Dictionary:
	if devices.size()<5 or (devices.size()-1)%4!=0: return {}
	var required: Variant=manifest.get("cuda_min_driver",0)
	if not (required is int or required is float) or not is_finite(float(required)) or float(required)!=floorf(float(required)) or required<0: return {}
	if not is_finite(devices[0]) or devices[0]<=0 or devices[0]<float(required): return {}
	var targets: Array[Dictionary]=[]
	var architecture: Variant=manifest.get("cuda_arch","")
	if not architecture is String: return {}
	for item in architecture.split(";",false):
		var pieces: PackedStringArray=item.split("-",false)
		if pieces.is_empty() or pieces.size()>2 or not pieces[0].is_valid_int(): return {}
		var sm := int(pieces[0])
		var kind: String=pieces[1] if pieces.size()==2 else "both"
		if sm<20 or sm>999 or kind not in ["real","virtual","both"]: return {}
		targets.append({"sm":sm,"kind":kind})
	var best: Dictionary={}
	for i in range(1,devices.size(),4):
		var valid := true
		for j in range(i,i+4):
			if not is_finite(devices[j]) or devices[j]!=floorf(devices[j]):
				valid=false
				break
		if not valid: continue
		var ordinal := int(devices[i])
		var major := int(devices[i+1])
		var minor := int(devices[i+2])
		var sms := int(devices[i+3])
		if ordinal<0 or ordinal>=64 or major<=0 or major>99 or minor<0 or minor>9 or sms<=0: continue
		var cc := major*10+minor
		var supported := false
		for target in targets:
			var sm: int=target["sm"]
			var kind: String=target["kind"]
			# Cubins are forward-compatible within a major architecture;
			# PTX can JIT on newer architectures (subject to driver support).
			if (kind!="virtual" and floori(float(sm)/10.0)==major and cc>=sm) or (kind!="real" and cc>=sm):
				supported=true
				break
		if not supported: continue
		if best.is_empty() or sms>int(best["sms"]) or (sms==int(best["sms"]) and cc>int(best["cc"])):
			best={"ordinal":ordinal,"cc":cc,"sms":sms,"driver":int(devices[0])}
	return best
