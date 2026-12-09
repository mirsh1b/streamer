extends "res://tests/npc_performance_census.gd"
# Audit only. Same shipping match and career APIs as the population census.
# Freeze each rookie's results at an equal time since debut, not at a
# common calendar date. Retired players are retained in the denominator.
const TARGETS := [365,730,1095]
const CLASSES := ["ORDINARY","PROMISING","TALENT","PRODIGY"]
var tenure_samples: Dictionary={}
var emitted: Dictionary={}
var young_at_start: Dictionary={}
var signature_at_start: Dictionary={}
var report_file: FileAccess

func _capture(initial: bool=false) -> void:
	super._capture(initial)
	var day := int(c["day"])
	if initial:
		var args:=OS.get_cmdline_user_args()
		horizon=int(args[0]) if not args.is_empty() else 1190
		for id in people:
			var r: Dictionary=people[id]
			if int(r["initial_age"])<=22 and not Attributes.Nicknames.GENIUSES.has(id):
				young_at_start[id]=true
			if Attributes.Nicknames.GENIUSES.has(id): signature_at_start[id]=true
		report_file=FileAccess.open("res://test-output/equal-tenure.jsonl",FileAccess.WRITE)
		assert(report_file!=null)
		for years in TARGETS: tenure_samples[years]={}
	# Track whether each actual identity ever reached a club or a skill/Elo
	# milestone. Do not equate an initial pro's status with a rookie promotion.
	var clubs: Dictionary=c.get("living_world",{}).get("clubs",{})
	for id in people:
		var r: Dictionary=people[id]
		var tier := str(clubs.get(str(r["club"]),{}).get("tier",""))
		var rank := ["","T3","T2","T1"].find(tier)
		if rank<0: rank=0
		r["highest_tier"]=maxi(int(r.get("highest_tier",0)),rank)
		r["peak_elo"]=maxi(int(r.get("peak_elo",r["initial_elo"])),int(r["elo"]))
		if not bool(r["newcomer"]): continue
		for target in TARGETS:
			if day-int(r["debut"])>=target and not tenure_samples[target].has(id):
				tenure_samples[target][id]=_display(r)
	var elapsed := day-1
	if (elapsed in [0,180,365,730,1095,1190] or elapsed==horizon) and not emitted.has(elapsed):
		emitted[elapsed]=true
		_report(elapsed)

func _quantile(values: Array,q: float) -> float:
	if values.is_empty(): return 0.0
	values.sort()
	var position := q*float(values.size()-1)
	var lo := floori(position)
	var hi := ceili(position)
	return lerpf(float(values[lo]),float(values[hi]),position-float(lo))

func _measure(rows: Array) -> Dictionary:
	var ovr: Array=[]
	var elo: Array=[]
	var growth: Array=[]
	var kd: Array=[]
	var rating: Array=[]
	var official_kd: Array=[]
	var official_rating: Array=[]
	var total_ovr:=0.0
	var total_elo:=0.0
	var total_gain:=0.0
	var total_elo_gain:=0.0
	var total_training:=0
	var retired:=0
	var club:=0
	var t1:=0
	var t2:=0
	var above80:=0
	var above90:=0
	var peak3k:=0
	var peak4k:=0
	var stalled:=0
	for r in rows:
		ovr.append(float(r["ovr"]))
		elo.append(int(r["elo"]))
		growth.append(float(r["ovr_gain"]))
		total_ovr+=float(r["ovr"])
		total_elo+=int(r["elo"])
		total_gain+=float(r["ovr_gain"])
		total_elo_gain+=int(r["elo_gain"])
		total_training+=int(r["training"])
		retired+=int(int(r["retired"])>0)
		club+=int(int(r.get("highest_tier",0))>=1)
		t2+=int(int(r.get("highest_tier",0))>=2)
		t1+=int(int(r.get("highest_tier",0))>=3)
		above80+=int(float(r["peak_ovr"])>=80.0)
		above90+=int(float(r["peak_ovr"])>=90.0)
		peak3k+=int(int(r.get("peak_elo",0))>=3000)
		peak4k+=int(int(r.get("peak_elo",0))>=4000)
		stalled+=int(float(r["ovr_gain"])<3.0)
		if int(r["faceit"]["maps"])>=20:
			kd.append(float(r["faceit"]["kd"]))
			rating.append(float(r["faceit"]["rating"]))
		if int(r["official"]["maps"])>=20:
			official_kd.append(float(r["official"]["kd"]))
			official_rating.append(float(r["official"]["rating"]))
	var n:=rows.size()
	var summary:=_cohort(rows)
	summary.merge({"mean_ovr":total_ovr/maxf(1,n),"median_ovr":_quantile(ovr,0.5),"p10_ovr":_quantile(ovr,0.1),"p90_ovr":_quantile(ovr,0.9),"mean_elo":total_elo/maxf(1,n),"median_elo":_quantile(elo,0.5),"mean_gain":total_gain/maxf(1,n),"median_gain":_quantile(growth,0.5),"mean_elo_gain":total_elo_gain/maxf(1,n),"mean_training":float(total_training)/maxf(1,n),"retired":retired,"ever_pro_club":club,"ever_t2_or_t1":t2,"ever_t1":t1,"peak80":above80,"peak90":above90,"peak3000":peak3k,"peak4000":peak4k,"gain_lt3":stalled,"faceit_20map_players":kd.size(),"median_individual_kd":_quantile(kd,0.5),"median_individual_rating":_quantile(rating,0.5),"official_20map_players":official_kd.size(),"median_official_kd":_quantile(official_kd,0.5),"median_official_rating":_quantile(official_rating,0.5)},true)
	return summary

func _group(rows: Array) -> Dictionary:
	var result: Dictionary={}
	for kind in CLASSES:
		result[kind]=_measure(rows.filter(func(r: Dictionary)->bool: return r["class"]==kind))
	return result

func _report(elapsed: int) -> void:
	var initial: Array=[]
	var young: Array=[]
	var stars: Array=[]
	var newcomers: Array=[]
	for id in people:
		var r:=_display(people[id])
		if bool(r["newcomer"]):
			newcomers.append(r)
		else:
			initial.append(r)
			if young_at_start.has(id): young.append(r)
			if signature_at_start.has(id): stars.append(r)
	var equal: Dictionary={}
	for target in TARGETS:
		var qualified: Array=tenure_samples[target].values()
		equal[str(target)]=_group(qualified)
		var filename := "res://test-output/rookies-%d-at-%d.json"%[target,elapsed]
		var f:=FileAccess.open(filename,FileAccess.WRITE)
		f.store_string(JSON.stringify(qualified))
		f.close()
	var result: Dictionary={"days":elapsed,"identities":people.size(),"missing_rows":missing_rows,"initial_all":_group(initial),"initial_young_excluding_signature_stars":_group(young),"signature_stars":_measure(stars),"newcomers_mixed_tenure":_group(newcomers),"rookies_equal_tenure":equal}
	var line:=JSON.stringify(result)
	print("TENURE SUMMARY ",line)
	report_file.store_line(line)
	report_file.flush()
	print("PASS: cohort checkpoint ",elapsed)
	if elapsed==horizon:
		assert(missing_rows==0)
