extends "res://tests/active_career_audit.gd"
# Audit-only collector: cumulative actual match rows, no production changes.
# Primary FACEIT accounts and official maps are kept separate. The baseline
# excludes prehistory. Every counter delta is checked against the rolling log.
const Stats = preload("res://scripts/pro_stats.gd")
var people: Dictionary={}
var seen_maps := 0
var last_capture := -1
var missing_rows := 0
var out: FileAccess
var horizon := 30

func _empty_stats() -> Dictionary:
	return {"maps":0,"kills":0,"deaths":0,"rating_sum":0.0,"30k":0,"40k":0,"best_kills":0,"best_rating":0.0}

func _row(p: Dictionary, initial: bool) -> Dictionary:
	var id := str(p["id"])
	if not people.has(id):
		var d: Dictionary=p["development"]
		var start_elo := int(p["elo"])
		var start_ovr := float(p["skill"])
		var birth := int(p.get("debut_day",1))
		# A newcomer can play on its debut day before the first capture.
		var samples = p.get("career_chronicle",{}).get("samples",[])
		if not initial and samples.size()>=3 and (samples[0] is int or samples[0] is float):
			start_elo=int(samples[1])
			start_ovr=float(samples[2])/10.0
		people[id]={"id":id,"name":str(p["name"]),"class":str(d["talent_class"]),"badge":Attributes.prospect_kind(p),"debut":birth,"newcomer":not initial and p.has("debut_day"),"initial_age":int(d["age"]),"age":int(d["age"]),"initial_elo":start_elo,"initial_ovr":start_ovr,"elo":start_elo,"ovr":start_ovr,"peak_ovr":start_ovr,"potential":float(d["potential"]),"training":0,"training_start":int(d.get("training_sessions",0)) if initial else 0,"club":"","retired":0,"seen":int(p["matches"]) if initial else 0,"faceit":_empty_stats(),"official":_empty_stats()}
	return people[id]

func _add(s: Dictionary,k: int,d: int,rating: float) -> void:
	s["maps"]+=1
	s["kills"]+=k
	s["deaths"]+=d
	s["rating_sum"]+=rating
	s["30k"]+=int(k>=30)
	s["40k"]+=int(k>=40)
	s["best_kills"]=maxi(int(s["best_kills"]),k)
	s["best_rating"]=maxf(float(s["best_rating"]),rating)

func _capture_person(p: Dictionary,initial: bool) -> void:
	var r := _row(p,initial)
	var count := int(p["matches"])
	var diff := count-int(r["seen"])
	var history: Array=p.get("history",[])
	if diff<0 or diff>history.size():
		missing_rows+=maxi(1,diff-history.size())
	if diff>0:
		for i in range(maxi(0,history.size()-diff),history.size()):
			var h: Dictionary=history[i]
			if h.has("prehistory_id") or int(h.get("day",0))<1:
				continue
			if not h.has("kills") or not h.has("deaths") or not h.has("rating"):
				missing_rows+=1
				continue
			_add(r["faceit"],int(h["kills"]),int(h["deaths"]),float(h["rating"]))
	r["seen"]=count
	var dev: Dictionary=p["development"]
	r["age"]=int(dev["age"])
	r["ovr"]=float(p["skill"])
	r["elo"]=int(p["elo"])
	r["peak_ovr"]=maxf(float(r["peak_ovr"]),float(p["skill"]))
	r["training"]=maxi(0,int(dev.get("training_sessions",0))-int(r["training_start"]))
	r["club"]=str(p.get("career_life",{}).get("club",""))
	r["retired"]=int(p.get("retired_day",0))

func _capture(initial: bool=false) -> void:
	for p in c["faceit_players"]: _capture_person(p,initial)
	var retired: Dictionary=Generations.state(c)["retired"]
	for p in retired.values():
		if not people.has(str(p["id"])) or int(people[str(p["id"])]["retired"])==0:
			_capture_person(p,false)
	var s := Stats.state(c)
	if initial:
		seen_maps=int(s["serial"])
	else:
		var old := seen_maps
		for m in s["maps"]:
			if int(m["id"])<=old: continue
			if int(m["id"])!=seen_maps+1: missing_rows+=10*maxi(1,int(m["id"])-seen_maps-1)
			seen_maps=int(m["id"])
			for h in m["rows"]:
				var id := str(h[Stats.ID])
				if people.has(id):
					_add(people[id]["official"],int(h[Stats.K]),int(h[Stats.D]),float(h[Stats.RATING]))
	last_capture=int(c["day"])

func advance(minutes: int, occupied: bool, excluded: Array) -> void:
	super.advance(minutes,occupied,excluded)
	if int(c["day"])!=last_capture: _capture()

func _metrics(s: Dictionary) -> Dictionary:
	var result := s.duplicate()
	result.erase("rating_sum")
	result["kd"]=float(s["kills"])/maxf(1.0,float(s["deaths"])) if int(s["maps"])>0 else 0.0
	result["rating"]=float(s["rating_sum"])/maxf(1.0,float(s["maps"]))
	return result

