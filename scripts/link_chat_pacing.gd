extends RefCounted

# One settled match can trigger at most one spontaneous LINK post.
# Public and private budgets are independent; all authors share a cooldown.
const PUBLIC_DAILY := 16
const PRIVATE_DAILY := 8
const AUTHOR_GAP := 360
const ROOM_GAP := 90
const NETWORK_GAP := 30

static func data(c: Dictionary) -> Dictionary:
	if not c.get("link_chat_pacing") is Dictionary: c["link_chat_pacing"]={}
	var s: Dictionary=c["link_chat_pacing"]
	for key in ["authors","rooms","last","counts"]:
		if not s.get(key) is Dictionary: s[key]={}
	if not s.get("matches") is Array: s["matches"]=[]
	return s

static func lane(room: String) -> String:
	return "private" if room.begins_with("group:") or room.begins_with("team:") else "public"

static func seen(c: Dictionary,match_id: String) -> bool:
	return match_id in c.get("link_chat_pacing",{}).get("matches",[])

static func allowed(c: Dictionary,room: String,id: String,stamp: int) -> bool:
	var s: Dictionary=c.get("link_chat_pacing",{})
	var bucket := lane(room)
	var day := floori(float(stamp)/1440.0)
	if day<int(s.get("day",-1)): return false
	var count: int=s.get("counts",{}).get(bucket,0) if day==int(s.get("day",-1)) else 0
	return count<(PRIVATE_DAILY if bucket=="private" else PUBLIC_DAILY) and stamp-int(s.get("authors",{}).get(id,-10000))>=AUTHOR_GAP and stamp-int(s.get("rooms",{}).get(room,-10000))>=ROOM_GAP and stamp-int(s.get("last",{}).get(bucket,-10000))>=NETWORK_GAP

static func record(c: Dictionary,room: String,id: String,match_id: String,stamp: int) -> void:
	var s := data(c)
	var day := floori(float(stamp)/1440.0)
	if day>int(s.get("day",-1)):
		s["day"]=day
		s["counts"]={}
		for key in ["authors","rooms"]:
			for old in s[key].keys():
				if stamp-int(s[key][old])>=1440: s[key].erase(old)
	var bucket := lane(room)
	s["counts"][bucket]=int(s["counts"].get(bucket,0))+1
	s["authors"][id]=stamp
	s["rooms"][room]=stamp
	s["last"][bucket]=stamp
	s["matches"].append(match_id)
	while s["matches"].size()>128: s["matches"].pop_front()
