extends RefCounted

# Public account graph: one edge per follower and target, stored compactly.
# No fabricated starting followers; real settled matches earn recognition.
const TOP_LIMIT := 300
const MAX_RESPECT := 8.0

static func key(c: Dictionary,id: String) -> String:
	return "you:"+str(c.get("faceit_accounts",{}).get("active","main")) if id=="you" else id

static func graph(c: Dictionary) -> Dictionary:
	return c.get("faceit_followers",{}) if c.get("faceit_followers",{}) is Dictionary else {}

static func count(c: Dictionary,id: String) -> int:
	var edges: Dictionary = graph(c).get(id,{})
	return edges.size()

static func bonus(c: Dictionary,id: String) -> float:
	return minf(MAX_RESPECT,2.0*log(1.0+float(count(c,id))/5.0))

static func ranks(c: Dictionary) -> Dictionary:
	var entries: Array = []
	var retired: Dictionary = c.get("npc_generations",{}).get("retired",{})
	for p in c.get("faceit_players",[]):
		if not p.has("retired_day") and not retired.has(str(p["id"])):
			entries.append({"id":str(p["id"]),"elo":int(p["elo"])})
	for a in c.get("faceit_accounts",{}).get("npc",{}).values():
		if not retired.has(str(a.get("owner",""))):
			entries.append({"id":str(a["id"]),"elo":int(a["elo"])})
	entries.append({"id":"you","elo":int(c.get("elo",650))})
	entries.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return int(a["elo"])>int(b["elo"]) if int(a["elo"])!=int(b["elo"]) else str(a["id"])<str(b["id"]))
	var out := {}
	for i in range(mini(TOP_LIMIT,entries.size())):
		out[str(entries[i]["id"])]=i+1
	return out

static func chance(rank: int,rating: float,won: bool,is_mvp: bool,rounds: int) -> float:
	if rank<1 or rank>TOP_LIMIT or rounds<12 or rating<1.30:
		return 0.0
	var visibility := 1.0+0.9*float(TOP_LIMIT-rank)/float(TOP_LIMIT-1)
	var quality := clampf((rating-1.25)*0.20,0.0,0.18)
	return clampf((quality+(0.025 if won else 0.0)+(0.035 if is_mvp else 0.0))*visibility,0.0,0.50)

static func _owner(id: String) -> String:
	if id.begins_with("npc_alt_"):
		var parts := id.split("_")
		if parts.size()==4:
			return "npc_"+parts[2]
	return "you" if id.begins_with("you:") else id

static func follows(c: Dictionary,target: String,source: String) -> bool:
	return graph(c).get(target,{}).has(source)

static func set_follow(c: Dictionary,target: String,source: String,enabled: bool,day: int) -> bool:
	if target.is_empty() or source.is_empty() or _owner(target)==_owner(source):
		return false
	var g := graph(c)
	var edges: Dictionary = g.get(target,{})
	if enabled:
		if edges.has(source):
			return false
		edges[source]=day
	else:
		if not edges.has(source):
			return false
		edges.erase(source)
	if edges.is_empty():
		g.erase(target)
	else:
		g[target]=edges
	c["faceit_followers"]=g
	return true

# Run only during actual FACEIT settlement. Spectators are not invented:
# every new NPC follower was one of the other nine real match participants.
static func observe(c: Dictionary,result: Dictionary,eligible: Dictionary,day: int) -> Array:
	var board: Array = result.get("scoreboard",[])
	var gained: Array = []
	if board.size()!=10:
		return gained
	var rounds := int(result.get("round_count",result.get("rounds",[]).size()))
	var best := -1.0
	for row in board:
		best = maxf(best,float(row.get("rating",0.0)))
	var s: Dictionary = c.get("faceit_social",{})
	var seed := int(result.get("seed",0))
	for row in board:
		var id := str(row.get("id",""))
		var rank := int(eligible.get(id,0))
		var rating := float(row.get("rating",0.0))
		var won := bool(result.get("won",false))==(int(row.get("team",0))==0)
		var probability := chance(rank,rating,won,is_equal_approx(rating,best),rounds)
		if probability<=0.0:
			continue
		var target := key(c,id)
		for other in board:
			var source_id := str(other.get("id",""))
			# The human decides their own follows; never subscribe on their behalf.
			if source_id=="you" or _owner(source_id)==_owner(target):
				continue
			if id=="you" and (source_id in s.get("blocked",[]) or source_id in s.get("muted",[])):
				continue
			if follows(c,target,source_id):
				continue
			var roll := float(posmod(("%d/%d/%s/%s/follow" % [day,seed,target,source_id]).hash(),100000))/100000.0
			var adjusted := probability*(1.0 if int(other.get("team",0))==int(row.get("team",0)) else 0.65)
			if roll<adjusted and set_follow(c,target,source_id,true,day) and id=="you":
				gained.append(source_id)
	return gained
