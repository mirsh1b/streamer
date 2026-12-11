extends RefCounted
const Event = preload("res://scripts/news_event_snapshot.gd")
const CSMeta = preload("res://scripts/cs_meta.gd")
const Special = preload("res://scripts/special_npc.gd")
const StreamJournal = preload("res://scripts/stream_news_journal.gd")
const LIMIT := 60
const ARCHIVE_LIMIT := 180
const SAVED_LIMIT := 50
const READ_LIMIT := 400
const RECORD_LIMIT := 90
const RECORD_TOPICS := ["FACEIT_RECORDS","PRO_RECORDS","DM_RECORDS","AIM_NEWS"]
const SOURCE_FIELDS := {"MATCH":["number","kills","elo","delta"],"MAIL":["id","subject"],"NPC_MATCH":["kills"],"NPC_POST":["serial","text","text_en","kind"],"STREAM_POST":["text","text_en","kind"],"PRO_RECORD":["kills","rating","map"],"DM_RECORD":["kills","deaths","minutes"],"AIM_RECORD":["score","against","mode","opponent"],"AIM_MONTH":["elo","played","wins","losses","start"],"DM":["wins","losses"],"TRANSFER":["kind"],"WORLD":["text"],"MUSEUM":["kind"],"RIVAL":["remark"],"CUP":["name","champion"],"YEAR":["year","rank","name"],"CS_UPDATE":["serial","kind","changes_count"]}

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _array(value: Variant) -> Array:
	return value if value is Array else []

# Read the primary account, never the active smurf's match or relationship data.
# No writes, RNG, clock advancement or simulated opportunities occur here.
static func primary(c: Dictionary) -> Dictionary:
	var accounts := _dict(c.get("faceit_accounts"))
	if str(accounts.get("active", "main")) == "main":
		return c
	return _dict(_dict(_dict(accounts.get("own")).get("main")).get("data"))

static func _known(social: Dictionary, id: String) -> bool:
	return not id.is_empty() and (id in _array(social.get("friends")) or int(_dict(_dict(social.get("shared_matches")).get(id)).get("played", 0)) > 0 or int(_dict(_dict(social.get("rivals")).get(id)).get("played", 0)) > 0 or int(_dict(_dict(social.get("dm_encounters")).get(id)).get("days", 0)) >= 2)

# An event snapshot preserves the result, not a permanent relationship label.
# Match the social system's two-day DM familiarity threshold. A single DM
# session is a personal encounter, but does not make the other player a contact.
static func _current_category(row: Dictionary, social: Dictionary) -> String:
	var source := str(row.get("source",""))
	var category := str(row.get("category","SCENE"))
	var id := str(row.get("id",""))
	if source=="DM": return "CONTACTS" if _known(social,id) else "PERSONAL"
	if source in ["PRO_RECORD","DM_RECORD","AIM_RECORD","AIM_MONTH"] and category=="PERSONAL": return category
	if source in ["NPC_MATCH","NPC_POST","STREAM_POST","PRO_RECORD","DM_RECORD","AIM_RECORD","AIM_MONTH"] or (category!="PERSONAL" and source in ["TRANSFER","WORLD","CUP","YEAR"]):
		return "CONTACTS" if _known(social,id) else "SCENE"
	return category

static func _add(rows: Array, seen: Dictionary, entry: Dictionary) -> void:
	var key := str(entry["key"])
	if not seen.has(key):
		seen[key] = true
		rows.append(entry)

# Editorial topics are independent of relationship categories and old saves.
const TOPICS := ["FRONT","STREAMERS","FACEIT_RECORDS","PRO_RECORDS","DM_RECORDS","AIM_NEWS","TRANSFERS"]

static func topic(row: Dictionary) -> String:
	match str(row.get("source","")):
		"NPC_POST","STREAM_POST": return "STREAMERS"
		"NPC_MATCH","MATCH": return "FACEIT_RECORDS"
		"PRO_RECORD","CUP","YEAR": return "PRO_RECORDS"
		"DM","DM_RECORD": return "DM_RECORDS"
		"AIM_RECORD","AIM_MONTH": return "AIM_NEWS"
		"TRANSFER": return "TRANSFERS"
		"CS_UPDATE": return "UPDATES"
	return str(row.get("category","SCENE"))

static func _front(row: Dictionary) -> bool:
	match str(row.get("source","")):
		"NPC_MATCH": return int(row.get("data",{}).get("kills",0))>=45
		"PRO_RECORD": return float(row.get("data",{}).get("rating",0))>=2.0
		"DM_RECORD": return row.get("data",{}).get("kind","")=="SEASON"
		"AIM_RECORD","STREAM_POST","WORLD","DM": return false
		"MATCH": return int(row.get("priority",0))>=3
		"TRANSFER":
			# Routine renewals remain in Transfers, All and the archive, but
			# should not displace major stories unless they concern the player.
			if str(row.get("data",{}).get("kind",""))=="RENEW":
				return str(row.get("category","")) in ["PERSONAL","CONTACTS"]
			return int(row.get("priority",0))>=2
		_: return int(row.get("priority",0))>=2

