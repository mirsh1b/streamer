extends RefCounted

# Public authority is deliberately separate from skill, Elo and friendship.
# Seeded reputations are fictional starting-world balance, bound to original
# NPC identities, never to a user-selected nickname or a replacement player.
const Names = preload("res://scripts/npc_nicknames.gd")
const Followers = preload("res://scripts/faceit_followers.gd")
const SkinMarket = preload("res://scripts/skin_market.gd")
const LEGENDS := {"s1mple":94.0,"device":91.0,"fallen":90.0,"neo":89.0,"taz":88.0,"karrigan":88.0,"zywoo":87.0,"niko":86.0,"apex":84.0,"ropz":80.0,"snax":78.0,"krimz":77.0,"jw":76.0,"donk":75.0,"m0nesy":70.0,"sh1ro":69.0,"twistzz":71.0,"elige":73.0,"xantares":68.0,"jame":66.0,"b1t":67.0}
const FACEIT_CAP := 42.0

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _primary(c: Dictionary, key: String, fallback: Variant) -> Variant:
	var accounts := _dict(c.get("faceit_accounts",{}))
	if str(accounts.get("active","main")) == "main":
		return c.get(key,fallback)
	var main := _dict(_dict(accounts.get("own",{})).get("main",{}))
	return _dict(main.get("data",{})).get(key,fallback)

static func _identity(p: Dictionary) -> String:
	return str(p.get("id","you"))

static func _legacy(p: Dictionary) -> float:
	var id := _identity(p)
	if not id.begins_with("npc_") or not id.trim_prefix("npc_").is_valid_int():
		return 0.0
	var slot := int(id.trim_prefix("npc_"))
	if slot < 0 or slot >= Names.NAMES.size():
		return 0.0
	return float(LEGENDS.get(Names.for_index(slot).to_lower(),0.0))

static func _public_key(c: Dictionary, p: Dictionary) -> String:
	var id := _identity(p)
	return "you:"+str(_dict(c.get("faceit_accounts",{})).get("active","main")) if id=="you" else id

static func _is_alt(c: Dictionary, p: Dictionary) -> bool:
	return bool(p.get("is_alias",false)) or _identity(p).begins_with("npc_alt_") or (_identity(p)=="you" and str(_dict(c.get("faceit_accounts",{})).get("active","main"))!="main")

static func _rank(c: Dictionary, elo: int, id: String) -> int:
	var rank := 1
	for p in c.get("faceit_players",[]):
		var other := str(p.get("id",""))
		var rating := int(p.get("elo",400))
		if other != id and not p.has("retired_day") and (rating > elo or (rating == elo and other < id)):
			rank += 1
	for p in _dict(_dict(c.get("faceit_accounts",{})).get("npc",{})).values():
		var other := str(p.get("id",""))
		var rating := int(p.get("elo",400))
		if other != id and (rating > elo or (rating == elo and other < id)):
			rank += 1
	var human := int(c.get("elo",650))
	if id!="you" and (human > elo or (human == elo and "you" < id)):
		rank += 1
	return rank

static func rank_bonus(rank: int) -> float:
	if rank == 1: return 23.0
	if rank >= 2 and rank <= 3: return 19.0
	if rank >= 4 and rank <= 10: return 15.0
	if rank >= 11 and rank <= 20: return 3.0
	if rank >= 21 and rank <= 50: return 1.0
	return 0.0

static func _rank_key(c: Dictionary, id: String) -> Dictionary:
	return _dict(_dict(c.get("respect_ladder",{})).get(id,{}))

# Record the best real leaderboard position, without counting every redraw
# or repeated match as a new award. Once reached, recognition persists.
# Only the first ten positions award persistent recognition. Keep the same
# total Elo/ID order without sorting the entire population.
static func _top_entry(entries: Array, id: String, elo: int, matches: int) -> void:
	var i := entries.size()
	while i>0:
		var other: Dictionary = entries[i-1]
		var other_elo := int(other["elo"])
		if elo<other_elo or (elo==other_elo and id>=str(other["id"])): break
		i-=1
	if i>=10: return
	# Allocate a snapshot only for a candidate that enters the exact top ten.
	entries.insert(i,{"id":id,"elo":elo,"matches":matches})
	if entries.size()>10: entries.pop_back()

static func refresh_ladder(c: Dictionary) -> void:
	var entries: Array = []
	for p in c.get("faceit_players",[]):
		if not p.has("retired_day"):
			_top_entry(entries,str(p["id"]),int(p["elo"]),int(p.get("matches",0)))
	for p in _dict(_dict(c.get("faceit_accounts",{})).get("npc",{})).values():
		_top_entry(entries,str(p["id"]),int(p["elo"]),int(p.get("matches",0)))
	_top_entry(entries,_public_key(c,c),int(c.get("elo",650)),int(c.get("matches",0)))
	var history := _dict(c.get("respect_ladder",{}))
	for i in range(mini(10,entries.size())):
		var p: Dictionary = entries[i]
		if int(p["matches"])<10:
			continue
		var record := _dict(history.get(p["id"],{}))
		record["best_rank"] = mini(int(record.get("best_rank",11)),i+1)
		history[p["id"]] = record
	c["respect_ladder"] = history

