extends RefCounted
# A voluntary, soft agreement, never a reservation or an availability override.
const Rules = preload("res://scripts/faceit_rules.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Dialogue = preload("res://scripts/social_dialogue.gd")
const Queue = preload("res://scripts/shared_faceit_queue.gd")

static func active(s: Dictionary) -> Dictionary:
	if not s.get("series") is Dictionary: s["series"] = {}
	return s["series"]

static func capacity(c: Dictionary,id: String,at: int,requested: int) -> int:
	var p := Accounts.owner(c,id)
	if p.is_empty(): return 0
	var day := floori(float(at)/1440.0)+1
	var minute := posmod(at,1440)
	# Conservative forecast: leave time for a match and an ordinary break.
	var available_minutes := 0
	for offset in range(0,240,15):
		if minute+offset>=1440 or not Activity.scheduled_at(p,day,minute+offset) or not Activity.commitment(c,p,day,minute+offset).is_empty(): break
		available_minutes += 15
	return maxi(0,mini(clampi(requested,1,4),floori(float(available_minutes)/45.0)))

static func say(c: Dictionary,id: String,ru: String,en: String,intent: String = "ACCEPT") -> void:
	var msg := Dialogue.emit(c,Rules.social(c),id,intent,"PARTY")
	if not msg.is_empty(): msg["reply"] = {"ru":ru,"en":en}

static func start(c: Dictionary,s: Dictionary,id: String,requested: int) -> int:
	var now := Dialogue.minute(c)
	var n := capacity(c,id,now,requested)
	if n<=0: return 0
	active(s)[id] = {"target":n,"played":0,"day":int(c["day"]),"until":mini(now+240,int(c["day"])*1440)}
	return n

static func record(s: Dictionary,party: Array) -> void:
	for id in party:
		if active(s).has(id):
			var entry: Dictionary = active(s)[id]
			entry["played"] = mini(int(entry["target"]),int(entry["played"])+1)

static func tick(c: Dictionary,s: Dictionary,party: Array) -> void:
	var series := active(s)
	for id in series.keys():
		var entry: Dictionary = series[id]
		if not id in party or Rules.is_blocked(c,id) or not Rules.is_friend(c,id):
			series.erase(id)
			continue
		if int(entry["played"])>=int(entry["target"]):
			say(c,id,"Договорённые игры сыграли. Спасибо, до следующего раза!","That's our agreed games done. Thanks, see you next time!")
		elif Dialogue.minute(c)>=int(entry["until"]):
			say(c,id,"У меня закончилось свободное время. Продолжим в другой раз.","I'm out of free time. Let's continue another time.","BUSY")
		else:
			var status := Rules.presence(c,str(id),party)
			# An agreed series survives a short real-life break, but its original
			# end time and match count still apply.
			if not Rules.party_break(c,str(id),status).is_empty(): continue
			var reason: Array = {"AT SCHOOL":["Мне пора на учёбу.","I have to go to school."],"AT WORK":["Мне пора на работу.","I have to go to work."],"FACEIT LIMIT REACHED":["На сегодня хватит FACEIT.","That's enough FACEIT for today."],"WEEKLY FACEIT LIMIT":["На этой неделе больше не играю FACEIT.","No more FACEIT for me this week."],"RECOVERING":["Устал, нужно восстановиться.","I'm tired and need to recover."],"OFFLINE":["Мне пора по делам.","I have to go."],"SLEEPING":["Пора спать.","Time to sleep."],"TEAM PRACTICE":["У меня командная тренировка.","I've got team practice."],"TRAINING":["Мне пора тренироваться.","I have to train."],"STREAMING":["Пора начинать стрим.","Time to start my stream."],"DAY OFF":["Сегодня больше не играю.","I'm done playing today."]}.get(status,[])
			if reason.is_empty(): continue
			if status=="OFFLINE":
				reason=[Rules.party_departure_label(c,str(id),status,true)+".",Rules.party_departure_label(c,str(id),status,false)+"."]
			say(c,id,str(reason[0])+" Продолжим позже.",str(reason[1])+" Let's play later.","BUSY")
		series.erase(id)
		party.erase(id)
		s["breaks"].erase(id)

static func summary(s: Dictionary,id: String,language: String) -> String:
	var entry: Dictionary = s.get("series",{}).get(id,{})
	if entry.is_empty(): return ""
	return ("Серия: %d / %d" if language=="ru" else "Session: %d / %d") % [entry["played"],entry["target"]]
