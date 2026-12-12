extends RefCounted
const MatchIdentity = preload("res://scripts/identity_match_session.gd")
const EncounterMemory = preload("res://scripts/identity_encounter_memory.gd")
const BackgroundReceipt = preload("res://scripts/identity_background_receipt.gd")
const ColdArchive = preload("res://scripts/cold_match_archive.gd")

const Snapshot = preload("res://scripts/news_event_snapshot.gd")
const StatRepair = preload("res://scripts/combat_stat_reconciliation.gd")
const MAX_UNREFERENCED := 256
const SETTLED_ELO_FIELDS := ["elo_before","elo_after","elo_delta_actual"]

# One compact scoreboard per real match, shared by all ten history rows.
# Move unreferenced snapshots into lossless cold pages; no age cutoff or card deletion.
static func state(c: Dictionary) -> Dictionary:
	if not c.get("profile_match_archive") is Dictionary:
		c["profile_match_archive"] = {"serial":0,"maps":{}}
	var s: Dictionary = c["profile_match_archive"]
	if not s.get("maps") is Dictionary: s["maps"] = {}
	return s

static func _keep(history: Variant,used: Dictionary) -> void:
	if not history is Array: return
	for entry in history:
		if not entry is Dictionary: continue
		var id := str(entry.get("profile_match_id",""))
		if not id.is_empty(): used[id] = true

static func _keep_history(record: Variant,used: Dictionary) -> void:
	if not record is Dictionary: return
	for key in ["history","faceit_history","match_archive"]:
		_keep(record.get(key,[]),used)

static func _keep_account(record: Variant,used: Dictionary) -> void:
	if not record is Dictionary: return
	_keep_history(record,used)
	# Transferred and retired accounts can retain different rows in their
	# serialized payload than in the current NPC's short recent history.
	_keep_history(record.get("faceit_account_payload",{}),used)

static func _prehistory_card_exists(maps: Array,id: Variant) -> bool:
	var key := str(id)
	if not key.is_valid_int(): return false
	var serial := int(key)
	if serial<1 or serial>maps.size() or str(serial)!=key: return false
	var card: Variant = maps[serial-1]
	return card is Dictionary and card.get("scoreboard") is Array and card["scoreboard"].size()==10

static func prune(c: Dictionary) -> void:
	var s := state(c)
	var used := {}
	_keep_history(c,used)
	for p in c.get("faceit_players",[]):
		_keep_account(p,used)
	var accounts: Dictionary = c.get("faceit_accounts",{})
	for p in accounts.get("npc",{}).values():
		_keep_account(p,used)
	for p in accounts.get("own",{}).values():
		if p is Dictionary: _keep_history(p.get("data",{}),used)
	var generations: Dictionary = c.get("npc_generations",{})
	for key in ["retired","retired_aliases"]:
		for p in generations.get(key,{}).values():
			_keep_account(p,used)
	# Visible LINK posts are references just like player match histories.
	for channels in [c.get("link_channels",{}).get("channels",{}),c.get("link_groups",{}).get("history",{})]:
		if not channels is Dictionary: continue
		for messages in channels.values():
			if not messages is Array: continue
			for msg in messages:
				if msg is Dictionary:
					var key := str(msg.get("match_id",""))
					if not key.is_empty(): used[key]=true
	EncounterMemory.retain(c,used)
	ColdArchive.archive_unreferenced(s,used)
	# World generation moves version-2 cards into a permanent, indexed archive.
	# Keep existing private evidence for those cards too; never backfill it.
	if s.get("identity_by_match") is Dictionary:
		var archive: Variant = c.get("world_prehistory",{})
		var maps: Array = archive["maps"] if archive is Dictionary and int(archive.get("version",0))==2 and archive.get("maps") is Array else []
		for id in s["identity_by_match"].keys():
			if not s["maps"].has(id) and not _prehistory_card_exists(maps,id):
				s["identity_by_match"].erase(id)
	# Resolved team dialogue is observer-private, and only useful while the
	# corresponding settled encounter remains available.
	if s.get("dialogue_by_match") is Dictionary:
		for id in s["dialogue_by_match"].keys():
			if not s["maps"].has(id): s["dialogue_by_match"].erase(id)
	BackgroundReceipt.prune(s,c.get("world_prehistory"))