static func live_rows(c: Dictionary,include_updates: bool = true,edition: String = "") -> Array:
	var rows: Array = []
	var seen := {}
	var account := primary(c)
	var social := _dict(account.get("faceit_social"))
	var people := {}
	for raw in _array(c.get("faceit_players")):
		if raw is Dictionary and raw.has("id"):
			people[str(raw["id"])] = str(raw.get("name", raw["id"]))
	people["you"] = str(c.get("player_name","ROOKIE"))
	var archive := _array(account.get("match_archive"))
	var ordinary := 0
	var first_crossings := _dict(_state(c).get("elo_crossings")).duplicate()
	for value in _dict(_state(c).get("archive")).values():
		var previous := _dict(value)
		if previous.get("source","")=="MATCH" and int(previous.get("milestone",0))>0:
			var mark := str(int(previous["milestone"]))
			if not first_crossings.has(mark): first_crossings[mark] = int(previous.get("order",0))
	for raw in archive:
		var match_row := _dict(raw)
		if not match_row.has("number") or not match_row.has("elo") or not match_row.has("delta"): continue
		for mark in [1000, 1500, 2000, 2500, 3000, 4000]:
			if not first_crossings.has(str(mark)) and int(match_row["elo"])-int(match_row["delta"]) < mark and int(match_row["elo"]) >= mark: first_crossings[str(mark)] = int(match_row["number"])
	for i in range(archive.size()-1, -1, -1):
		var m := _dict(archive[i])
		if not m.has("number") or not m.has("kills") or not m.has("elo") or not m.has("delta"):
			continue
		var elo := int(m["elo"])
		var old := elo - int(m["delta"])
		var milestone := 0
		for mark in [1000, 1500, 2000, 2500, 3000, 4000]:
			if old < mark and elo >= mark and int(first_crossings.get(str(mark),-1)) == int(m["number"]):
				milestone = mark
		var notable := int(m["kills"]) >= 30 or milestone > 0 or int(m["number"]) == 1
		if not notable and ordinary >= 2:
			continue
		ordinary += int(not notable)
		_add(rows,seen,{"key":"match:%d"%int(m["number"]),"source":"MATCH","category":"PERSONAL","day":int(m.get("day",0)),"order":int(m["number"]),"priority":3 if notable else 1,"data":m,"milestone":milestone})
	for raw in _array(_dict(c.get("player_mail")).get("messages")):
		var m := _dict(raw)
		if not m.has("id") or bool(m.get("archived",false)) or str(m.get("subject","")) in ["WELCOME_MAIL","DM_PRO_ONLINE","EXPIRY_REMINDER"]:
			continue
		var pending := str(m.get("kind","")) in ["TRIAL","OFFER","INTRO","MIX"] and str(m.get("status","")) == "" and int(m.get("expires",0)) > int(c.get("day",1))
		_add(rows,seen,{"key":"mail:%d"%int(m["id"]),"source":"MAIL","category":"PERSONAL","day":int(m.get("day",0)),"order":int(m["id"]),"priority":4 if pending else 2,"data":m})
	var current_day := int(c.get("day",1))
	# Authored posts are persisted on the NPC, not regenerated by rendering.
	var retired := _dict(_dict(c.get("npc_generations")).get("retired"))
	var special: Dictionary = _dict(retired.get(Special.ID))
	for raw in _array(c.get("faceit_players")):
		if raw is Dictionary and str(raw.get("id",""))==Special.ID:
			special=raw
			break
	for raw in _array(_dict(special.get("arthas_feed")).get("posts")):
		var m:=_dict(raw)
		var post_day:=int(m.get("day",0))
		if post_day<1 or post_day>current_day or not m.has("serial"): continue
		_add(rows,seen,{"key":"npc-post:%s:%d"%[Special.ID,int(m["serial"])],"source":"NPC_POST","category":"CONTACTS" if _known(social,Special.ID) else "SCENE","day":post_day,"order":int(m["serial"]),"priority":4 if m.get("kind")!="MATCH_REACTION" else 2,"id":Special.ID,"person":Special.NAME,"profile":true,"data":m})
	# Only recent, actually simulated standout performances. Prehistory is excluded.
	for raw in _array(c.get("faceit_players")):
		var p := _dict(raw)
		var id := str(p.get("id",""))
		if id.is_empty() or not people.has(id): continue
		var history := _array(p.get("history"))
		for i in range(history.size()-1,maxi(-1,history.size()-7),-1):
			var m := _dict(history[i])
			var day := int(m.get("day",0))
			if day<1 or day>current_day or day<current_day-3 or int(m.get("kills",0))<35: continue
			var group := "CONTACTS" if _known(social,id) else "SCENE"
			var serial := maxi(history.size(),int(p.get("matches",0)))-history.size()+i+1
			_add(rows,seen,{"key":"npc-match:%s:%d:%d"%[id,day,serial],"source":"NPC_MATCH","category":group,"day":day,"order":0,"priority":3 if int(m["kills"])>=40 else 2,"id":id,"person":people[id],"profile":true,"data":m})
	var encounters := _dict(social.get("dm_encounters"))
	for id in encounters:
		var m := _dict(encounters[id])
		var day := int(m.get("last_day",0))
		if not people.has(id) or day<1 or day>current_day or day<current_day-7 or int(m.get("wins",0))+int(m.get("losses",0))<8: continue
		_add(rows,seen,{"key":"dm:%s:%d"%[id,day],"source":"DM","category":"CONTACTS" if _known(social,id) else "PERSONAL","day":day,"order":0,"priority":1,"id":id,"person":people[id],"profile":true,"data":m})
	var transfers := {}
	for raw in _array(_dict(c.get("club_market")).get("news")):
		var m := _dict(raw)
		var id := str(m.get("id",""))
		var kind := str(m.get("kind",""))
		if id.is_empty() or not kind in ["SIGN","TRANSFER","RELEASE","RENEW","RETIREMENT"]:
			continue
		var day := int(m.get("day",0))
		transfers["%d:%s"%[day,id]] = true
		var group := "PERSONAL" if id == "you" else ("CONTACTS" if _known(social,id) else "SCENE")
		_add(rows,seen,{"key":"transfer:%d:%s:%s:%s:%s"%[day,id,kind,m.get("from",""),m.get("to","")],"source":"TRANSFER","category":group,"day":day,"order":0,"priority":3,"id":id,"person":people.get(id,id),"profile":people.has(id) and id!="you","data":m})
	for raw in _array(_dict(c.get("living_world")).get("events")):
		var m := _dict(raw)
		var id := str(m.get("id",""))
		var line := str(m.get("text",""))
		var day := int(m.get("day",0))
		if line.is_empty():
			continue
		# Structured transfers already cover the mirrored world notification.
		if transfers.has("%d:%s"%[day,id]) and line.contains(" → "):
			continue
		var group := "PERSONAL" if id == "you" else ("CONTACTS" if _known(social,id) else "SCENE")
		_add(rows,seen,{"key":"world:%d:%s:%s"%[day,id,line],"source":"WORLD","category":group,"day":day,"order":0,"priority":1,"id":id,"person":people.get(id,id),"profile":people.has(id) and id!="you","data":m})
	_extra(c,social,people,rows,seen,current_day)
	if edition in ["FRONT","STREAMERS","PRO_RECORDS","DM_RECORDS","AIM_NEWS","UNREAD"]:
		_topic_rows(c,people,rows,seen,current_day,edition)
	# Releases are derived from the exact game-meta timeline, not news RNG.
	if include_updates:
		for release in CSMeta.timeline(current_day):
			var serial := int(release["serial"])
			var data: Dictionary = release.duplicate(true)
			data["changes_count"] = release["changes"].size()
			_add(rows,seen,{"key":"cs-update:%d"%serial,"source":"CS_UPDATE","category":"UPDATES","day":int(release["day"]),"order":serial,"priority":4 if release["kind"]=="MAJOR" else 2,"data":data})
	return rows

