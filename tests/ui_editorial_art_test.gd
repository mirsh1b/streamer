extends SceneTree
const Art = preload("res://scripts/ui_editorial_art.gd")
const KINDS := ["AIM","UTILITY","MOVEMENT","GAME SENSE","CLUTCH","TEAM PLAY","PROFILE","CALENDAR","CAREER","ROSTER","SCENE","TOURNAMENTS","AWARDS","INBOX","SOCIAL","NEWS","STATS","LADDER","MARKET","FACEIT","DARKNET","LIVE","TRAINING","OVERVIEW"]
func _initialize() -> void:
	var seen := {}
	for kind in KINDS:
		var image := Image.new()
		var svg := Art.svg(kind,"8cb3d7")
		assert(not svg.contains("currentColor"),kind)
		assert(image.load_svg_from_string(svg)==OK,kind)
		assert(image.get_size()==Vector2i(480,180),kind)
		var pixels := image.get_data()
		var fingerprint := hash(pixels)
		assert(not seen.has(fingerprint),"Duplicate artwork: %s / %s"%[kind,seen.get(fingerprint,"")])
		seen[fingerprint]=kind
		# Verify the foreground survived the SVG renderer, not just its base.
		var bright := 0
		for y in range(10,170):
			for x in range(245,435):
				if image.get_pixel(x,y).get_luminance()>0.28: bright+=1
		assert(bright>150,"Missing motif: "+kind)
		var compact := Image.new()
		assert(compact.load_svg_from_string(Art.compact_svg(kind,"8cb3d7"))==OK,kind)
		assert(compact.get_size()==Vector2i(240,180),kind)
		compact.resize(33,25,Image.INTERPOLATE_LANCZOS)
		var visible := 0
		for y in range(3,22):
			for x in range(3,30):
				if compact.get_pixel(x,y).get_luminance()>0.21: visible+=1
		assert(visible>12,"Unreadable compact artwork: "+kind)
	var fallback := Image.new()
	assert(fallback.load_svg_from_string(Art.svg("UNKNOWN","8cb3d7"))==OK)
	print("PASS: %d distinct 480x180 rendered header illustrations; 25px compact variants and fallback render"%seen.size())
	quit()
