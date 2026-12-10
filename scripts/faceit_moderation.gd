extends RefCounted

const Accounts = preload("res://scripts/faceit_accounts.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Mail = preload("res://scripts/player_mail.gd")
const CommunityParties = preload("res://scripts/npc_parties.gd")
const AntiCheat = preload("res://scripts/faceit_anticheat.gd")
const REASONS := ["SMURFING", "ACCOUNT BUYING", "TOXICITY", "CHEATING", "GRIEFING"]
const BAN_CHANCE := 0.005
const MIN_REPORTERS := 3
const REPORT_COOLDOWN := 7
const MAX_CASES := 256
const MAX_LOG := 120

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("faceit_moderation", {}) if c.get("faceit_moderation", {}) is Dictionary else {}
	var defaults := {"cases": {}, "bans": {}, "log": [], "serial": 0, "last_day": 0, "total_reports": 0, "total_bans": 0, "loss_ledger": {}, "total_refunded_elo": 0, "personal_log": []}
	for key in defaults:
		if not s.has(key) or not Schema.compatible(s[key], defaults[key]):
			s[key] = defaults[key]
	c["faceit_moderation"] = s
	return s

static func account_key(c: Dictionary, id: String) -> String:
	return "you:" + Accounts.active_id(c) if id == "you" else id

static func identity(id: String) -> String:
	return "you" if id.begins_with("you:") else Accounts.owner_id(id)

static func ban_until(c: Dictionary, id: String, day: int = -1) -> int:
	var now := int(c.get("day", 1)) if day < 0 else day
	var s: Dictionary = c.get("faceit_moderation", {})
	var bans: Dictionary = s.get("bans", {}) if s.get("bans", {}) is Dictionary else {}
	var expiry := int(bans.get(identity(id), 0))
	return expiry if expiry > now else 0

static func banned(c: Dictionary, id: String, day: int = -1) -> bool:
	return ban_until(c, id, day) > 0

static func _case_key(target: String, reason: String) -> String:
	return target + "|" + reason

static func can_report(c: Dictionary, target: String, reason: String) -> bool:
	if target == "you" or not reason in REASONS or banned(c, "you"):
		return false
	var recent: Dictionary = c.get("faceit_social", {}).get("moderation_encounters", {})
	if int(c.get("day", 1)) - int(recent.get(target, -100)) > 7:
		return false
	return _can_submit(c, account_key(c, "you"), target, reason, int(c.get("day", 1)))

static func _can_submit(c: Dictionary, reporter: String, target: String, reason: String, day: int) -> bool:
	if identity(reporter) == identity(target) or not reason in REASONS or banned(c, target, day):
		return false
	var s := state(c)
	var cases: Dictionary = s["cases"]
	var key := _case_key(target, reason)
	if not cases.has(key):
		if cases.size() >= MAX_CASES:
			return false
		return true
	var item: Dictionary = cases[key]
	if str(item["status"]) != "PENDING" and day < int(item["closed"]) + REPORT_COOLDOWN:
		return false
	for report in item["reports"]:
		if identity(str(report["reporter"])) == identity(reporter) and day - int(report["day"]) < REPORT_COOLDOWN:
			return false
	return true

# Record the real, floor-adjusted loss once per account/match. Never infer
# lost Elo from performance or from the nominal matchmaking delta.
static func record_player_loss(c: Dictionary, lobby: Dictionary, result: Dictionary) -> void:
	var lost := -int(result.get("elo_delta", 0))
	if bool(result.get("won", false)) or lost <= 0 or int(c.get("matches", 0)) <= 0:
		return
	var account := Accounts.active_id(c)
	var match_number := int(c["matches"])
	var key := "%s:%d" % [account, match_number]
	var ledger: Dictionary = state(c)["loss_ledger"]
	if ledger.has(key):
		return
	var opponents: Array = []
	var teammates: Array = []
	for p in lobby.get("theirs", []):
		var id := str(p.get("id", ""))
		if not id.is_empty() and id != "you": opponents.append(id)
	for p in lobby.get("ours", []):
		var id := str(p.get("id", ""))
		if not id.is_empty() and id != "you": teammates.append(id)
	ledger[key] = {"account": account, "match": match_number, "day": int(c.get("day", 1)), "lost": lost, "opponents": opponents, "teammates": teammates, "cheating_opponents": opponents.filter(func(id): return result.get("anticheat_evidence",{}).has(id)), "refunded": false}

static func _eligible_losses(c: Dictionary, account: String, target: String, reason: String, day: int) -> Array:
	# A smurf/cheater on the opposing team or an account buyer/griefer on
	# the player's team may invalidate a loss. Toxicity alone does not.
	var side := "opponents" if reason in ["SMURFING", "CHEATING"] else ("teammates" if reason in ["ACCOUNT BUYING", "GRIEFING"] else "")
	var keys: Array = []
	if side.is_empty(): return keys
	var ledger: Dictionary = state(c)["loss_ledger"]
	for key in ledger:
		var loss: Dictionary = ledger[key]
		var age := day-int(loss.get("day", 0))
		if str(loss.get("account", "")) == account and age >= 0 and age <= REPORT_COOLDOWN and not bool(loss.get("refunded", false)) and target in loss.get(side, []):
			keys.append(key)
	return keys

static func _refund_confirmed(c: Dictionary, item: Dictionary, day: int) -> void:
	var s := state(c)
	var ledger: Dictionary = s["loss_ledger"]
	var accounts := Accounts.state(c)
	var refunds := {}
	var claims: Array = item["reports"].duplicate(true)
	if item["reason"]=="CHEATING":
		var by_account := {}
		for key in ledger:
			var loss: Dictionary = ledger[key]
			if loss.get("refunded",false) or not item["target"] in loss.get("cheating_opponents",[]): continue
			var account := str(loss["account"])
			if not by_account.has(account): by_account[account]=[]
			by_account[account].append(key)
		claims.clear()
		for account in by_account:
			claims.append({"reporter":"you:"+str(account),"loss_keys":by_account[account]})
	for report in claims:
		var reporter := str(report.get("reporter", ""))
		if not reporter.begins_with("you:"): continue
		var account := reporter.trim_prefix("you:")
		if not accounts["own"].has(account): continue
		var data: Dictionary = c if account == str(accounts["active"]) else accounts["own"][account]["data"]
		var amount := 0
		var count := 0
		for key in report.get("loss_keys", []):
			if not ledger.has(key): continue
			var loss: Dictionary = ledger[key]
			if str(loss.get("account", "")) != account or bool(loss.get("refunded", false)): continue
			var points := maxi(0, int(loss.get("lost", 0)))
			if points == 0: continue
			loss["refunded"] = true
			loss["case"] = int(item["number"])
			amount += points
			count += 1
			for row in data.get("match_archive", []):
				if int(row.get("number", -1)) == int(loss["match"]):
					row["elo_refunded"] = points
					break
		if amount <= 0: continue
		data["elo"] = int(data.get("elo", 650)) + amount
		data["peak_elo"] = maxi(int(data.get("peak_elo", 650)), int(data["elo"]))
		s["total_refunded_elo"] = int(s["total_refunded_elo"]) + amount
		refunds[account] = int(refunds.get(account, 0)) + amount
		Mail.send(c, "faceit-refund:%d:%s" % [int(item["number"]),account], "INFO", "FACEIT", "FACEIT_ELO_REFUND", "", "", 0, day, {"elo":amount,"matches":count,"account":str(accounts["own"][account]["name"]),"case":int(item["number"])})
	item["refunds"] = refunds

static func _submit(c: Dictionary, reporter: String, target: String, reason: String, day: int, evidence: bool = false) -> bool:
	if not _can_submit(c, reporter, target, reason, day):
		return false
	var s := state(c)
	var key := _case_key(target, reason)
	var item: Dictionary = s["cases"].get(key, {})
	if item.is_empty() or item["status"] != "PENDING":
		s["serial"] = int(s["serial"]) + 1
		item = {"number": s["serial"], "target": target, "reason": reason, "opened": day, "due": day + 3, "reports": [], "status": "PENDING", "closed": 0}
		s["cases"][key] = item
	var reports: Array = item["reports"]
	if reports.size() >= 16:
		return false
	var report := {"reporter": reporter, "day": day, "evidence": evidence}
	if reporter.begins_with("you:"):
		report["loss_keys"] = _eligible_losses(c, reporter.trim_prefix("you:"), target, reason, day)
	reports.append(report)
	s["total_reports"] = int(s["total_reports"]) + 1
	return true

static func submit_player(c: Dictionary, id: String, reason: String, description: String = "", match_number: int = -1) -> bool:
	if not can_report(c, id, reason):
		return false
	# User evidence is a discovered account link, not the hidden ground truth.
	var info := Accounts.investigation(c, id)
	var evidence := reason == "SMURFING" and not str(info["revealed"]).is_empty()
	if match_number>=0:
		var found := false
		for row in recent_matches(c):
			if int(row["number"])==match_number and row["players"].has(id): found=true
		if not found: return false
	if not _submit(c,account_key(c,"you"),id,reason,int(c.get("day",1)),evidence): return false
	var item: Dictionary = state(c)["cases"][_case_key(id,reason)]
	var report: Dictionary = item["reports"].back()
	report["description"]=description.strip_edges().left(500)
	report["match"]=match_number
	return true

static func recent_matches(c: Dictionary) -> Array:
	var result: Array=[]
	var day := int(c.get("day",1))
	for row in c.get("faceit_social",{}).get("report_matches",[]):
		if row is Dictionary and day-int(row.get("day",0))<=7 and row.get("players",{}) is Dictionary:
			result.append(row)
	return result

static func _verified(c: Dictionary, target: String, reason: String) -> bool:
	if reason == "SMURFING":
		if target.begins_with("you:"):
			var id := target.trim_prefix("you:")
			return id != "main" and int(Accounts.primary(c, "elo", 650)) >= 1500 and int(Accounts.primary(c, "elo", 650)) - int(Accounts.value(c, id, "elo", 650)) >= 400
		return not Accounts.alias_record(c, target).is_empty()
	if reason == "CHEATING":
		return AntiCheat.confirmed(c,target,int(c.get("day",1)))
	if reason == "ACCOUNT BUYING":
		var p := Accounts.owner(c, target)
		return target == identity(target) and bool(p.get("account_buyer", false))
	# Cheating, griefing and toxicity require a verified event model; statistics alone never prove them.
	return false

static func _signal(p: Dictionary, row: Dictionary) -> String:
	var elo := int(p.get("elo", 650))
	var kills := float(row.get("kills", 0))
	var deaths := maxf(1.0, float(row.get("deaths", 0)))
	var rating := float(row.get("rating", 1.0))
	if elo <= 1800 and int(p.get("matches", 0)) <= 100 and kills / deaths >= 1.5 and rating >= 1.25:
		return "SMURFING"
	if elo >= 2600 and kills / deaths <= 0.65 and rating < 0.9:
		return "ACCOUNT BUYING"
	if rating < 0.55:
		return "GRIEFING"
	return ""

# At most a few reports from a match; independent reporters must actually be participants.
static func observe(c: Dictionary, group: Array, rows: Dictionary, day: int, rng: RandomNumberGenerator, human_match: bool) -> void:
	if group.size() != 10:
		return
	if human_match:
		var social: Dictionary = c.get("faceit_social", {})
		var encounters: Dictionary = social.get("moderation_encounters", {})
		for id in encounters.keys():
			if day - int(encounters[id]) > 7:
				encounters.erase(id)
		for p in group:
			if p["id"] != "you":
				encounters[p["id"]] = day
		social["moderation_encounters"] = encounters
		c["faceit_social"] = social
	var chance := 0.10 if human_match else 0.025
	for target in group:
		var id := str(target["id"])
		var reason := _signal(target, rows.get(id, {}))
		if reason.is_empty() or rng.randf() >= chance:
			continue
		var other: Array = group.filter(func(p: Dictionary) -> bool: return p["id"] != "you" and identity(str(p["id"])) != identity(id))
		if not other.is_empty():
			var reporter: Dictionary = other[rng.randi_range(0, other.size() - 1)]
			_submit(c, str(reporter["id"]), account_key(c, id), reason, day)
		# Rare enough to avoid turning the whole platform into a report feed.

static func observe_result(c: Dictionary, result: Dictionary, human_match: bool = true) -> void:
	var lobby: Dictionary = result.get("lobby", {})
	var group: Array = lobby.get("ours", []) + lobby.get("theirs", [])
	var rows := {}
	for row in result.get("scoreboard", []):
		rows[row["id"]] = row
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d/%s/%d/%s" % [int(c.get("day", 1)), Accounts.active_id(c), int(c.get("matches", 0)), str(result.get("map", ""))]).hash()
	var day := int(c.get("day", 1))
	var token := "player:%s:%d" % [Accounts.active_id(c),int(c.get("matches",0))] if human_match else "live:%d:%s:%s" % [day,str(result.get("seed",0)),str(group.map(func(p): return p.get("id","")))]
	observe_anticheat(c,result,day,token)
	observe(c, group, rows, day, rng, human_match)
	if human_match:
		var social: Dictionary=c.get("faceit_social",{})
		var recent: Array=recent_matches(c)
		var number:=int(c.get("matches",0))
		var names: Dictionary={}
		for p in group:
			if p["id"]!="you": names[str(p["id"])]=str(p.get("name",p["id"]))
		if not names.is_empty() and not recent.any(func(row): return int(row["number"])==number):
			recent.push_front({"number":number,"day":day,"map":str(result.get("map","")),"players":names})
			social["report_matches"]=recent.slice(0,40)
			c["faceit_social"]=social
	if human_match:
		# Role conflict can provoke reports; it is not proof of actual toxicity.
		var reactions: Dictionary = lobby.get("role_plan_ours", {}).get("reactions", {})
		for p in lobby.get("ours", []):
			var id := str(p["id"])
			var reaction: Dictionary = reactions.get(id, {})
			if id != "you" and bool(reaction.get("role_conflict", false)) and float(reaction.get("stress", 0.0)) > 2.0 and rng.randf() < 0.04:
				_submit(c, id, account_key(c, "you"), "TOXICITY", day)

static func observe_anticheat(c: Dictionary, result: Dictionary, day: int, token: String) -> void:
	var evidence: Dictionary = result.get("anticheat_evidence",{})
	if evidence.is_empty(): return
	AntiCheat.collect(c,evidence,day,token)
	for id in evidence:
		var s := state(c)
		var key := _case_key(str(id),"CHEATING")
		if s["cases"].has(key) and s["cases"][key]["status"]=="PENDING": continue
		if not AntiCheat.confirmed(c,str(id),day): continue
		if banned(c,str(id),day): continue
		if not s["cases"].has(key) and s["cases"].size()>=MAX_CASES: continue
		s["serial"]=int(s["serial"])+1
		s["cases"][key]={"number":s["serial"],"target":id,"reason":"CHEATING","opened":day,"due":day+2,"reports":[],"status":"PENDING","closed":0,"automatic":true}

static func review(c: Dictionary, day: int) -> void:
	var s := state(c)
	if day <= int(s["last_day"]):
		return
	s["last_day"] = day
	var cases: Dictionary = s["cases"]
	for key in cases.keys():
		var item: Dictionary = cases[key]
		if item["status"] != "PENDING":
			if day - int(item["closed"]) > 14:
				cases.erase(key)
			continue
		if day < int(item["due"]):
			continue
		var reporters := {}
		var days := {}
		for report in item["reports"]:
			reporters[identity(str(report["reporter"]))] = true
			days[str(report["day"])] = true
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%s/%d/%d" % [key, int(item["number"]), day]).hash()
		var target := str(item["target"])
		var reason := str(item["reason"])
		var cheating := reason=="CHEATING"
		var confirmed := AntiCheat.confirmed(c,target,day) if cheating else reporters.size() >= MIN_REPORTERS and days.size() >= 2 and _verified(c, target, reason)
		if cheating and not confirmed and day<int(item["opened"])+7:
			item["due"]=day+1
			continue
		if cheating and AntiCheat.protected_account(c,target): confirmed=false
		var sanction := confirmed and not banned(c, target, day) and (cheating or rng.randf() < BAN_CHANCE)
		item["status"] = "BANNED" if sanction else ("CONFIRMED" if confirmed else "INSUFFICIENT")
		item["closed"] = day
		if confirmed:
			_refund_confirmed(c, item, day)
		if sanction:
			CommunityParties.sanction(c,Accounts.owner(c,target),day,cheating)
			var duration := rng.randi_range(3,7)
			if cheating:
				var person := Accounts.owner(c,target)
				duration=AntiCheat.convict(c,person,target,day)
				if duration<=0: duration=45
				if duration==365 and not person.is_empty():
					var market: Script=load("res://scripts/club_market.gd")
					market.replace_retiree(c,str(person["id"]),day,"ANTICHEAT BAN")
			s["bans"][identity(target)] = day + duration
			item["ban_days"]=duration
			s["total_bans"] = int(s["total_bans"]) + 1
		var involved: bool = not item.get("refunds",{}).is_empty() or str(item["target"]).begins_with("you:") or item["reports"].any(func(report): return str(report.get("reporter","")).begins_with("you:"))
		if involved:
			s["personal_log"].push_front(item.duplicate(true))
			while s["personal_log"].size()>256: s["personal_log"].pop_back()
		var log: Array = s["log"]
		log.push_front(item.duplicate(true))
		while log.size() > MAX_LOG:
			log.pop_back()
	# The report window is seven days, plus three days for review. Keep a
	# generous margin for delayed review; records cannot be reused afterward.
	var ledger: Dictionary = s["loss_ledger"]
	for key in ledger.keys():
		if day-int(ledger[key].get("day", day))>(90 if not ledger[key].get("cheating_opponents",[]).is_empty() else 21):
			ledger.erase(key)
	for id in s["bans"].keys():
		if int(s["bans"][id]) <= day:
			s["bans"].erase(id)

static func personal_cases(c: Dictionary) -> Array:
	var s := state(c)
	var id := account_key(c, "you")
	var result: Array = []
	var seen := {}
	var items: Array = s["cases"].values() + s["personal_log"] + s["log"]
	for item in items:
		var number := str(item["number"])
		if seen.has(number):
			continue
		seen[number] = true
		var outgoing := false
		var personal: Dictionary={}
		for report in item["reports"]:
			if report["reporter"] == id:
				outgoing = true
				personal=report
		var refund := int(item.get("refunds",{}).get(Accounts.active_id(c),0))
		if outgoing or item["target"]==id or refund>0:
			result.append({"number":item["number"],"target":item["target"],"reason":item["reason"],"status":item["status"],"due":item["due"],"opened":item.get("opened",0),"closed":item.get("closed",0),"ban_days":item.get("ban_days",0),"outgoing":outgoing,"elo_refund":refund,"automatic":bool(item.get("automatic",false)),"description":str(personal.get("description","")),"match":int(personal.get("match",-1))})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["number"]) > int(b["number"]))
	return result.slice(0, 120)