# Read existing settled records only. No RNG, ledger writes or simulated matches.
# Official map rows use the ProStats compact ledger layout. Do not mix in
# FACEIT Elo or invent missing stats, and retain only ten actual participants.
static func _pro_board(raw: Array) -> Array:
	if raw.size()!=10: return []
	var out: Array = []
	var ids := {}
	var sides := [0,0]
	for p in raw:
		if not p is Array or p.size()<11: return []
		var id := str(p[0])
		var side := int(p[2])
		if id.is_empty() or ids.has(id) or side not in [0,1] or not is_finite(float(p[9])): return []
		ids[id]=true
		sides[side]+=1
		out.append([id.left(128),str(p[1]).left(100),side,int(p[3]),int(p[4]),int(p[5]),int(p[6]),int(p[7]),int(p[8]),float(p[9]),str(p[10]).left(40)])
	return out if sides==[5,5] else []

# A reaction must resolve the exact official map and player, never a similar
# nickname or a random map. Old posts without a stable ID stay text-only.
static func reaction_match(c: Dictionary,row: Dictionary) -> Dictionary:
	if row.get("source","")!="STREAM_POST": return {}
	var data := _dict(row.get("data"))
	if data.get("kind","")!="PRO_REACTION": return {}
	var serial := int(data.get("pro_map_id",-1))
	var id := str(data.get("pro_player_id",""))
	var day := int(data.get("pro_day",0))
	if serial<0 or id.is_empty() or day<1 or day>=int(row.get("day",0)): return {}
	var key := "pro-record:%d"%serial
	var s := _state(c)
	for bucket in ["record_archive","saved"]:
		var stored := _dict(_dict(s.get(bucket)).get(key))
		if stored.get("source","")=="PRO_RECORD" and int(stored.get("day",0))==day and str(stored.get("id",""))==id and not _pro_board(_array(_dict(stored.get("data")).get("pro_board"))).is_empty():
			return stored.duplicate(true)
	var evidence := StreamJournal.pro_evidence(_dict(data.get("pro_evidence")))
	var candidates: Array=[]
	if not evidence.is_empty(): candidates.append(evidence)
	candidates.append_array(_array(_dict(c.get("pro_stats")).get("maps")))
	for raw in candidates:
		var m := _dict(raw)
		if int(m.get("id",-1))!=serial or int(m.get("day",0))!=day: continue
		var board := _pro_board(_array(m.get("rows")))
		if board.is_empty(): return {}
		for p in board:
			if str(p[0])!=id: continue
			return {"key":key,"source":"PRO_RECORD","category":"PERSONAL" if id=="you" else "SCENE","day":day,"order":serial,"priority":3,"id":id,"person":str(p[1]),"profile":id!="you","data":{"kills":int(p[3]),"deaths":int(p[4]),"assists":int(p[5]),"rating":float(p[9]),"map":str(m.get("map","")),"score":"%d:%d"%[int(m.get("score_a",0)),int(m.get("score_b",0))],"name":str(m.get("event","")),"team_a":str(m.get("a","")),"team_b":str(m.get("b","")),"score_a":int(m.get("score_a",0)),"score_b":int(m.get("score_b",0)),"pro_board":board}}
		return {}
	return {}

