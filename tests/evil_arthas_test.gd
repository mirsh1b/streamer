extends SceneTree
const Data=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const Special=preload("res://scripts/special_npc.gd")
const A=preload("res://scripts/player_attributes.gd")
const Rules=preload("res://scripts/faceit_rules.gd")
const Bio=preload("res://scripts/player_bio.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Memories=preload("res://scripts/career_memories.gd")
const Chemistry=preload("res://scripts/team_chemistry.gd")
const Activity=preload("res://scripts/npc_activity.gd")
const Art=preload("res://scripts/visual_assets.gd")
const Chat=preload("res://scripts/npc_chat_personality.gd")
const Aim=preload("res://scripts/aim_hub.gd")
const DM=preload("res://scripts/cybershoke.gd")
const Dialogue=preload("res://scripts/social_dialogue.gd")
const News=preload("res://scripts/personal_news_data.gd")

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var c:=Data.fresh_career()
	World.ensure_world(c)
	var p:=World.profile(c,Special.ID)
	assert(not p.is_empty())
	var d:=A.ensure(p)
	assert(p["name"]==Special.NAME and int(p["elo"])==650 and int(p["matches"])==0)
	assert(int(d["age"])==30 and is_equal_approx(float(d["potential"]),99.0) and is_equal_approx(float(p["skill"]),50.0))
	assert(d["talent_class"]=="PRODIGY" and A.prospect_kind(p)=="GENIUS" and A.prospect_label("GENIUS","ru")=="Гений")
	assert(Bio.describe(p,"ru")["kind"]=="FICTION" and Activity.chronotype(p)=="NIGHT")
	var custom := Art.character_texture(Special.ID)
	assert(custom!=null and custom.get_width()==200 and custom.get_height()==200)
	assert(Art.portrait(Special.ID)==custom and Art.account_avatar(c,Special.ID)==custom)
	assert(Special.profile_status(p,1,"ru")=="Калибровка трона")
	var status_probe: Dictionary=p.duplicate(true)
	status_probe["matches"]=1
	status_probe["history"]=[{"day":2,"won":true}]
	assert(Special.profile_status(status_probe,2,"ru")=="Разминка прошла")
	status_probe["history"][0]["won"]=false
	assert(Special.profile_status(status_probe,2,"en")=="The throne survives")
	assert(Special.profile_status(status_probe,3,"en")=="No extra calls")
	assert(int(p["matches"])==0 and int(p["elo"])==650)
	assert(not Chemistry.willing(c,Special.ID,"npc_0000",1,1))
	assert(Special.party_factor(90,0)>Special.party_factor(20,0))
	for lang in ["ru","en"]:
		var unique := {}
		var expected := 0
		for key in Special.VOICE:
			var count: int=Special.VOICE[key][0].size()
			assert(count==Special.VOICE[key][1].size() and count>=6)
			expected+=count
			for n in range(count):
				var line: String = Special.voice(str(key),n)[lang]
				assert(not line.is_empty() and not unique.has(line))
				unique[line]=true
		assert(unique.size()==expected)
		for key in Special.MATCH_VOICE:
			var lines: Array=Special.MATCH_VOICE[key]
			assert(lines[0].size()==lines[1].size() and lines[0].size()>=8)
			for n in range(lines[0].size()):
				assert(Special.match_voice(str(key),n)[lang]==lines[0 if lang=="ru" else 1][n])
	var cold: Dictionary={"trust":30,"tension":0}
	var warm: Dictionary={"trust":95,"tension":0}
	var answers := {}
	for serial in range(50):
		var message:=Chat.reply(Special.ID,"го faceit", "ONLINE","",cold,0.0,false,0,serial)
		answers[message["ru"]]=true
		assert(message["ru"] in Special.VOICE["PLAY"][0])
		var friend_message:=Chat.reply(Special.ID,"го faceit","ONLINE","",warm,0.0,true,0,serial)
		assert(friend_message["ru"] in Special.VOICE["PLAY_WARM"][0])
	assert(answers.size()>=4)
	var accepted:=Chat.party_reply_text(Special.ID,"PARTY INVITATION ACCEPTED","ONLINE","",1)
	assert(accepted["ru"] in Special.VOICE["ACCEPT"][0])
	var refused:=Chat.party_reply_text(Special.ID,"PARTY INVITATION DECLINED","ONLINE","",1)
	assert(refused["ru"] in Special.VOICE["DECLINE"][0])
	print("PASS: expanded character dialogue, profile signature, custom avatar, trust and consent aware")
	assert(Accounts.aliases_for(c,Special.ID).is_empty())
	var ordinary: Dictionary=p.duplicate(true)
	ordinary["id"]="qa_same_skills"
	for mode in Aim.MODES:
		assert(is_equal_approx(Aim.power(p,mode)-Aim.power(ordinary,mode),Special.AIM_POWER_BONUS))
	var special_wins:=0
	var equal_wins:=0
	for seed in range(160):
		special_wins+=int(Aim.simulate(p,ordinary,"RIFLE",seed*7919)["won"])
		equal_wins+=int(Aim.simulate(ordinary,ordinary.duplicate(true),"RIFLE",seed*7919)["won"])
	assert(special_wins>equal_wins and special_wins<160)
	var dm_days:=0
	var cup_days:=0
	for day in range(1,1001):
		dm_days+=int(DM.daily_dm_intent(p,day,"STREAMER"))
		cup_days+=int(Special.wants_cup(day))
	assert(Special.DM_DAY_CHANCE==15)
	assert(dm_days>=110 and dm_days<=190 and cup_days>700 and cup_days<900)
	var chosen:=0
	var preferred_days:=0
	var rng:=RandomNumberGenerator.new()
	for day in range(1,11):
		c["day"]=day
		if not Special.wants_cup(day): continue
		preferred_days+=1
		rng.seed=day*7919
		var queue:=Aim._cup_candidates(c,rng,8,[],200,0,true)
		chosen+=int(Special.ID in queue)
		# Current AIM ranks are earned from zero. Give this isolated fixture
		# an explicitly above-cap earned rating, then restore its real state.
		var aim_state := Aim.state(c)
		var ratings: Dictionary = aim_state["npc_delta"]
		var had_rating := ratings.has(Special.ID)
		var prior_rating: Variant = ratings.get(Special.ID)
		if int(aim_state["rating_version"])>=Aim.RATING_VERSION:
			ratings[Special.ID]=1500
		assert(Aim.cup_rating(c,p)>1250)
		assert(not Special.ID in Aim._cup_candidates(c,rng,8,[],200,1250,true))
		if had_rating: ratings[Special.ID]=prior_rating
		else: ratings.erase(Special.ID)
		assert(not Special.ID in Aim._cup_candidates(c,rng,8,[Special.ID],200,0,true))
	assert(chosen>0 and chosen<=preferred_days)
	c["day"]=1
	print("PASS: AIM power +2.5, equal/special wins ",equal_wins,"/",special_wins,"; rare DM days ",dm_days,"/1000; evening intent ",cup_days,"/1000; actual candidate priority ",chosen,"/",preferred_days)
	var actual: Dictionary={"won":false,"our_score":8,"enemy_score":13,"rounds":[],"lobby":{"ours":[{"id":"you"}],"theirs":[p]}}
	actual["rounds"].resize(21)
	var inbox:=Rules.social(c)
	var sent:=false
	for seed in range(60):
		rng.seed=seed*7919
		if Rules.maybe_special_match_message(c,actual,{"impact":0.0},rng).is_empty(): continue
		sent=true
		break
	assert(sent)
	var messages:=Dialogue.thread_messages(inbox,Special.ID)
	assert(not messages.is_empty() and messages[0]["reply"]["ru"] in Special.MATCH_VOICE["ENEMY_WIN"][0])
	assert(Rules.maybe_special_match_message(c,actual,{"impact":0.0},rng).is_empty())
	inbox["muted"].append(Special.ID)
	c["day"]=10
	assert(Rules.maybe_special_match_message(c,actual,{"impact":0.0},rng).is_empty())
	inbox["muted"].erase(Special.ID)
	c["day"]=1
	print("PASS: actual post-match inbox, cooldown and mute")
	var before:Dictionary=p.duplicate(true)
	var old:=c.duplicate(true)
	old["faceit_players"].pop_back()
	var unchanged:Dictionary=old["faceit_players"][0].duplicate(true)
	World.ensure_world(old)
	assert(old["faceit_players"].size()==World.POPULATION and old["faceit_players"][0]==unchanged)
	var added:=World.profile(old,Special.ID)
	assert(int(added["elo"])==650 and int(added["matches"])==0)
	World.ensure_world(old)
	assert(old["faceit_players"].size()==World.POPULATION)
	# Real memory pipeline: defeat, victory, teammate, mute and duplicate entry.
	var social:=Rules.social(c)
	var result:Dictionary={"won":false,"our_score":8,"enemy_score":13,"map":"MIRAGE","lobby":{"ours":[{"id":"you","name":"ROOKIE"}],"theirs":[p,p]},"scoreboard":[],"rounds":[]}
	Memories.rivals(social,result,1,{})
	assert(result["rival_notes"].size()==1 and result["rival_notes"][0]["kind"]==Special.REMARK)
	assert(Special.remark("ru")=="Чета изи не почувствовал")
	assert(social["rivals"][Special.ID]["recent"].back()["remark"]==Special.REMARK)
	result["won"]=true
	result["our_score"]=13
	result["enemy_score"]=8
	Memories.rivals(social,result,2,{})
	assert(result["rival_notes"].is_empty())
	result["won"]=false
	result["our_score"]=8
	result["enemy_score"]=13
	social["muted"].append(Special.ID)
	Memories.rivals(social,result,3,{})
	assert(result["rival_notes"].is_empty())
	social["muted"].erase(Special.ID)
	result["lobby"]["ours"].append(p)
	result["lobby"]["theirs"]=[]
	Memories.rivals(social,result,4,{})
	assert(result["rival_notes"].is_empty())
	var saved:Dictionary=JSON.parse_string(JSON.stringify(before))
	saved["elo"]=987
	A.ensure(saved)
	assert(int(saved["elo"])==987 and is_equal_approx(float(saved["skill"]),50.0))
	var checkpoints: Dictionary={}
	for day in range(2,1097):
		A.sync_age(saved,day)
		A.train_npc(saved,"RIFLER",0.15*A.prospect_growth(saved,day))
		Special.daily_post(saved,day)
		var posts: Array=saved["arthas_feed"]["posts"]
		var count:=posts.size()
		Special.daily_post(saved,day)
		assert(posts.size()==count)
		if day in [181,361,541,721,811,1096]: checkpoints[day-1]=float(saved["skill"])
		assert(int(saved["elo"])==987 and int(saved["matches"])==int(before["matches"]))
		assert(is_equal_approx(float(saved["skill"]),A.overall(A.ensure(saved))))
		if day%90==0: saved=JSON.parse_string(JSON.stringify(saved))
	assert(is_equal_approx(float(checkpoints[540]),70.0))
	assert(is_equal_approx(float(checkpoints[720]),70.0))
	assert(float(checkpoints[810])<80.0 and float(checkpoints[1095])==70.0)
	assert(float(saved["development"]["peak_ovr"])==99.0)
	assert(saved["arthas_feed"]["posts"].size()==Special.ARC_POSTS.size())
	var probe: Dictionary={"day":1096,"faceit_players":[saved],"player_name":"QA"}
	var seeded_archive: Dictionary={}
	for index in range(45):
		var key: String="npc-match:qa:%d"%index
		seeded_archive[key]={"key":key,"source":"NPC_MATCH","category":"SCENE","day":1096,"order":index,"priority":3,"id":"npc_gen_%d"%index,"person":"QA","profile":true,"data":{"kills":40}}
	probe["personal_news"]={"archive":seeded_archive}
	News.capture(probe)
	var retained_archive: Dictionary=probe["personal_news"]["archive"]
	assert(retained_archive.has("npc-post:"+Special.ID+":1"),"NPC posts must survive the scene-match archive quota")
	assert(retained_archive.size()<=News.ARCHIVE_LIMIT+Special.POST_LIMIT)
	var rows:=News.collect(probe,"ALL",func(row):return row["source"]=="NPC_POST")
	assert(rows.size()==Special.ARC_POSTS.size())
	assert(News.collect(probe,"STREAMERS").size()==Special.ARC_POSTS.size())
	assert(rows[0]["data"]["kind"]=="AFTERMATH")
	var peak: Dictionary=rows.filter(func(row):return row["data"]["kind"]=="PEAK")[0]
	assert(float(peak["data"]["ovr"])==99.0 and News.toggle_saved(probe,peak))
	probe=JSON.parse_string(JSON.stringify(probe))
	assert(News.collect(probe,"SAVED")[0]["data"]["text_en"]==peak["data"]["text_en"])
	probe["faceit_social"]={"muted":[Special.ID]}
	assert(News.collect(probe,"ALL",func(row):return row["source"]=="NPC_POST").is_empty())
	# A legacy career which gets the character on day 1000 starts at debut,
	# not at the collapse. Match reactions are based on recorded results.
	var late: Dictionary=before.duplicate(true)
	late["special_npc_joined_day"]=1000
	late["development"].erase("arthas_arc_elapsed")
	late["development"].erase("attribute_caps")
	A.sync_age(late,1000)
	assert(float(late["skill"])==50.0 and Special.arc_elapsed(late,1000)==0)
	Special.daily_post(late,1000)
	late["history"]=[{"day":1035,"won":false},{"day":1035,"won":false},{"day":1035,"won":true}]
	Special.daily_post(late,1035)
	assert(late["arthas_feed"]["posts"].size()==2 and late["arthas_feed"]["posts"].back()["kind"]=="MATCH_REACTION")
	Special.daily_post(late,1036)
	assert(late["arthas_feed"]["posts"].size()==2)
	assert(Special.profile_status(saved,1096,"ru")=="Играю для себя")
	var old_elo:=int(saved["elo"])
	A.sync_age(saved,1097)
	assert(float(saved["skill"])<=70.0 and int(saved["elo"])==old_elo)
	print("PASS: EvilArthas exact 1095-day arc, peak, crash, saved posts, language, mute and Elo preservation ",checkpoints)
	quit()