func _display(r: Dictionary) -> Dictionary:
	var d := r.duplicate()
	d.erase("seen")
	d.erase("training_start")
	d["ovr_gain"]=float(d["ovr"])-float(d["initial_ovr"])
	d["elo_gain"]=int(d["elo"])-int(d["initial_elo"])
	for key in ["faceit","official"]: d[key]=_metrics(d[key])
	return d

func _top(rows: Array,key: String,source: String="",minimum: int=0,limit: int=8) -> Array:
	var pool: Array=[]
	for r in rows:
		if source.is_empty() or int(r[source]["maps"])>=minimum: pool.append(r)
	pool.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var av := float(a[key]) if source.is_empty() else float(a[source][key])
		var bv := float(b[key]) if source.is_empty() else float(b[source][key])
		return av>bv if av!=bv else str(a["id"])<str(b["id"]))
	return pool.slice(0,limit)

func _cohort(rows: Array) -> Dictionary:
	var n:=rows.size()
	var gain:=0.0
	var elo_gain:=0
	var high:=0
	var over80:=0
	var over85:=0
	var positive:=0
	var stars:=0
	var faceit:=_empty_stats()
	var pro:=_empty_stats()
	for r in rows:
		gain+=float(r["ovr_gain"])
		elo_gain+=int(r["elo_gain"])
		high+=int(float(r["ovr"])>=90)
		over80+=int(float(r["ovr"])>=80)
		over85+=int(float(r["ovr"])>=85)
		positive+=int(float(r["ovr_gain"])>=5)
		stars+=int(int(r["faceit"]["maps"])>=20 and float(r["faceit"]["kd"])>=1.30 and float(r["faceit"]["rating"])>=1.20)
		for pair in [[faceit,r["faceit"]],[pro,r["official"]]]:
			var acc: Dictionary=pair[0]
			var sample: Dictionary=pair[1]
			for key in ["maps","kills","deaths","30k","40k"]: acc[key]+=int(sample[key])
			acc["rating_sum"]+=float(sample["rating"])*int(sample["maps"])
			acc["best_rating"]=maxf(float(acc["best_rating"]),float(sample["best_rating"]))
			acc["best_kills"]=maxi(int(acc["best_kills"]),int(sample["best_kills"]))
	return {"count":n,"mean_ovr_gain":gain/maxf(1,n),"mean_elo_gain":float(elo_gain)/maxf(1,n),"80plus":over80,"85plus":over85,"90plus":high,"gain5":positive,"breakout":stars,"faceit":_metrics(faceit),"official":_metrics(pro)}

func checkpoint(elapsed: int) -> void:
	super.checkpoint(elapsed)
	_capture(elapsed==0)
	if elapsed==0:
		var args:=OS.get_cmdline_user_args()
		horizon=int(args[0]) if not args.is_empty() else 730
		out=FileAccess.open("res://test-output/npc-checkpoints-%d.jsonl"%horizon,FileAccess.WRITE)
	if elapsed!=0 and elapsed!=horizon and elapsed not in [28,56,84,175,357,497,728]: return
	var rows: Array=[]
	var newcomers: Array=[]
	var cohorts: Dictionary={}
	for r in people.values():
		var d:=_display(r)
		rows.append(d)
		if int(d["retired"])>0: continue
		var key := str(d["class"])
		if not cohorts.has(key): cohorts[key]=[]
		cohorts[key].append(d)
		if bool(d["newcomer"]): newcomers.append(d)
	var grouped: Dictionary={}
	for key in cohorts: grouped[key]=_cohort(cohorts[key])
	var new_groups: Dictionary={}
	for kind in ["ORDINARY","PROMISING","TALENT","PRODIGY"]:
		new_groups[kind]=_cohort(newcomers.filter(func(r: Dictionary)->bool: return r["class"]==kind))
	var talent_rows:=rows.filter(func(r: Dictionary)->bool: return r["class"] in ["PRODIGY","TALENT"] and int(r["retired"])==0)
	var report: Dictionary={"days":elapsed,"identities":rows.size(),"active":c["faceit_players"].size(),"missing_rows":missing_rows,"cohorts":grouped,"newcomers":new_groups,"top_growth":_top(rows,"ovr_gain"),"new_growth":_top(newcomers,"ovr_gain"),"new_elo":_top(newcomers,"elo_gain"),"talent_kd":_top(talent_rows,"kd","faceit",20),"new_kd":_top(newcomers,"kd","faceit",20),"all_kd":_top(rows,"kd","faceit",20),"official_rating":_top(rows,"rating","official",10),"early_kd":_top(rows,"kd","faceit",5),"most_kills":_top(rows,"best_kills","faceit",1)}
	print("NPC SUMMARY ",JSON.stringify(report))
	out.store_line(JSON.stringify(report))
	out.flush()
	var f:=FileAccess.open("res://test-output/npc-all-%d-%d.json"%[horizon,elapsed],FileAccess.WRITE)
	f.store_string(JSON.stringify(rows))
	f.close()
	if elapsed==horizon:
		assert(missing_rows==0,"Audit lost match rows")
		out.close()
		print("PASS: NPC match census ",people.size()," identities; no lost match rows")