static func record(c: Dictionary,result: Dictionary,day: int,end_minute: int=-1) -> String:
	var card := Snapshot.match_card(result)
	if card.is_empty(): return ""
	var s := state(c)
	var serial := maxi(0,int(s.get("serial",0)))+1
	# Generated history owns IDs 1..N even after moving out of hot maps.
	# Never recycle those IDs if an older checkpoint has a stale serial.
	var prehistory: Variant=c.get("world_prehistory")
	if prehistory is Dictionary and int(prehistory.get("version",0))==2 and prehistory.get("maps") is Array:
		serial=maxi(serial,prehistory["maps"].size()+1)
	if serial%MAX_UNREFERENCED==0 and not bool(c.get("_world_generation_active",false)): prune(c)
	while s["maps"].has(str(serial)) or ColdArchive.has_id(s,str(serial)): serial += 1
	var id := str(serial)
	s["serial"] = serial
	card["day"] = day
	# The lobby owns the true match start; end_minute is only settlement time.
	var lobby: Variant=result.get("lobby",{})
	if lobby is Dictionary:
		var started: Variant=lobby.get("match_start",-1)
		if (started is int or started is float) and is_finite(float(started)) and floorf(float(started))==float(started) and float(started)>=0.0 and float(started)<1000000000.0:
			card["started_at"]=int(started)
	var order := Snapshot.round_order(result)
	if not order.is_empty(): card["round_order"]=order
	var side_stats := StatRepair.side_counts(result)
	if not side_stats.is_empty(): card["side_stats"]=side_stats
	# end_minute may cross midnight; retain the absolute game minute.
	if day>0 and end_minute>=0: card["finished_at"] = (day-1)*1440+end_minute
	# Add only public numeric statistics from the actual engine.
	for i in range(card["scoreboard"].size()):
		var row: Dictionary = result["scoreboard"][i]
		for key in ["kas","multi"]:
			if row.has(key): card["scoreboard"][i][key] = row[key]
	s["maps"][id] = card
	# Kept separate from public cards returned by resolve() and news snapshots.
	var evidence := MatchIdentity.for_archive(result,card["scoreboard"])
	if not evidence.is_empty():
		if not s.get("identity_by_match") is Dictionary: s["identity_by_match"]={}
		s["identity_by_match"][id]=evidence
		if day>0 and not bool(c.get("_world_generation_active",false)):
			var dialogue:=_resolved_dialogue(result,card["scoreboard"])
			if not dialogue.is_empty():
				if not s.get("dialogue_by_match") is Dictionary: s["dialogue_by_match"]={}
				s["dialogue_by_match"][id]=dialogue
	return id

# Only compact outcomes from actual resolved in-match criticism. No dialogue
# text, private effects, hidden personality or automatic reply generation.
static func _resolved_dialogue(result: Dictionary,board: Array) -> Array:
	var out: Array=[]
	var events: Variant=result.get("incidents",[])
	if not events is Array or board.size()!=10: return out
	var rounds:=int(result.get("our_score",0))+int(result.get("enemy_score",0))
	for raw in events:
		if not raw is Dictionary: continue
		var speaker: Variant=raw.get("speaker_index")
		var target: Variant=raw.get("target_index")
		var round_no: Variant=raw.get("round")
		if not _dialogue_int(speaker,0,9) or not _dialogue_int(target,0,9) or not _dialogue_int(round_no,1,rounds) or speaker==target: continue
		var a: Dictionary=board[int(speaker)]
		var b: Dictionary=board[int(target)]
		if a["team"]!=b["team"] or raw.get("speaker")!=a["id"] or raw.get("target")!=b["id"]: continue
		var action: Variant=raw.get("action")
		if not action is String or not action in ["FOCUS","CALM","RUDE","GRIEF","DUEL"]: continue
		var entry: Array=[int(speaker),int(target),int(round_no),action]
		if not entry in out: out.append(entry)
	return out