static func _topic_rows(c: Dictionary,people: Dictionary,rows: Array,seen: Dictionary,today: int,edition: String) -> void:
	var all_topics := edition in ["UNREAD","RECORD_ARCHIVE"]
	if edition=="PRO_RECORDS" or all_topics:
		var maps := _array(_dict(c.get("pro_stats")).get("maps"))
		for i in range(maps.size()-1,-1,-1):
			var m := _dict(maps[i])
			var day := int(m.get("day",0))
			if day<maxi(1,today-14) or day>today or not m.has("id"): continue
			var best: Array = []
			for p in _array(m.get("rows")):
				if not p is Array or p.size()<11: continue
				if best.is_empty() or float(p[9])>float(best[9]): best=p
			if best.is_empty() or (int(best[3])<30 and float(best[9])<1.6): continue
			var id := str(best[0])
			_add(rows,seen,{"key":"pro-record:%d"%int(m["id"]),"source":"PRO_RECORD","category":"PERSONAL" if id=="you" else "SCENE","day":day,"order":int(m["id"]),"priority":3,"id":id,"person":str(best[1]),"profile":id!="you" and people.has(id),"data":{"kills":int(best[3]),"deaths":int(best[4]),"assists":int(best[5]),"rating":float(best[9]),"map":str(m.get("map","")),"score":"%d:%d"%[int(m.get("score_a",0)),int(m.get("score_b",0))],"name":str(m.get("event","")),"team":str(m.get("a","") if int(best[2])==0 else m.get("b","")),"team_a":str(m.get("a","")),"team_b":str(m.get("b","")),"score_a":int(m.get("score_a",0)),"score_b":int(m.get("score_b",0)),"pro_board":_pro_board(_array(m.get("rows")))}})
	if edition=="DM_RECORDS" or all_topics:
		var dm := _dict(c.get("cybershoke"))
		var seasons := _dict(_dict(dm.get("season_awards")).get("archive"))
		for month in seasons:
			var season := _dict(seasons[month])
			var leaders := _array(season.get("rows"))
			if leaders.is_empty(): continue
			var p := _dict(leaders[0])
			var totals := _array(p.get("total"))
			var day := int(season.get("closed_day",0))
			var id := str(p.get("id",""))
			if totals.size()<4 or id.is_empty() or day<1 or day>today: continue
			_add(rows,seen,{"key":"dm-season:%s"%str(month),"source":"DM_RECORD","category":"PERSONAL" if id=="you" else "SCENE","day":day,"order":int(month),"priority":4,"id":id,"person":str(p.get("name",id)),"profile":id!="you" and people.has(id),"data":{"kind":"SEASON","kills":int(totals[1]),"deaths":int(totals[2]),"minutes":int(totals[0]),"points":int(p.get("points",0))}})
		# Cumulative leaders are live standings, not historical news articles.
		var profiles := {} if edition=="RECORD_ARCHIVE" else _dict(dm.get("career_profiles"))
		var leaders: Array = []
		for id in profiles:
			var p := _dict(profiles[id])
			var totals := _array(p.get("total"))
			var day := int(p.get("last_day",0))
			if totals.size()<4 or int(totals[0])<60 or int(totals[1])<100 or day<1 or day>today: continue
			leaders.append({"id":str(id),"person":str(p.get("name",id)),"day":day,"kills":int(totals[1]),"deaths":int(totals[2]),"minutes":int(totals[0])})
		leaders.sort_custom(func(a,b): return int(a["kills"])>int(b["kills"]) if int(a["kills"])!=int(b["kills"]) else str(a["id"])<str(b["id"]))
		for p in leaders.slice(0,5):
			var id := str(p["id"])
			_add(rows,seen,{"key":"dm-total:%s:%d"%[id,int(p["day"])],"source":"DM_RECORD","category":"PERSONAL" if id=="you" else "SCENE","day":int(p["day"]),"order":0,"priority":2,"id":id,"person":p["person"],"profile":id!="you" and people.has(id),"data":{"kind":"CAREER","kills":p["kills"],"deaths":p["deaths"],"minutes":p["minutes"]}})
	if edition=="AIM_NEWS" or edition=="FRONT" or all_topics:
		for raw in _array(_dict(c.get("aim_monthly")).get("archives")):
			var month := _dict(raw)
			var standings := _array(month.get("rows"))
			var closed := int(month.get("closed_day",0))
			var start := int(month.get("start",0))
			if standings.is_empty() or start<1 or closed<start or closed>today: continue
			var winner := _dict(standings[0])
			var id := str(winner.get("id",""))
			if id.is_empty() or int(winner.get("played",0))<1: continue
			var podium: Array = []
			for i in range(mini(5,standings.size())):
				var p := _dict(standings[i])
				podium.append({"name":str(p.get("name",p.get("id",""))),"elo":int(p.get("elo",0)),"played":int(p.get("played",0)),"wins":int(p.get("wins",0)),"prize":int(_dict(month.get("awards")).get(str(p.get("id","")),0))})
			_add(rows,seen,{"key":"aim-month-news:%d"%start,"source":"AIM_MONTH","category":"PERSONAL" if id=="you" else "SCENE","day":closed,"order":start,"priority":4,"id":id,"person":str(winner.get("name",id)),"profile":id!="you" and people.has(id),"data":{"elo":int(winner.get("elo",0)),"played":int(winner.get("played",0)),"wins":int(winner.get("wins",0)),"losses":int(winner.get("losses",0)),"start":start,"podium":podium}})
	if edition=="AIM_NEWS" or all_topics:
		var aim := _dict(c.get("aim_hub"))
		for raw in _array(aim.get("npc_history"))+_array(aim.get("history")).slice(0,60):
			var m := _dict(raw)
			var day := int(m.get("day",0))
			var a := str(m.get("a",""))
			var b := str(m.get("b",""))
			var sa := int(m.get("our_score",-1))
			var sb := int(m.get("enemy_score",-1))
			if day<maxi(1,today-7) or day>today or a.is_empty() or b.is_empty() or maxi(sa,sb)!=13 or mini(sa,sb)<0 or mini(sa,sb)>4: continue
			var id := a if sa>sb else b
			var opponent := b if sa>sb else a
			var mode := str(m.get("mode",""))
			var key := "aim-record:%d:%s:%s:%s:%d:%d:%d"%[day,a,b,mode,sa,sb,int(m.get("minute",-1))]
			_add(rows,seen,{"key":key,"source":"AIM_RECORD","category":"PERSONAL" if "you" in [a,b] else "SCENE","day":day,"order":int(m.get("minute",0)),"priority":3,"id":id,"person":people.get(id,str(m.get("a_name",id)) if sa>sb else str(m.get("name",id))),"profile":id!="you" and people.has(id),"data":{"score":maxi(sa,sb),"against":mini(sa,sb),"mode":mode,"opponent":people.get(opponent,str(m.get("name",opponent)) if sa>sb else str(m.get("a_name",opponent))),"map":str(m.get("map","")),"kind":"CASH" if int(m.get("money_stake",0))>0 else ("RANKED" if bool(m.get("ranked",false)) else "FRIENDLY")}})

