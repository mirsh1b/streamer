extends RefCounted
# Shared post-match decisions for NPC-only and mixed parties. No matchmaking
# bonuses, fake matches or random rerolls on reopening a page.
const Personality = preload("res://scripts/npc_chat_personality.gd")
const Parties = preload("res://scripts/npc_parties.gd")

static func roll(key: String) -> float:
	return float(posmod(key.hash(),10000))/10000.0

static func review(captain: String,member: String,board: Array,trust: float,tension: float,previous: float,key: String) -> Dictionary:
	var row: Dictionary={}
	for item in board:
		if item is Dictionary and str(item.get("id",""))==member:
			row=item
			break
	if row.is_empty() or not row.has("rating") or not is_finite(float(row["rating"])): return {"action":"KEEP","pressure":previous,"rating":-1.0,"reason":""}
	var team := int(row.get("team",-1))
	var total := 0.0
	var count := 0
	for item in board:
		if item is Dictionary and str(item.get("id",""))!=member and int(item.get("team",-2))==team and item.has("rating") and is_finite(float(item["rating"])):
			total+=float(item["rating"])
			count+=1
	var rating := float(row["rating"])
	var peer := total/float(count) if count>0 else 1.0
	var role := str(row.get("role",""))
	# Support and IGL can have lower fragging output; a losing team is not
	# five bad individuals. Genuine disruption is distinct from being targeted.
	var role_credit := 0.08 if role in ["SUPPORT","IGL"] else 0.0
	var victim_credit := 0.12 if not str(row.get("griefed_by","")).is_empty() else 0.0
	var bad := rating+role_credit+victim_credit<minf(0.90,peer-0.18)
	var severe := rating+role_credit+victim_credit<minf(0.63,peer-0.32)
	var grief := not str(row.get("grief_target","")).is_empty()
	var traits := Personality.traits(captain)
	var patience := float(traits["patience"])
	var ambition := float(traits["ambition"])
	var pressure := clampf(previous*0.68+(1.0 if bad else -0.75)+(0.8 if severe else 0.0)+(2.4 if grief else 0.0),0.0,6.0)
	var threshold := clampf(2.2+patience*0.020+trust*0.013-tension*0.018-ambition*0.008,1.3,4.7)
	var kick_chance := clampf(0.14+(pressure-threshold)*0.20+(100.0-patience)*0.004+(0.30 if grief else 0.0),0.0,0.94)
	var action := "KEEP"
	if (bad or grief) and pressure>=threshold and roll(key+"/"+captain+"/"+member+"/kick")<kick_chance: action="KICK"
	elif bad or grief: action="WARN"
	elif rating>=maxf(1.23,peer+0.14): action="PRAISE"
	var reason := "мешал своей команде" if grief else ("слабая игра относительно команды" if bad else ("сильный вклад в матч" if action=="PRAISE" else ""))
	return {"action":action,"pressure":pressure,"rating":rating,"reason":reason,"role":role}

static func phrase(captain: String,nickname: String,decision: Dictionary) -> String:
	var action := str(decision.get("action",""))
	var style := str(Personality.traits(captain)["style"])
	var rating := float(decision.get("rating",0.0))
	var reason := str(decision.get("reason",""))
	if action=="KICK":
		if style in ["IMPULSIVE","COMPETITIVE","AMBITIOUS"]: return "%s, на сегодня всё. %s (рейтинг %.2f). Продолжим другим составом."%[nickname,reason.capitalize(),rating]
		return "%s, давай закончим серию. Причина: %s. Рейтинг %.2f."%[nickname,reason,rating]
	if action=="WARN":
		if style in ["WARM","LOYAL","CALM"]: return "%s, давай ещё попробуем, но нужно собраться. Рейтинг %.2f."%[nickname,rating]
		if style=="ANALYTICAL": return "%s, разберись со своей ролью: %s, рейтинг %.2f. Пока остаёшься."%[nickname,reason,rating]
		return "%s, соберись. Рейтинг %.2f. Следующую нужно сыграть лучше."%[nickname,rating]
	if action=="PRAISE": return "%s, хорошая катка! Рейтинг %.2f."%[nickname,rating]
	return ""

static func wants_expansion(captain: Dictionary,won: bool,played: int,key: String) -> bool:
	var traits := Personality.traits(str(captain.get("id","")))
	var chance := clampf(0.12+float(traits["sociability"])*0.004+float(traits["patience"])*0.0015+(0.13 if not won else 0.0)-float(maxi(0,played-2))*0.06,0.05,0.72)
	return roll(key+"/expand")<chance

static func compatible_candidate(candidate: Dictionary,members: Array,day: int,tick: int) -> bool:
	if candidate.is_empty(): return false
	for peer in members:
		if peer.is_empty() or not Parties.rating_compatible(int(peer.get("elo",650)),int(candidate.get("elo",650))) or not Parties.compatible(peer,candidate) or not Parties.compatible(candidate,peer) or not Parties.reputation_willing(peer,candidate,day,tick) or not Parties.reputation_willing(candidate,peer,day,tick): return false
	return true

# Budget after the actual rest/cooldown boundary, in game minutes.
static func waiting_budget(id: String) -> int:
	var traits := Personality.traits(id)
	return clampi(12+roundi(float(traits["patience"])*0.45),15,60)

static func recruitment_budget(id: String) -> int:
	var traits := Personality.traits(id)
	return clampi(12+roundi(float(traits["patience"])*0.23+float(traits["sociability"])*0.12),15,45)

static func continuation_chance(p: Dictionary,played: int,won: bool) -> float:
	var traits := Personality.traits(str(p.get("id","")))
	var fatigue := float(p.get("condition",{}).get("fatigue",0.0))
	if fatigue>=60.0: return 0.0
	var ambition := float(traits["ambition"])/100.0
	var patience := float(traits["patience"])/100.0
	var loss_reaction := -0.12 if str(traits["style"])=="IMPULSIVE" else (-0.05 if ambition<0.6 else 0.02)
	var base := 0.58+ambition*0.23+patience*0.09+(0.04 if won else loss_reaction)
	return clampf(base-maxf(0.0,fatigue-25.0)*0.012-float(maxi(0,played-1))*0.075,0.0,0.94)

# A member can refuse to continue with a captain. Use the same evidence
# model as a captain's review, but keep the directional memory separate.
# A single poor performance is not automatically a reason to leave.
static func captain_review(member: String,captain: String,board: Array,trust: float,tension: float,previous: float,key: String) -> Dictionary:
	var decision := review(member,captain,board,trust,tension,previous,key+"/member-review")
	return {"leave":decision["action"]=="KICK","pressure":decision["pressure"],"reason":decision["reason"],"rating":decision["rating"]}

static func departure_phrase(member: String,captain_name: String,decision: Dictionary) -> String:
	var style := str(Personality.traits(member)["style"])
	if style in ["IMPULSIVE","COMPETITIVE","AMBITIOUS"]:
		return "%s, с такой игрой я дальше не пойду. Найду другую группу."%captain_name
	if style=="ANALYTICAL":
		return "Я выхожу из группы: %s. Рейтинг капитана %.2f."%[str(decision["reason"]),float(decision["rating"])]
	return "Спасибо за игры, но я лучше продолжу в другом составе."
