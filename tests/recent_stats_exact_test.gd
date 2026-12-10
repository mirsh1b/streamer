extends SceneTree
const Recent=preload("res://scripts/faceit_recent_stats.gd")
const RatingV2=preload("res://scripts/match_rating_v2.gd")

func _initialize() -> void:
	var profiles: Array=[]
	for i in range(1300):
		var history: Array=[]
		for j in range(i%37):
			var row: Dictionary={"kills":(i+j*7)%29,"deaths":(i+j*3)%25,"rounds":24,"headshots":(i+j)%19,"damage":float(i%90+j*76),"rating":0.55+float((i+j)%137)/100.0,"won":(i+j)%2==0,"day":j-4,"rating_model_version":1+j%3}
			if j%7==0: row.erase("deaths")
			if j%11==0: row["kills"]=-1
			if j%9==0: row["deaths"]=0
			if j%13==0: row["deaths"]=25
			if j%5==0: row["generated_history"]=true
			if j%6==0: row["prehistory_id"]="old"
			if j%8==0: row.erase("rating")
			if j%10==0: row.erase("rounds")
			if j%14==0: row["headshots"]=INF
			history.append(row if j%17!=0 else null)
		profiles.append({"history":history})
	profiles.append({"history":"invalid"})
	profiles.append({})
	for p in profiles:
		var old:=legacy_stats(p)
		var merged:=Recent.stats(p,"all",true)
		assert(Recent.stats(p)==old)
		for key in old: assert(merged[key]==old[key],str(key))
		for pair in [["live","live"],["prehistory","pre"]]:
			var expected:=legacy_stats(p,pair[0])
			assert(Recent.stats(p,pair[0])==expected)
			for key in ["count","kd","kd_available"]:
				assert(merged[pair[1]+"_"+key]==expected[key],str(pair)+str(key))
	# Recalculate from live dictionaries; no cross-call cache, even after mutation.
	var mutable: Dictionary={"history":[{"kills":20,"deaths":10,"day":1}]}
	assert(Recent.stats(mutable,"all",true)["live_kd"]==2.0)
	mutable["history"][0]["deaths"]=5
	assert(Recent.stats(mutable,"all",true)["live_kd"]==4.0)
	var old_times: Array[int]=[]
	var new_times: Array[int]=[]
	var checksum:=0
	for run in range(5):
		var a:=Time.get_ticks_usec()
		for p in profiles:
			checksum+=int(legacy_stats(p)["count"])+int(legacy_stats(p,"live")["count"])+int(legacy_stats(p,"prehistory")["count"])
		old_times.append(Time.get_ticks_usec()-a)
		a=Time.get_ticks_usec()
		for p in profiles:
			var r:=Recent.stats(p,"all",true)
			checksum-=int(r["count"])+int(r["live_count"])+int(r["pre_count"])
		new_times.append(Time.get_ticks_usec()-a)
	assert(checksum==0)
	old_times.sort()
	new_times.sort()
	print("BENCH: median of 5 passes, ",profiles.size()," accounts: old=",old_times[2]," us new=",new_times[2]," us")
	print("PASS: recent stats exactly match legacy outputs, missing records, period splits, mutation and checksum")
	quit()

static func _valid_counter(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=0.0 and floorf(float(value))==float(value)

static func legacy_stats(profile: Dictionary,period: String = "all") -> Dictionary:
	var history: Array = profile.get("history", []) if profile.get("history", []) is Array else []
	var sample_size := mini(20, history.size())
	var count := 0
	var wins := 0
	var kills := 0
	var deaths := 0
	var hs := 0
	var damage := 0.0
	var detailed_rounds := 0
	var kr_kills := 0
	var kr_rounds := 0
	var rating_sum := 0.0
	var rated := 0
	var version_sums: Array[float]=[0.0,0.0]
	var version_counts: Array[int]=[0,0]
	for i in range(history.size()-sample_size,history.size()):
		var raw: Variant=history[i]
		if not raw is Dictionary: continue
		var entry: Dictionary=raw
		if period!="all":
			var prehistory := bool(entry.get("generated_history",false)) or entry.has("prehistory_id") or (entry.has("day") and float(entry["day"])<=0.0)
			if period=="live" and prehistory: continue
			if period=="prehistory" and not prehistory: continue
		if not _valid_counter(entry.get("kills")) or not _valid_counter(entry.get("deaths")): continue
		var k := int(entry["kills"])
		var d := int(entry["deaths"])
		var rounds := int(entry["rounds"]) if _valid_counter(entry.get("rounds")) else 0
		if rounds>0 and (d>rounds or k>rounds*5): continue
		count+=1
		wins += int(bool(entry.get("won", false)))
		kills += k
		deaths += d
		if rounds>0:
			kr_kills+=k
			kr_rounds+=rounds
		if _valid_counter(entry.get("headshots")): hs+=mini(k,int(entry["headshots"]))
		var raw_damage: Variant=entry.get("damage")
		if rounds>0 and (raw_damage is int or raw_damage is float) and is_finite(float(raw_damage)) and float(raw_damage)>=0.0:
			damage += float(raw_damage)
			detailed_rounds += rounds
		var raw_rating: Variant=entry.get("rating")
		if (raw_rating is int or raw_rating is float) and is_finite(float(raw_rating)) and float(raw_rating)>=0.0:
			rating_sum += float(raw_rating)
			rated += 1
			var version:=RatingV2.recorded_version(entry)
			if version>0:
				version_sums[version-1]+=float(raw_rating)
				version_counts[version-1]+=1
	return {"count":count,"sample_size":sample_size,"kills":kills,"deaths":deaths,"kd_available":count>0 and deaths>0,"kr_available":kr_rounds>0,"kr":float(kr_kills)/maxf(1.0,kr_rounds),"winrate":100.0*wins/maxf(1.0,count),"avg_kills":float(kills)/maxf(1.0,count),"kd":float(kills)/maxf(1.0,deaths),"hs":100.0*hs/maxf(1.0,kills),"adr":damage/float(detailed_rounds) if detailed_rounds>0 else -1.0,"rating":rating_sum/float(rated) if rated>0 else -1.0,"rating_v1":version_sums[0]/float(version_counts[0]) if version_counts[0]>0 else -1.0,"rating_v2":version_sums[1]/float(version_counts[1]) if version_counts[1]>0 else -1.0,"rating_v1_count":version_counts[0],"rating_v2_count":version_counts[1]}