static func _extra(c: Dictionary,social: Dictionary,people: Dictionary,rows: Array,seen: Dictionary,today: int) -> void:
	# Museum milestones are immutable, including explicitly undated legacy awards.
	var milestones := _dict(_dict(c.get("career_museum")).get("unlocked"))
	for key in ["FIRST_CONTRACT","FIRST_TROPHY","FIRST_PRO_WIN","WORLD_TOP20","MILLION","MAJOR"]:
		var item := _dict(milestones.get(key))
		if item.is_empty(): continue
		_add(rows,seen,{"key":"museum:"+key,"source":"MUSEUM","category":"PERSONAL","day":int(item.get("day",0)),"priority":5,"order":0,"data":{"kind":key,"detail":str(item.get("detail",""))}})
	# Rivalry remarks come from the settled match, not a random headline generator.
	var rivals := _dict(social.get("rivals"))
	for raw_id in rivals:
		var id := str(raw_id)
		if id in _array(social.get("blocked")) or id in _array(social.get("muted")): continue
		var rival := _dict(rivals[id])
		var recent := _array(rival.get("recent"))
		for i in range(recent.size()):
			var item := _dict(recent[i])
			var remark := str(item.get("remark",""))
			var day := int(item.get("day",0))
			if day<1 or day>today or not remark in ["REVENGE","RESPECT","TEASE","FAMILIAR"]: continue
			var serial := maxi(recent.size(),int(rival.get("played",0)))-recent.size()+i+1
			_add(rows,seen,{"key":"rival:%s:%d"%[id,serial],"source":"RIVAL","category":"CONTACTS","day":day,"priority":4,"order":serial,"id":id,"person":str(rival.get("name",people.get(id,id))),"profile":people.has(id),"data":item})
	# Only completed cups with a recorded champion. Do not copy entire brackets.
	for raw in _array(_dict(c.get("tournaments")).get("archive")):
		var cup := _dict(raw)
		var champion := str(cup.get("champion",""))
		if not bool(cup.get("finished",false)) or champion.is_empty() or not cup.has("start") or not cup.has("edition"): continue
		var participant := false
		var personal_win := false
		for raw_match in _array(cup.get("matches")):
			var tag := str(_dict(raw_match).get("player_tag",""))
			participant = participant or not tag.is_empty()
			personal_win = personal_win or tag == champion
		var mvp := _dict(cup.get("mvp"))
		var id := str(mvp.get("id",""))
		var group := "PERSONAL" if participant else ("CONTACTS" if _known(social,id) else "SCENE")
		var data := {"name":str(cup.get("name","")),"champion":champion,"runner_up":str(cup.get("runner_up","")),"mvp":str(mvp.get("name","")),"rating":float(mvp.get("rating",0.0)),"personal_win":personal_win,"tier":str(cup.get("tier",""))}
		data["series"]=Event.cup_card(cup)
		data["edition"]=int(cup["edition"])
		data["start"]=int(cup["start"])
		_add(rows,seen,{"key":"cup:%s:%d:%d"%[data["tier"],int(cup["edition"]),int(cup["start"])],"source":"CUP","category":group,"day":int(cup["start"])+3,"priority":5 if participant else 3,"order":int(cup["edition"]),"id":id,"person":str(mvp.get("name","")),"profile":id!="you" and people.has(id),"data":data})
	# Finalized annual rankings are authoritative; legacy year records have no
	# publication day, so retain the year instead of inventing a timestamp.
	for raw in _dict(_dict(c.get("annual_awards")).get("years")).values():
		var year := _dict(raw)
		if not year.has("year"): continue
		for item in _array(year.get("top")):
			var p := _dict(item)
			var id := str(p.get("id",""))
			var rank := int(p.get("rank",0))
			if id.is_empty() or rank<1 or rank>20 or (rank!=1 and id!="you" and not _known(social,id)): continue
			var group := "PERSONAL" if id=="you" else ("CONTACTS" if _known(social,id) else "SCENE")
			var data := {"year":int(year["year"]),"rank":rank,"name":str(p.get("name",id))}
			if p.has("rating"): data["rating"] = p["rating"]
			data["top"]=Event.year_card(year.get("top",[]))
			_add(rows,seen,{"key":"year:%d:%s"%[data["year"],id],"source":"YEAR","category":group,"day":0,"priority":5,"order":int(data["year"]),"id":id,"person":data["name"],"profile":id!="you" and people.has(id),"data":data})

static func _state(c: Dictionary) -> Dictionary:
	return _dict(c.get("personal_news"))

static func _ensure(c: Dictionary) -> Dictionary:
	var s := _state(c)
	for key in ["archive","saved","read","elo_crossings"]:
		s[key] = _dict(s.get(key))
	c["personal_news"] = s
	return s

static func _sort(a: Dictionary,b: Dictionary) -> bool:
	if int(a.get("day",0)) != int(b.get("day",0)): return int(a.get("day",0)) > int(b.get("day",0))
	if int(a.get("priority",0)) != int(b.get("priority",0)): return int(a.get("priority",0)) > int(b.get("priority",0))
	if int(a.get("order",0)) != int(b.get("order",0)): return int(a.get("order",0)) > int(b.get("order",0))
	return str(a.get("key","")) < str(b.get("key",""))

static func _valid(row: Dictionary,today: int) -> bool:
	if not row.get("key") is String or str(row.get("key","")).is_empty() or not row.get("data") is Dictionary or not str(row.get("category","")) in ["PERSONAL","CONTACTS","SCENE","UPDATES"]: return false
	if not row.get("day") is int and not row.get("day") is float: return false
	if int(row["day"])<0 or int(row["day"])>today: return false
	var source := str(row.get("source",""))
	if not SOURCE_FIELDS.has(source) or (source=="CS_UPDATE")!=(row["category"]=="UPDATES"): return false
	for key in SOURCE_FIELDS[source]:
		if not row["data"].has(key): return false
	if source in ["NPC_MATCH","NPC_POST","STREAM_POST","PRO_RECORD","DM_RECORD","AIM_RECORD","AIM_MONTH","DM","TRANSFER","RIVAL"] and not row.get("person") is String: return false
	if source=="MATCH" and not row.has("milestone"): return false
	return true

