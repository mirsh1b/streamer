extends SceneTree
const News = preload("res://scripts/personal_news_data.gd")

func _initialize() -> void:
	call_deferred("_run")

func _match(number: int,day: int,elo: int,delta: int) -> Dictionary:
	return {"number":number,"day":day,"elo":elo,"delta":delta,"kills":30,"deaths":10,"assists":3,"map":"MIRAGE","score":"13:6","won":delta>0}

func _find(rows: Array,key: String) -> Dictionary:
	for row in rows:
		if row["key"]==key: return row
	return {}

func _assert_contact_categories() -> void:
	var id := "npc_900021"
	var key := "npc-match:%s:1:1"%id
	var c := {"day":1,"elo":650,"matches":0,"faceit_players":[{"id":id,"name":"Recrent","elo":2700,"matches":1,"history":[{"day":1,"kills":39,"deaths":20,"assists":5,"map":"ANCIENT","score":"17:19"}]}],"faceit_social":{"friends":[],"dm_encounters":{}}}
	assert(_find(News.collect(c,"SCENE"),key)["category"]=="SCENE")
	c["faceit_social"]["dm_encounters"][id]={"days":1,"last_day":1,"wins":3,"losses":9}
	var before := c.duplicate(true)
	var row := _find(News.collect(c),key)
	assert(row["category"]=="SCENE","One DM day does not make a pro a personal acquaintance")
	assert(c==before)
	assert(_find(News.collect(c,"CONTACTS"),key).is_empty())
	assert(not _find(News.collect(c,"PERSONAL"),"dm:%s:1"%id).is_empty())
	var stale := row.duplicate(true)
	stale["category"]="CONTACTS"
	c["personal_news"]={"archive":{key:stale.duplicate(true)},"saved":{key:stale.duplicate(true)},"read":{key:1}}
	c["faceit_players"][0]["history"]=[]
	before=c.duplicate(true)
	assert(_find(News.collect(c,"SAVED"),key)["category"]=="SCENE")
	assert(_find(News.collect(c,"ARCHIVE"),key)["category"]=="SCENE")
	assert(_find(News.collect(c,"CONTACTS"),key).is_empty())
	assert(c==before and News.saved(c,key) and News.read(c,key))
	News.capture(c)
	assert(c["personal_news"]["archive"][key]["category"]=="SCENE")
	c["day"]=2
	c["faceit_social"]["dm_encounters"][id]["days"]=2
	assert(_find(News.collect(c,"CONTACTS"),key)["category"]=="CONTACTS")
	c["faceit_social"]["dm_encounters"]={}
	c["faceit_social"]["shared_matches"]={id:{"played":1}}
	assert(_find(News.collect(c,"CONTACTS"),key)["category"]=="CONTACTS")
	c["faceit_social"]["shared_matches"]={}
	c["faceit_social"]["rivals"]={id:{"played":1}}
	assert(_find(News.collect(c,"CONTACTS"),key)["category"]=="CONTACTS")
	c["faceit_social"]["rivals"]={}
	c["faceit_social"]["friends"]=[id]
	assert(_find(News.collect(c,"CONTACTS"),key)["category"]=="CONTACTS")
	c["faceit_accounts"]={"active":"alt","own":{"main":{"data":{"faceit_social":{"friends":[]}}}}}
	assert(_find(News.collect(c,"CONTACTS"),key).is_empty())
	assert(_find(News.collect(c,"SCENE"),key)["category"]=="SCENE")
	print("PASS: day-one Recrent news, archive and saved category repair, true contacts, primary-account isolation")

func _assert_cs_updates() -> void:
	var c := {"day":1}
	assert(News.collect(c,"UPDATES").is_empty())
	c["day"]=180
	var before := c.duplicate(true)
	var releases := preload("res://scripts/cs_meta.gd").timeline(180)
	var stories := News.collect(c,"UPDATES")
	assert(not releases.is_empty() and releases.size()==stories.size())
	assert(c==before)
	for story in stories:
		var release: Dictionary = releases[int(story["data"]["serial"])-1]
		assert(story["day"]==release["day"] and story["data"]["kind"]==release["kind"])
		assert(story["data"]["changes_count"]==release["changes"].size())
		assert(story["data"]["changes"]==release["changes"])
	assert(News.collect(c,"PERSONAL").is_empty())
	assert(News.collect(c,"CONTACTS").is_empty())
	assert(News.collect(c,"SCENE").is_empty())
	assert(News.collect(c).size()==stories.size())
	var chosen: Dictionary=stories[0]
	assert(News.toggle_saved(c,chosen))
	News.mark_read(c,[chosen])
	News.capture(c)
	assert(News.collect(c,"ARCHIVE").is_empty())
	var copy := JSON.parse_string(JSON.stringify(c)) as Dictionary
	var saved: Dictionary=News.collect(copy,"SAVED")[0]
	assert(saved["key"]==chosen["key"] and saved["category"]=="UPDATES")
	assert(saved["data"]["changes"].size()==chosen["data"]["changes"].size())
	assert(News.read(copy,saved["key"]))
	assert(News.collect(copy,"UNREAD").size()==stories.size()-1)
	print("PASS real CS2 timeline: ",stories.size()," releases, saved/read round trip and isolated filters")

