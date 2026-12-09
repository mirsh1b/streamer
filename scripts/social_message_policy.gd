extends RefCounted

# Read-only decision over a bounded newest-first chat history. Offline replies
# represent a rare mobile check; sleep and live matches never auto-reply.
static func recent_count(history: Array, now: int) -> int:
	var count := 0
	for entry in history:
		if now-int(entry.get("minute",now))>15:
			break
		if entry.get("source","")=="PLAYER":
			count += 1
	return count

static func allow_reply(id: String, status: String, now: int, history: Array, relation: Dictionary) -> bool:
	if now<int(relation.get("silence_until",-1)) or recent_count(history,now)>=4:
		return false
	if status in ["ONLINE","PARTY"]:
		return true
	if status in ["SLEEPING","IN MATCH","RETIRED","BANNED"]:
		return false
	# One busy reply per hour at most, with no reroll on every message.
	for entry in history:
		if now-int(entry.get("minute",now))>=60:
			break
		if entry.get("source","")=="DIRECT" and entry.has("reply"):
			return false
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s/%d/mobile-reply-v1" % [id,floori(float(now)/60.0)]).hash()
	var chance := 0.08 if status=="OFFLINE" else (0.04 if status in ["IN TOURNAMENT","TEAM MATCH DAY","TEAM PRACTICE"] else 0.12)
	return rng.randf()<chance

static func recently_replied(history: Array, answer: Dictionary) -> bool:
	var checked := 0
	for entry in history:
		if entry.get("source","")!="DIRECT" or not entry.has("reply"):
			continue
		var previous: Dictionary = entry["reply"]
		if str(previous.get("ru",""))==str(answer.get("ru","")) or str(previous.get("en",""))==str(answer.get("en","")):
			return true
		checked += 1
		if checked>=3:
			break
	return false

# Three messages in fifteen minutes are free. Further flooding erodes the
# relationship, more strongly for impatient NPCs. Return true on a falling out.
static func penalize_spam(relation: Dictionary, count: int, patience: int, friend: bool, can_see: bool) -> bool:
	if count>=3:
		var extra := 2 if patience<45 else 0
		relation["trust"] = clampi(int(relation.get("trust",40))-4-extra,0,100)
		relation["tension"] = clampi(int(relation.get("tension",0))+9+extra,0,100)
	if not friend or not can_see:
		return false
	var limit := 6 if patience<45 else 9
	return int(relation.get("tension",0))>=55 and (count>=limit or int(relation.get("trust",40))<=15)

static func end_friendship(s: Dictionary, id: String, now: int, relation: Dictionary) -> void:
	var day := floori(float(now)/1440.0)+1
	s["friends"].erase(id)
	s["invites"].erase(id)
	for key in ["friend_links","invite_expiry","requeue_offers","requeue_until","party_cooldown"]:
		s[key].erase(id)
	s["friend_requests"][id] = {"status":"FRIENDSHIP ENDED","resolved":day,"due":day,"reason":"MESSAGE SPAM"}
	s["friend_cooldown"][id] = day+7
	relation["silence_until"] = now+7*1440