static func _comment_snapshot(raw: Array,post_day: int) -> Array:
	var result: Array = []
	var seen := {}
	for value in raw:
		if not value is Dictionary: continue
		var id := str(value.get("id",""))
		var day := int(value.get("day",0))
		var ru := str(value.get("text","")).strip_edges()
		var en := str(value.get("text_en","")).strip_edges()
		if id.is_empty() or seen.has(id) or day<post_day or ru.is_empty() or en.is_empty(): continue
		seen[id]=true
		result.append({"id":id.left(128),"name":str(value.get("name",id)).left(100),"day":day,"text":ru.left(400),"text_en":en.left(400),"kind":str(value.get("kind","REPLY"))})
		if result.size()>=StreamJournal.THREAD_LIMIT: break
	return result

static func _snapshot(row: Dictionary) -> Dictionary:
	# Copy only presentation fields; never retain full save or match ledgers.
	var item := {}
	for key in ["key","source","category","day","order","priority","id","person","profile","milestone"]:
		if row.has(key): item[key] = row[key]
	if row["source"] in ["NPC_POST","STREAM_POST"]:
		item["comments"]=_comment_snapshot(_array(row.get("comments")),int(row.get("day",0)))
	var data := {}
	for key in ["pro_map_id","pro_player_id","pro_day","profile_match_id","prehistory_id","number","map","score","elo","delta","kills","deaths","assists","won","id","kind","subject","sender","detail","from","to","text","text_en","ovr","wins","losses","days","remark","known","name","champion","runner_up","mvp","rating","personal_win","tier","year","rank","status","expires","rounds","headshots","damage","adr","role","fee","edition","start","elo_delta","opponent","seed","engine_version","team","day","serial","changes_count","minutes","points","against","mode","played","team_a","team_b","score_a","score_b"]:
		var value: Variant = row["data"].get(key)
		if value is String: data[key] = value.left(1000)
		elif value is int or value is float or value is bool: data[key] = value
	if row["data"].get("news_match") is Dictionary:
		var card := Event.match_card(row["data"]["news_match"])
		if not card.is_empty(): data["news_match"]=card
	if row["source"]=="AIM_MONTH":
		data["podium"]=_array(row["data"].get("podium")).slice(0,5).duplicate(true)
	if row["source"]=="PRO_RECORD":
		data["pro_board"]=_pro_board(_array(row["data"].get("pro_board")))
	if row["source"]=="STREAM_POST" and row["data"].get("kind","")=="PRO_REACTION":
		var evidence := StreamJournal.pro_evidence(_dict(row["data"].get("pro_evidence")))
		if not evidence.is_empty(): data["pro_evidence"]=evidence
	if row["source"]=="CUP": data["series"]=Event.cup_card({"matches":row["data"].get("series",[])})
	if row["source"]=="YEAR": data["top"]=Event.year_card(row["data"].get("top",[]))
	if row["source"]=="CS_UPDATE":
		var changes := []
		for raw in _array(row["data"].get("changes")).slice(0,3):
			if not raw is Dictionary: continue
			var group := str(raw.get("group",""))
			var key := str(raw.get("key",""))
			var delta: Variant = raw.get("delta")
			if not CSMeta.KEYS.has(group) or not key in CSMeta.KEYS[group]: continue
			if not (delta is int or delta is float) or not is_finite(float(delta)): continue
			changes.append({"group":group,"key":key,"delta":clampi(int(delta),-12,12)})
		data["changes"] = changes
	item["data"] = data
	return item

# A separate bounded record archive prevents ordinary transfers and social
# stories from evicting exceptional results. No generated matches or RNG.
static func _capture_records(c: Dictionary,s: Dictionary,today: int,live: Array) -> void:
	if int(s.get("records_day",0))>=today: return
	var people := {"you":str(c.get("player_name","ROOKIE"))}
	for raw in _array(c.get("faceit_players")):
		var p := _dict(raw)
		var id := str(p.get("id",""))
		if not id.is_empty(): people[id]=str(p.get("name",id))
	var records := _dict(s.get("record_archive"))
	var rows: Array=[]
	var seen := {}
	_topic_rows(c,people,rows,seen,today,"RECORD_ARCHIVE")
	for row in live:
		if row.get("source","") in ["NPC_MATCH","MATCH"] and int(_dict(row.get("data")).get("kills",0))>=35:
			_add(rows,seen,row)
	for row in rows:
		if not _valid(row,today): continue
		var section := topic(row)
		if section not in RECORD_TOPICS: continue
		if row["source"]=="DM_RECORD" and row["data"].get("kind","")!="SEASON": continue
		var key := str(row["key"])
		if not records.has(key):
			records[key]=_snapshot(row)
	# Keep bounded, independent sections; newer high-quality stories do not
	# crowd out an entire other game mode. Existing bookmarks remain separate.
	var groups := {}
	for section in RECORD_TOPICS: groups[section]=[]
	for key in records.keys():
		var row := _dict(records[key])
		if not _valid(row,today) or topic(row) not in RECORD_TOPICS:
			records.erase(key)
			continue
		groups[topic(row)].append(row)
	for section in RECORD_TOPICS:
		var entries: Array=groups[section]
		if section in ["FACEIT_RECORDS","PRO_RECORDS","AIM_NEWS"]:
			entries=_editorial_records(entries,section)
		entries.sort_custom(_sort)
		var retained := {}
		for row in entries.slice(0,RECORD_LIMIT): retained[row["key"]]=true
		for row in groups[section]:
			if not retained.has(row["key"]): records.erase(row["key"])
	s["record_archive"]=records
	s["records_day"]=today