static func breakdown(c: Dictionary, p: Dictionary = {}, rank: int = -1, public_view: bool = false) -> Dictionary:
	var person := c if p.is_empty() else p
	var id := _identity(person)
	var own := id=="you"
	var anonymous := _identity(person).begins_with("npc_alt_") or (public_view and _is_alt(c,person))
	var key := _public_key(c,person) if public_view else ("you:main" if own else id)
	var elo := int(person.get("elo",650))
	var matches := int(person.get("matches",0))
	if own and not public_view:
		elo = int(_primary(c,"elo",650))
		matches = int(_primary(c,"matches",0))
	if rank < 0:
		# Only high-Elo players need a full rank lookup on demand. Bulk market
		# scoring passes zero and uses earned leaderboard recognition instead.
		rank = _rank(c,elo,id) if elo>=1800 else 0
	var season := _dict(_dict(_dict(c.get("faceit_season_awards",{})).get("honors",{})).get(key,{}))
	var best := int(_rank_key(c,key).get("best_rank",11))
	var best_bonus := rank_bonus(best)*0.45 if best<=10 else 0.0
	var base_elo := clampf((float(elo)-1000.0)/2500.0,0.0,1.0)*12.0
	var experience := minf(4.0,log(1.0+float(maxi(0,matches))/50.0)*1.7)
	var ladder := minf(FACEIT_CAP,base_elo+experience+(rank_bonus(rank) if matches>=10 else 0.0)+best_bonus+minf(10.0,3.0*float(season.get("top10",0))+5.0*float(season.get("champion",0))))
	var career := _dict(c.get("pro_career",{})) if own else _dict(person.get("career_life",{}))
	var h := _dict(_dict(_dict(c.get("annual_awards",{})).get("honors",{})).get(id,{}))
	var hall := _dict(_dict(c.get("annual_awards",{})).get("hall",{})).has(id)
	var appearances := _dict(career.get("appearances",{}))
	var pro_maps := int(career.get("matches",0)) if own else int(career.get("pro_maps",0))
	var pro_wins := int(career.get("wins",0)) if own else int(career.get("pro_wins",0))
	var rating_sum := float(career.get("rating_sum",0.0)) if own else float(career.get("pro_rating_sum",0.0))
	var tier_bonus := 0.0
	if own:
		tier_bonus = minf(12.0, float(appearances.get("T1",0))*0.32 + float(appearances.get("T2",0))*0.12 + float(appearances.get("T3",0))*0.04)
	else:
		var club := str(career.get("club",""))
		if not club.is_empty():
			tier_bonus = 4.0
	var professional := minf(24.0,log(1.0+float(maxi(0,pro_maps))/8.0)*3.2+tier_bonus+minf(4.0,float(pro_wins)*0.04)+clampf((rating_sum/maxf(1.0,pro_maps)-1.0)*10.0,0.0,4.0))
	var trophies := minf(38.0,2.0*float(h.get("titles",0))+3.0*float(h.get("mvps",0))+4.0*float(h.get("t1_titles",0))+5.0*float(h.get("t1_mvps",0)))
	var annual := minf(40.0,5.0*float(h.get("top20",0))+7.0*float(h.get("top5",0))+12.0*float(h.get("number_one",0))+2.0*float(h.get("young_awards",0)))
	var amateur := minf(5.0,2.0*float(_dict(career.get("amateur",{})).get("titles",0))) if own else minf(4.0,log(1.0+float(career.get("amateur_maps",0)))*0.8)
	var legacy := maxf(_legacy(person),85.0 if hall else 0.0)
	var conduct := clampf((float(career.get("professionalism",65.0))-65.0)*0.16,-10.0,5.0) if own else 0.0
	var bans := _dict(_dict(c.get("faceit_moderation",{})).get("bans",{}))
	var sanction_id := id
	if id.begins_with("npc_alt_"):
		var parts := id.split("_")
		if parts.size()==4:
			sanction_id = "npc_"+parts[2]
	var penalty := 12.0 if int(bans.get(sanction_id,0))>int(c.get("day",1)) else 0.0
	if not anonymous: penalty+=minf(60.0,30.0*float(person.get("_ac_convictions",0)))
	if anonymous:
		professional = 0.0
		trophies = 0.0
		annual = 0.0
		amateur = 0.0
		legacy = 0.0
		conduct = 0.0
	var followers := Followers.bonus(c,key)
	var raw := ladder+professional+trophies+annual+amateur+conduct+followers
	if pro_maps==0 and trophies==0.0 and annual==0.0 and legacy==0.0:
		raw = minf(raw,FACEIT_CAP+followers)
	var skins := 0.0 if anonymous else SkinMarket.bonus(c,person,public_view)
	var total := clampf(maxf(raw,legacy)+skins-penalty,0.0,100.0)
	return {"score":total,"skins":skins,"faceit":ladder,"followers":followers,"professional":professional,"trophies":trophies,"annual":annual,"amateur":amateur,"legacy":legacy,"conduct":conduct,"penalty":penalty,"rank":rank,"best_rank":best}

static func score(c: Dictionary, p: Dictionary = {}, rank: int = -1, public_view: bool = false) -> float:
	return float(breakdown(c,p,rank,public_view)["score"])

static func tier(value: float, language: String = "ru") -> String:
	if value>=85.0: return "Легенда" if language=="ru" else "Legend"
	if value>=65.0: return "Звезда сцены" if language=="ru" else "Scene star"
	if value>=45.0: return "Авторитет" if language=="ru" else "Established pro"
	if value>=25.0: return "Известный игрок" if language=="ru" else "Recognized player"
	if value>=10.0: return "На слуху" if language=="ru" else "Known prospect"
	return "Неизвестный" if language=="ru" else "Unknown"

static func party_bonus(value: float) -> float:
	return clampf(value/100.0,0.0,1.0)*0.28

static func selection_bonus(value: float) -> float:
	return clampf(value/100.0,0.0,1.0)*9.0
