extends SceneTree
const A = preload("res://scripts/player_attributes.gd")
const P = preload("res://scripts/match_performance.gd")
const Roles = preload("res://scripts/role_system.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const ROLE_ORDER := ["ENTRY","AWP","SUPPORT","RIFLER","IGL"]
func profile(id: String, ovr: float, role: String) -> Dictionary:
	var p := {"id":id,"name":id,"skill":ovr,"elo":1800,"preferred_role":role,"role":role}
	var d := A.ensure(p)
	for key in A.MECHANICS+A.MENTAL:
		d["attributes"][key]=ovr
	for key in A.MAPS:
		d["maps"][key]=ovr
	var caps := {}
	for key in A.MECHANICS+A.MENTAL:
		caps[key]=99.0
	d["talent_class"]="PLAYER"
	d["potential"]=99.0
	d["attribute_caps"]=caps
	d["talent_version"]=A.TALENT_VERSION
	d["consistency"]=75.0
	p["skill"]=ovr
	p["condition"]={"form":55.0,"fatigue":0.0,"confidence":50.0,"trend":0.0,"steps":0,"strain":0.0,"history":[]}
	var mastery := {}
	for r in Roles.ROLES:
		mastery[r]=ovr
	p["role_skills"]=mastery
	p["role_skill"]=ovr
	return p
func measure(star: float, enemy: float, role: String, signature: String, games: int) -> Dictionary:
	var ours: Array = []
	var theirs: Array = []
	for i in range(5):
		var player_role: String = ROLE_ORDER[i]
		if role=="AWP" and i<2:
			player_role = ROLE_ORDER[1-i]
		ours.append(profile("audit_a%d"%i,star if i==0 else enemy,player_role))
		theirs.append(profile("audit_b%d"%i,enemy,ROLE_ORDER[i]))
	if not signature.is_empty():
		ours[0]["development"]["playing_style"] = P.playing_style({"signature_style":signature},role)
	var jobs: Array = []
	for seed in range(games):
		jobs.append(Batch.job(ours,theirs,"MIRAGE",910000+seed))
	var results := Batch.new().run(jobs,true)
	assert(results.size()==games)
	var k:=0.0; var d:=0.0; var rounds:=0.0; var wins:=0; var low:=0; var high:=0; var top:=0; var rating:=0.0; var kpr_sum:=0.0; var kpr_sq:=0.0; var max_kills:=0
	var style := ""
	for r in results:
		var p: Dictionary=r["scoreboard"][0]
		assert(is_equal_approx(float(p["ovr"]),star),"Controlled OVR must survive snapshot")
		style = str(p.get("playing_style",""))
		var kills:=int(p["kills"])
		var n:=int(r["round_count"])
		k+=kills; d+=int(p["deaths"]); rounds+=n; wins+=int(r["won"]); low+=int(kills<=10); high+=int(kills>=40); rating+=float(p["rating"])
		max_kills=maxi(max_kills,kills)
		var rate:=float(kills)/n
		kpr_sum+=rate; kpr_sq+=rate*rate
		var best:=true
		for q in r["scoreboard"].slice(1):
			if float(q["rating"])>=float(p["rating"]): best=false
		top+=int(best)
	var row := {"style":style,"role":role,"ovr":star,"others":enemy,"games":games,"kills":k/games,"deaths":d/games,"kpr":k/rounds,"dpr":d/rounds,"kd":k/maxf(1,d),"rating":rating/games,"wins":wins,"top":top,"low10":low,"high40":high,"max_kills":max_kills,"kpr_sd":sqrt(maxf(0.0,kpr_sq/games-pow(kpr_sum/games,2)))}
	print("STYLE ",JSON.stringify(row))
	return row

func _initialize() -> void:
	assert(P.playing_style({"signature_style":"Fast AWP"},"ENTRY")=="PRECISION_AWP")
	assert(P.playing_style({"signature_style":"Entry prodigy"},"AWP")=="AGGRESSIVE")
	assert(P.playing_style({"signature_style":"Complete player"},"AWP")=="COMPLETE")
	assert(P.playing_style({"signature_style":"Rifle precision"},"ENTRY")=="RIFLE_PRECISION")
	assert(P.playing_style({"signature_style":"Positioning specialist"},"ENTRY")=="POSITIONAL")
	assert(P.style_contacts("AGGRESSIVE",0,"RIFLE")>P.style_contacts("PRECISION_AWP",0,"RIFLE"))
	assert(P.style_variation("PRECISION_AWP")<P.style_variation("AGGRESSIVE"))
	assert(P.duel_chance(50.0,50.0,0.0)==0.5 and P.duel_chance(150.0,50.0,0.0)>0.9)
	var equal := measure(65.0,65.0,"ENTRY","Entry prodigy",600)
	var entry := measure(97.0,65.0,"ENTRY","Entry prodigy",600)
	var awp := measure(97.0,65.0,"AWP","Fast AWP",600)
	var elite := measure(97.0,90.0,"ENTRY","Entry prodigy",200)
	assert(entry["style"]=="AGGRESSIVE" and awp["style"]=="PRECISION_AWP")
	assert(entry["kpr"]>equal["kpr"]*1.35 and entry["kd"]>equal["kd"]*1.6)
	assert(entry["kpr"]>awp["kpr"] and awp["dpr"]<entry["dpr"])
	assert(awp["kd"]>entry["kd"] and awp["kpr_sd"]<entry["kpr_sd"])
	assert(entry["kd"]>elite["kd"] and elite["kd"]<2.0)
	# Low-kill outliers belong in the evenly matched sample, not the 32-OVR mismatch.
	assert(equal["low10"]>0 and equal["high40"]>0)
	print("PASS: skill advantage, entry volume, AWP survival, elite competition and variance")
	quit()