static func capture(c: Dictionary) -> void:
	# Invoked at day boundaries and settled matches, not every rendered frame.
	var s := _ensure(c)
	var archive: Dictionary = s["archive"]
	var today := int(c.get("day",1))
	StreamJournal.capture(c,s,today)
	# Discard the obsolete optional audience ledger from older saves.
	s.erase("audience_progress")
	var live := live_rows(c,false)
	_capture_records(c,s,today,live)
	for row in live:
		if not _valid(row,today): continue
		var source := str(row["source"])
		# Never freeze live offers or recurring routine results into permanent news.
		if source in ["MAIL","DM","WORLD"] or (source=="MATCH" and int(row.get("priority",0))<3): continue
		if source=="NPC_MATCH" and row["category"]=="SCENE" and int(row["data"].get("kills",0))<40: continue
		archive[row["key"]] = _snapshot(row)
		if source=="MATCH" and int(row.get("milestone",0))>0:
			s["elo_crossings"][str(int(row["milestone"]))] = int(row["order"])
	var buckets := {"PERSONAL":[],"CONTACTS":[],"SCENE":[],"UPDATES":[]}
	var authored_posts: Array=[]
	var social := _dict(primary(c).get("faceit_social"))
	for key in archive.keys():
		var row := _dict(archive[key])
		if not _valid(row,today): archive.erase(key)
		else:
			row["category"] = _current_category(row,social)
			if str(row.get("source",""))=="NPC_POST":
				authored_posts.append(row)
			else:
				buckets[row["category"]].append(row)
	# Keep authored character posts outside the scene-match quota.
	for category in buckets:
		var entries: Array = buckets[category]
		entries.sort_custom(_sort)
		var quota := 80 if category=="PERSONAL" else 60 if category=="CONTACTS" else 40 if category=="SCENE" else 0
		for row in entries.slice(quota): archive.erase(row["key"])
	authored_posts.sort_custom(_sort)
	for row in authored_posts.slice(Special.POST_LIMIT): archive.erase(row["key"])
	var retained: Array=archive.values()
	retained.sort_custom(_sort)
	for row in retained.slice(ARCHIVE_LIMIT+Special.POST_LIMIT): archive.erase(row["key"])

static func saved(c: Dictionary,key: String) -> bool:
	return _dict(_state(c).get("saved")).has(key)

static func read(c: Dictionary,key: String) -> bool:
	return _dict(_state(c).get("read")).has(key)

static func toggle_saved(c: Dictionary,row: Dictionary) -> bool:
	if not _valid(row,int(c.get("day",1))): return false
	var entries: Dictionary = _ensure(c)["saved"]
	var key := str(row["key"])
	if entries.has(key): entries.erase(key)
	elif entries.size()<SAVED_LIMIT: entries[key] = _snapshot(row)
	else: return false
	return true

static func mark_read(c: Dictionary,rows: Array) -> void:
	var entries: Dictionary = _ensure(c)["read"]
	for row in rows:
		if row is Dictionary and row.has("key"):
			var key := str(row["key"])
			if not entries.has(key): entries[key] = int(c.get("day",1))
	if entries.size()>READ_LIMIT:
		var keys := entries.keys()
		keys.sort_custom(func(a,b): return int(entries[a])<int(entries[b]) if int(entries[a])!=int(entries[b]) else str(a)<str(b))
		for key in keys.slice(0,entries.size()-READ_LIMIT): entries.erase(key)