# Fill the three retained ledgers to their respective capacities without
# simulating any careers. The oldest stories must be reachable by pagination.
func _assert_full_archive_union() -> void:
	var c := {"day":600,"personal_news":{"archive":{},"record_archive":{},"stream_journal":{"posts":[]}}}
	var state: Dictionary=c["personal_news"]
	for i in range(News.ARCHIVE_LIMIT):
		var key := "transfer:qa:%d"%i
		state["archive"][key]={"key":key,"source":"TRANSFER","category":"SCENE","day":1+i,"order":i,"priority":2,"id":"qa","person":"QA","data":{"kind":"SIGN"}}
	var sources := ["NPC_MATCH","PRO_RECORD","DM_RECORD","AIM_RECORD"]
	var evidence := [{"kills":40},{"kills":25,"rating":2.0,"map":"NUKE"},{"kills":100,"deaths":30,"minutes":20,"kind":"SEASON"},{"score":16,"against":7,"mode":"DUEL","opponent":"Other"}]
	for section in range(sources.size()):
		for i in range(News.RECORD_LIMIT):
			var key := "record:qa:%d:%d"%[section,i]
			state["record_archive"][key]={"key":key,"source":sources[section],"category":"SCENE","day":201+i,"order":i,"priority":3,"id":"qa","person":"QA","data":evidence[section].duplicate()}
	for i in range(News.StreamJournal.LIMIT):
		state["stream_journal"]["posts"].append({"key":"stream:qa:%d"%i,"source":"STREAM_POST","category":"SCENE","day":401+i,"order":i,"priority":2,"id":"qa","person":"QA","data":{"kind":"OPINION","text":"Тест","text_en":"Test"}})
	# One exact overlap between the ordinary archive and record archive.
	var repeated: Dictionary=state["record_archive"]["record:qa:0:0"]
	state["archive"][repeated["key"]]=repeated.duplicate(true)
	var before := c.duplicate(true)
	var rows := News.collect(c,"ARCHIVE")
	assert(rows.size()==News.ARCHIVE_LIMIT+News.RECORD_LIMIT*4+News.StreamJournal.LIMIT,"All retained unique stories must be visible")
	assert(not _find(rows,"transfer:qa:0").is_empty(),"Oldest retained article must remain reachable")
	assert(rows.front()["day"]>=rows.back()["day"])
	assert(c==before,"Archive browsing must be read-only")
	assert(News.collect(c).size()<=News.LIMIT,"Main feed remains compact")
	print("PASS: complete deduplicated retained archive, chronological order and unchanged feed limit")