static func _dialogue_int(value: Variant,low: int,high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floor(float(value))==float(value) and float(value)>=low and float(value)<=high

# Called after the real settlement, including clamping at the Elo floor.
static func record_elo(c: Dictionary,match_id: String,entry: Dictionary) -> void:
	if match_id.is_empty(): return
	var card: Dictionary=c.get("profile_match_archive",{}).get("maps",{}).get(match_id,{})
	var board: Array=card.get("scoreboard",[])
	for row in board:
		if str(row["id"])!=str(entry.get("id","")): continue
		for key in SETTLED_ELO_FIELDS:
			if entry.has(key): row[key]=entry[key]
		# A missing Elo field is enough to reject an unfinished settlement.
		# Avoid repeating the expensive numeric/identity validation during
		# the first nine callbacks. The final helper still validates every
		# value, UID, operator and score (including malformed old saves).
		if bool(c.get("_world_generation_active",false)) or board.size()!=10: return
		for candidate in board:
			if not candidate is Dictionary or not candidate.has_all(SETTLED_ELO_FIELDS): return
		EncounterMemory.remember_settled(c,match_id)
		return

static func _known_names(c: Dictionary) -> Dictionary:
	var names := {"you":str(c.get("player_name","You"))}
	for p in c.get("faceit_players",[]):
		if p is Dictionary: names[str(p.get("id",""))] = str(p.get("name",p.get("id","")))
	for records in [c.get("faceit_accounts",{}).get("npc",{}),c.get("npc_generations",{}).get("retired",{}),c.get("npc_generations",{}).get("retired_aliases",{})]:
		if records is Dictionary:
			for id in records:
				var p: Variant = records[id]
				if p is Dictionary: names[str(id)] = str(p.get("name",id))
	return names

static func _prehistory(c: Dictionary,id: String) -> Dictionary:
	if not id.begins_with("pre_"): return {}
	var maps: Variant = c.get("world_prehistory",{}).get("maps",[])
	if not maps is Array: return {}
	var index := int(id.trim_prefix("pre_"))-1
	if index<0 or index>=maps.size(): return {}
	var game: Variant = maps[index]
	if not game is Dictionary or str(game.get("id",""))!=id: return {}
	var rows: Array = []
	var names := _known_names(c)
	for entry in game.get("rows",[]):
		if not entry is Dictionary: return {}
		var row: Dictionary = entry.duplicate()
		row["name"] = names.get(str(row.get("id","")),str(row.get("id","")))
		rows.append(row)
	var source: Dictionary={"map":game.get("map",""),"our_score":game.get("a",-1),"enemy_score":game.get("b",-1),"scoreboard":rows}
	for key in ["overtime_rules_version","rating_model_version","mvp_id","party_groups","party_groups_complete"]:
		if game.has(key): source[key]=game[key]
	var card := Snapshot.match_card(source)
	if not card.is_empty():
		card["day"] = game.get("day",0)
		var order := Snapshot.round_order({"round_order":game.get("round_order",""),"our_score":card["our_score"],"enemy_score":card["enemy_score"]})
		if not order.is_empty(): card["round_order"]=order
	return card

static func _matches(card: Dictionary,id: String,entry: Dictionary) -> bool:
	if card.is_empty(): return false
	var board: Variant = card.get("scoreboard",[])
	if not board is Array or board.size()!=10: return false
	if not str(entry.get("map","")).is_empty() and str(card.get("map",""))!=str(entry["map"]): return false
	for p in board:
		if not p is Dictionary or str(p.get("id",""))!=id: continue
		var side := int(p.get("team",-1))
		if side not in [0,1]: return false
		if entry.has("team") and side!=int(entry["team"]): return false
		var score := "%d:%d"%[card.get("our_score",-1),card.get("enemy_score",-1)] if side==0 else "%d:%d"%[card.get("enemy_score",-1),card.get("our_score",-1)]
		if not str(entry.get("score","")).is_empty() and score!=str(entry["score"]): return false
		for key in ["kills","deaths","assists"]:
			if entry.has(key) and int(entry[key])!=int(p.get(key,-1)): return false
		return true
	return false

# Account histories survive sales and slot moves. Use the actual recorded
# participant, never a new owner's identity, for a linked scoreboard.
static func recorded_id(card: Dictionary,id: String,entry: Dictionary) -> String:
	var original:=str(entry.get("id",id))
	if not str(entry.get("profile_match_id","")).is_empty() and _matches(card,original,entry): return original
	return id

# Private navigation evidence must travel with the exact archived match.
# The same numeric ID may be stored in hot, cold, or generated prehistory
# storage. Never infer a missing historical UID from today's roster.
# This helper is for trusted internal consumers; never attach its result
# to a public card or UI metadata.
static func record_with_identity(c: Dictionary,match_id: String) -> Dictionary:
	if match_id.is_empty(): return {}
	var archive: Variant=c.get("profile_match_archive")
	if not archive is Dictionary: return {}
	var stamps: Variant=archive.get("identity_by_match",{})
	var evidence: Variant=stamps.get(match_id,{}) if stamps is Dictionary else {}
	var maps: Variant=archive.get("maps",{})
	var hot: Variant=maps.get(match_id) if maps is Dictionary else null
	if hot is Dictionary and not hot.is_empty():
		return {"card":hot,"identity":evidence}
	var cold:=ColdArchive.record_for(archive,match_id)
	if not cold.is_empty():
		var card: Variant=cold.get("card")
		if not card is Dictionary or card.is_empty(): return {}
		# Identity and scoreboard are sealed in the same record.
		return {"card":card,"identity":cold.get("identity",{})}
	var prehistory: Variant=c.get("world_prehistory")
	if prehistory is Dictionary and int(prehistory.get("version",0))==2:
		var archived_maps: Variant=prehistory.get("maps")
		if archived_maps is Array and _prehistory_card_exists(archived_maps,match_id):
			return {"card":archived_maps[int(match_id)-1],"identity":evidence}
	return {}

static func resolve(c: Dictionary,id: String,entry: Dictionary) -> Dictionary:
	var key := str(entry.get("profile_match_id",""))
	var card: Dictionary = c.get("profile_match_archive",{}).get("maps",{}).get(key,{}) if not key.is_empty() else {}
	if _matches(card,recorded_id(card,id,entry),entry): return card
	if not key.is_empty():
		card=ColdArchive.card(c.get("profile_match_archive",{}),key)
		if _matches(card,recorded_id(card,id,entry),entry): return card
	var archive: Dictionary=c.get("world_prehistory",{})
	if int(archive.get("version",0))==2 and key.is_valid_int():
		var index:=int(key)-1
		var maps: Array=archive.get("maps",[])
		if index>=0 and index<maps.size() and _matches(maps[index],recorded_id(maps[index],id,entry),entry): return maps[index]
	card = _prehistory(c,str(entry.get("prehistory_id","")))
	if _matches(card,id,entry): return card
	card = entry.get("news_match",{}) if entry.get("news_match",{}) is Dictionary else {}
	if _matches(card,id,entry): return card
	card = Snapshot.legacy_match(c,{"id":id,"data":entry})
	if _matches(card,id,entry): return card
	# Old saves may retain only the individual row. Never fabricate the
	# other nine players or run today's engine to reconstruct old scores.
	return {}