static func collect(c: Dictionary,category: String = "ALL",predicate: Callable = Callable(),min_day: int = 0,author_id: String = "") -> Array:
	var today := int(c.get("day",1))
	var merged := {}
	var s := _state(c)
	var bookmarks := _dict(s.get("saved"))
	var stream_archive := {}
	if not author_id.is_empty():
		for value in StreamJournal.author_rows(s,author_id):
			var row := _dict(value)
			if _valid(row,today):
				stream_archive[row["key"]]=true
				merged[row["key"]]=row
	var record_archive := _dict(s.get("record_archive"))
	for value in record_archive.values():
		var row := _dict(value)
		if _valid(row,today): merged[row["key"]]=row
	for value in StreamJournal.rows(s):
		var row := _dict(value)
		if _valid(row,today):
			stream_archive[row["key"]]=true
			merged[row["key"]]=row
	for value in _dict(s.get("archive")).values():
		var row := _dict(value)
		if _valid(row,today): merged[row["key"]] = row
	for value in bookmarks.values():
		var row := _dict(value)
		if _valid(row,today): merged[row["key"]] = row
	var live_mail := {}
	for row in live_rows(c,category in ["ALL","FRONT","UNREAD","SAVED","UPDATES"],("FRONT" if category=="ALL" else category)):
		if not _valid(row,today): continue
		if category!="SAVED" or not bookmarks.has(row["key"]) or row["source"]=="MAIL": merged[row["key"]] = row
		if row["source"]=="MAIL": live_mail[row["key"]] = true
	var buckets := {"PERSONAL":[],"CONTACTS":[],"SCENE":[],"UPDATES":[]}
	var selected: Array = []
	var social := _dict(primary(c).get("faceit_social"))
	var profiles := {}
	for raw in _array(c.get("faceit_players")):
		if raw is Dictionary: profiles[str(raw.get("id",""))] = true
	for id in _dict(_dict(c.get("npc_generations")).get("retired")): profiles[str(id)] = true
	for value in merged.values():
		var row: Dictionary = value
		if row["source"] in ["RIVAL","NPC_POST","STREAM_POST"] and (row.get("id","") in _array(social.get("blocked")) or row.get("id","") in _array(social.get("muted"))): continue
		if row["source"]=="MAIL" and not live_mail.has(row["key"]) and category!="SAVED": continue
		if category=="SAVED" and not bookmarks.has(row["key"]): continue
		if category=="ARCHIVE" and not _dict(s.get("archive")).has(row["key"]) and not stream_archive.has(row["key"]) and not record_archive.has(row["key"]): continue
		if int(row["day"])<min_day: continue
		if not author_id.is_empty() and (row["source"] not in ["NPC_POST","STREAM_POST"] or str(row.get("id",""))!=author_id): continue
		if category=="UNREAD" and read(c,str(row["key"])): continue
		if category=="ALL" and row["source"]=="STREAM_POST": continue
		row = row.duplicate(false)
		row["category"] = _current_category(row,social)
		if category in buckets and row["category"]!=category: continue
		if category=="FRONT" and (not _front(row) or (row["source"] in ["NPC_MATCH","PRO_RECORD","DM_RECORD"] and int(row["day"])<today-7)): continue
		if category in TOPICS and category!="FRONT" and topic(row)!=category: continue
		if category=="FACEIT_RECORDS" and int(row["data"].get("kills",0))<35: continue
		if bool(row.get("profile",false)) and not profiles.has(str(row.get("id",""))): row["profile"] = false
		if row["source"]=="MAIL" and not live_mail.has(row["key"]): row["mail_missing"] = true
		if row["source"] in ["NPC_POST","STREAM_POST"]:
			var replies := _comment_snapshot(StreamJournal.comments(s,str(row["key"]))+_array(row.get("comments")),int(row.get("day",0)))
			var visible_replies: Array = []
			for reply in replies:
				var id := str(reply["id"])
				if int(reply["day"])>today or id==str(row.get("id","")) or id in _array(social.get("blocked")) or id in _array(social.get("muted")): continue
				reply["profile"]=profiles.has(id)
				visible_replies.append(reply)
			row["comments"]=visible_replies
		if predicate.is_valid() and not bool(predicate.call(row)): continue
		buckets[row["category"]].append(row)
		selected.append(row)
	# Search all retained stories in the chosen category before applying the feed cap.
	# Matching rows are paginated by the UI; do not silently drop older matches.
	if predicate.is_valid() or not author_id.is_empty():
		selected.sort_custom(_sort)
		return selected
	if category not in ["ALL","UNREAD"]:
		if category in ["FACEIT_RECORDS","PRO_RECORDS","AIM_NEWS"]: selected=_editorial_records(selected,category)
		selected.sort_custom(_sort)
		# The archive merges three independently bounded ledgers. The UI already
		# paginates this union; do not hide retained articles behind the feed cap.
		if category=="ARCHIVE": return selected
		return selected.slice(0,24 if category=="FRONT" else (RECORD_LIMIT+LIMIT if category in RECORD_TOPICS else (StreamJournal.LIMIT+40 if category=="STREAMERS" else LIMIT)))
	for group in buckets.values(): group.sort_custom(_sort)
	var out: Array = []
	while out.size()<LIMIT:
		var before := out.size()
		for key in ["PERSONAL","CONTACTS","SCENE","UPDATES","PERSONAL"]:
			if not buckets[key].is_empty() and out.size()<LIMIT: out.append(buckets[key].pop_front())
		if before==out.size(): break
	return out

# Daily editorial shortlist, applied only to browsing; search still exposes
# every retained matching result. Personal results and tournament news survive.
static func _editorial_records(rows: Array,category: String) -> Array:
	var candidates: Array = []
	var out: Array = []
	var source := {"FACEIT_RECORDS":"NPC_MATCH","PRO_RECORDS":"PRO_RECORD","AIM_NEWS":"AIM_RECORD"}
	for row in rows:
		if row["source"]!=source[category] or row["category"]=="PERSONAL": out.append(row)
		else: candidates.append(row)
	candidates.sort_custom(func(a,b):
		if int(a["day"])!=int(b["day"]): return int(a["day"])>int(b["day"])
		var ad: Dictionary=a["data"]
		var bd: Dictionary=b["data"]
		var av := float(ad.get("kills",0)) if category=="FACEIT_RECORDS" else (float(ad.get("rating",0)) if category=="PRO_RECORDS" else -float(ad.get("against",13)))
		var bv := float(bd.get("kills",0)) if category=="FACEIT_RECORDS" else (float(bd.get("rating",0)) if category=="PRO_RECORDS" else -float(bd.get("against",13)))
		if not is_equal_approx(av,bv): return av>bv
		return str(a["key"])<str(b["key"]))
	var day_counts := {}
	var authors := {}
	var cap := 5 if category=="FACEIT_RECORDS" else 4
	for row in candidates:
		var day := int(row["day"])
		var key := "%d:%s"%[day,str(row.get("id",""))]
		if authors.has(key) or int(day_counts.get(day,0))>=cap: continue
		authors[key]=true
		day_counts[day]=int(day_counts.get(day,0))+1
		out.append(row)
	return out

# A historical match summary is not a full replay. Only link the actual last
# match of the signed-in primary account, never a similarly numbered smurf match.
static func can_review_match(c: Dictionary,row: Dictionary) -> bool:
	if row.get("source","")!="MATCH": return false
	var accounts := _dict(c.get("faceit_accounts"))
	if str(accounts.get("active","main"))!="main" or not bool(accounts.get("signed_in",true)): return false
	var m := _dict(row.get("data"))
	var last := _dict(c.get("last_match"))
	if not m.has("number") or int(m["number"])!=int(c.get("matches",0)) or _dict(last.get("lobby")).is_empty(): return false
	if _array(last.get("rounds")).is_empty(): return false
	return str(last.get("map",""))==str(m.get("map","?")) and str(m.get("score",""))=="%d:%d"%[int(last.get("our_score",-1)),int(last.get("enemy_score",-1))]

# Feature the strongest fresh story, not an undated match forever.
static func featured(c: Dictionary,rows: Array) -> int:
	var today := int(c.get("day",1))
	var best := -1
	var best_score := -100000
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var day := int(row.get("day",0))
		var age := today-day
		if day<1 or age<0 or age>7: continue
		var score := 100-age*10+int(row.get("priority",0))*12
		if row["category"]=="PERSONAL": score+=14
		elif row["category"]=="CONTACTS": score+=7
		if score>best_score:
			best_score=score
			best=i
	return maxi(0,best)