func _run() -> void:
	_assert_full_archive_union()
	_assert_cs_updates()
	_assert_contact_categories()
	var c := {"day":12,"player_name":"NewsJournalQA","elo":1010,"matches":1,"faceit_players":[{"id":"friend","name":"Friend","matches":20,"history":[{"day":11,"kills":41,"map":"NUKE"},{"day":12,"kills":39,"map":"MIRAGE"}]}],"faceit_social":{"friends":["friend"],"rivals":{"friend":{"played":3,"name":"Friend","recent":[{"day":12,"remark":"REVENGE","known":true,"kills":5,"deaths":2,"map":"MIRAGE","score":"13:7"}]}}},"match_archive":[_match(1,12,1010,25)],"career_museum":{"unlocked":{"FIRST_CONTRACT":{"day":9,"detail":"Club"}}},"tournaments":{"archive":[{"finished":true,"start":8,"edition":2,"tier":"T3","name":"Challenger Cup","champion":"Club","matches":[{"player_tag":"Club"}],"mvp":{"id":"friend","name":"Friend","rating":1.32}},{"finished":false,"start":9,"edition":3,"champion":"Never"}]},"annual_awards":{"years":{"2026":{"year":2026,"top":[{"id":"you","name":"NewsJournalQA","rank":5,"rating":1.15}]}}}}
	var original := c.duplicate(true)
	var live := News.collect(c)
	assert(c==original)
	assert(_find(live,"museum:FIRST_CONTRACT")["day"]==9)
	assert(_find(live,"cup:T3:2:8")["data"]["personal_win"])
	assert(_find(live,"year:2026:you")["day"]==0)
	assert(_find(live,"rival:friend:3")["data"]["kills"]==5)
	assert(_find(live,"npc-match:friend:11:19")["data"]["kills"]==41)
	News.capture(c)
	assert(News.toggle_saved(c,_find(live,"npc-match:friend:11:19")))
	News.mark_read(c,[_find(live,"npc-match:friend:11:19")])
	c["faceit_players"][0]["history"].pop_front()
	c["faceit_players"][0]["history"].append({"day":12,"kills":36})
	c["faceit_players"][0]["matches"]=21
	News.capture(c)
	assert(not _find(News.collect(c,"CONTACTS"),"npc-match:friend:12:20").is_empty())
	assert(not _find(News.collect(c,"SAVED"),"npc-match:friend:11:19").is_empty())
	assert(_find(News.collect(c,"UNREAD"),"npc-match:friend:11:19").is_empty())
	c["faceit_social"]["muted"]=["friend"]
	assert(_find(News.collect(c,"CONTACTS"),"rival:friend:3").is_empty())
	c["faceit_social"]["muted"]=[]
	# Repeated ELO crossing is never reported as a new first achievement.
	c["match_archive"]=[_match(2,13,985,-25),_match(3,14,1010,25)]
	c["day"]=14
	News.capture(c)
	assert(_find(News.collect(c,"PERSONAL"),"match:3")["milestone"]==0)
	assert(_find(News.collect(c,"PERSONAL"),"match:1")["milestone"]==1000)
	# One saved mail persists as a snapshot even after the inbox evicts it.
	c["player_mail"]={"messages":[{"id":7,"day":14,"kind":"OFFER","subject":"CONTRACT_OFFER","sender":"Club","expires":15}]}
	var letter := _find(News.collect(c,"PERSONAL"),"mail:7")
	assert(News.toggle_saved(c,letter))
	c["player_mail"]["messages"]=[]
	assert(_find(News.collect(c,"PERSONAL"),"mail:7").is_empty())
	assert(_find(News.collect(c,"SAVED"),"mail:7")["mail_missing"])
	# Replay 500 day boundaries of a high-volume feed without running 500 full careers.
	var started := Time.get_ticks_usec()
	for day in range(15,515):
		c["day"]=day
		c["match_archive"]=[_match(day,day,1010+day,25)]
		c["club_market"]={"news":[{"day":day,"kind":"TRANSFER","id":"friend","from":"A","to":"B"},{"day":day,"kind":"SIGN","id":"newcomer","from":"FREE","to":"B"}]}
		News.capture(c)
		assert(c["personal_news"]["archive"].size()<=News.ARCHIVE_LIMIT)
		assert(News.collect(c).size()<=News.LIMIT)
	assert(News.saved(c,"npc-match:friend:11:19"))
	# The public archive includes records and streamer posts as well as ordinary news.
	var archived := {}
	for row in News.collect(c,"ARCHIVE"):
		assert(not archived.has(row["key"]),"Archive must deduplicate identical stories")
		archived[row["key"]]=true
	for key in c["personal_news"]["archive"]:
		assert(archived.has(key),"Retained ordinary story missing: "+str(key))
	for key in c["personal_news"].get("record_archive",{}):
		assert(archived.has(key),"Retained record missing: "+str(key))
	assert(News.collect(c,"ARCHIVE").size()>News.LIMIT)
	assert(c["personal_news"]["elo_crossings"]["1000"]==1)
	print("PASS: 500 daily journal cycles, capped archive, stable milestones and bookmarked articles; %d ms"%((Time.get_ticks_usec()-started)/1000))
	var saved := JSON.parse_string(JSON.stringify(c)) as Dictionary
	assert(News.saved(saved,"npc-match:friend:11:19") and News.read(saved,"npc-match:friend:11:19"))
	assert(_find(News.collect(saved,"SAVED"),"mail:7")["mail_missing"])
	var empty := {"personal_news":{"archive":{"bad":{"key":"bad","category":"PERSONAL","source":"MATCH","day":1,"data":{}}}}}
	assert(News.collect(empty).is_empty())
	News.capture(empty)
	assert(empty["personal_news"]["archive"].is_empty())
	print("PASS: journal JSON round trip, malformed snapshot isolation, mute policy and saved-mail provenance")
	# Reproduce the old search truncation on a full mailbox and retained archive.
	var search_case := {"day":200,"player_mail":{"messages":[]},"personal_news":{"archive":{}}}
	for i in range(1,101):
		search_case["player_mail"]["messages"].push_front({"id":i,"day":i,"kind":"CAREER","subject":"CAREER_UPDATE","detail":"Ancient unique story" if i==1 else "Other news"})
	var query := func(row): return str(row["data"].get("detail","")).contains("Ancient unique story")
	assert(News.collect(search_case,"ALL").size()==60)
	assert(News.collect(search_case,"ALL").filter(query).is_empty())
	assert(News.collect(search_case,"ALL",query).size()==1)
	assert(News.collect(search_case,"SCENE",query).is_empty())
	assert(News.collect(search_case,"PERSONAL",func(_row): return true).size()==100)
	var old_story := {"key":"old-transfer","source":"TRANSFER","category":"SCENE","day":1,"person":"OldPlayer","data":{"kind":"SIGN","to":"LostClub"}}
	search_case["personal_news"]["archive"]["old-transfer"]=old_story
	for i in range(2,81):
		var key := "recent-transfer-%d"%i
		search_case["personal_news"]["archive"][key]={"key":key,"source":"TRANSFER","category":"SCENE","day":i,"person":"RecentPlayer","data":{"kind":"SIGN","to":"OtherClub"}}
	var old_query := func(row): return row.get("person","")=="OldPlayer"
	assert(News.collect(search_case,"SCENE").filter(old_query).is_empty())
	assert(News.collect(search_case,"SCENE",old_query).size()==1)
	assert(News.collect(search_case,"ARCHIVE",old_query).size()==1)
	var current := {"matches":3,"last_match":{"map":"NUKE","our_score":13,"enemy_score":8,"rounds":[{}],"lobby":{"map":"NUKE"}}}
	var match_row := {"source":"MATCH","data":{"number":3,"map":"NUKE","score":"13:8"}}
	assert(News.can_review_match(current,match_row))
	match_row["data"]["number"]=2
	assert(not News.can_review_match(current,match_row))
	match_row["data"]["number"]=3
	current["faceit_accounts"]={"active":"alt","signed_in":true}
	assert(not News.can_review_match(current,match_row))
	current["faceit_accounts"]={"active":"main","signed_in":false}
	assert(not News.can_review_match(current,match_row))
	# Archived match cards keep the exact roster after live history rolls over.
	var board := []
	for i in range(10):
		board.append({"id":"p%d"%i,"name":"Player %d"%i,"team":0 if i<5 else 1,"kills":44 if i==0 else i,"deaths":14,"assists":3,"rating":1.2})
	var card := preload("res://scripts/news_event_snapshot.gd").match_card({"map":"MIRAGE","our_score":16,"enemy_score":12,"scoreboard":board})
	assert(card["scoreboard"].size()==10)
	var historic := {"key":"match-test","source":"NPC_MATCH","category":"SCENE","day":1,"id":"p0","person":"Player 0","data":{"kills":44,"map":"MIRAGE","score":"16:12","news_match":card}}
	var career := {"day":1}
	assert(News.toggle_saved(career,historic))
	board[0]["kills"]=99
	var retained: Dictionary=News.collect(JSON.parse_string(JSON.stringify(career)),"SAVED")[0]
	assert(retained["data"]["news_match"]["scoreboard"][0]["kills"]==44)
	assert(retained["data"]["news_match"]["scoreboard"][9]["name"]=="Player 9")
	assert(News._snapshot({"key":"old","source":"NPC_MATCH","data":{"kills":44}})["data"].get("news_match",{}).is_empty())
	var legacy := {"faceit_players":[]}
	for p in card["scoreboard"]:
		var entry: Dictionary=p.duplicate(true)
		entry.merge({"seed":12345,"engine_version":2,"day":1,"map":"MIRAGE","score":"16:12" if int(p["team"])==0 else "12:16"})
		legacy["faceit_players"].append({"id":p["id"],"history":[entry]})
	var legacy_story := {"id":"p0","data":legacy["faceit_players"][0]["history"][0]}
	var helper = preload("res://scripts/news_event_snapshot.gd")
	assert(helper.legacy_match(legacy,legacy_story)==card)
	legacy["faceit_players"].pop_back()
	assert(helper.legacy_match(legacy,legacy_story).is_empty(),"Incomplete old roster must not invent players")
	print("PASS: exact archived ten-player match cards and honest legacy fallback")
	print("PASS: complete category search beyond 60 stories, archive search and exact primary match review eligibility")
	quit()
