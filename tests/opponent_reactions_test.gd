extends SceneTree
const Data=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const Rules=preload("res://scripts/faceit_rules.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Dialogue=preload("res://scripts/social_dialogue.gd")
const Reactions=preload("res://scripts/opponent_reactions.gd")
const Aim=preload("res://scripts/aim_hub.gd")
func _initialize() -> void:
	for lang in ["ru","en"]:
		var unique := {}
		for kind in ["PARTY","DUEL","MESSAGE"]:
			for i in range(Reactions.VARIANTS):
				var line := Reactions.render(kind,i,lang)
				assert(not unique.has(line),"Duplicate text")
				unique[line]=true
		assert(unique.size()==4608)
		print("PASS ",lang," 4608 unique opponent messages")
	var c:=Data.fresh_career()
	World.ensure_world(c)
	var id: String="npc_0090"
	Accounts.owner(c,id)["elo"]=650
	var s:=Rules.social(c)
	var board: Array=[{"id":"you","kills":29,"deaths":10,"rating":1.8},{"id":id,"kills":10,"deaths":18}]
	var rounds: Array=[]
	for i in range(24): rounds.append({"events":[{"type":"kill","actor":0,"target":1}]})
	var result: Dictionary={"scoreboard":board,"rounds":rounds,"player_rating":1.8,"won":true,"lobby":{"ours":[{"id":"you","elo":650}],"theirs":[{"id":id,"elo":650}]}}
	var impression:=Rules.match_impression(c,result)
	var rng:=RandomNumberGenerator.new()
	var found_party:=false
	var found_duel:=false
	for day in range(1,35):
		c["day"]=day
		for minute in range(480,1440,60):
			c["calendar"]={"minute":minute}
			if Rules.presence(c,id)!="ONLINE": continue
			var state:=Rules.social(c)
			state["opponent_contact_until"].erase(id)
			state["invite_cooldown"].erase(id)
			state["invites"].clear()
			state["duel_offers"].clear()
			state["social_offer_count"]=0
			for i in range(60):
				rng.seed=("%d/%d/%d/opponent-test"%[i,day,minute]).hash()
				var offer:=Rules.maybe_opponent_reaction(c,result,impression,rng)
				if offer.is_empty(): continue
				assert(Dialogue.thread_messages(state,id)[0].has("reply"))
				if offer["type"]=="PARTY":
					assert(not Rules.is_friend(c,id))
					assert(Rules.consume_invite(c,id,true,true))
					assert(Rules.validate_party(c,[id]).is_empty())
					state["requeue_until"].erase(id)
					found_party=true
				elif offer["type"]=="DUEL":
					assert(Rules.duel_offer_reason(c,id).is_empty())
					var old:=int(Aim.state(c)["elo"])
					var faceit:=int(c["elo"])
					var npc_rating:=Aim.rating(c,Accounts.owner(c,id))
					var npc_played:=int(Aim.state(c)["npc_stats"].get(id,{}).get("played",0))
					var duel:=Aim.play_challenge(c,id,12345)
					assert(not duel.is_empty() and bool(duel["friendly_challenge"]))
					assert(int(Aim.state(c)["elo"])==old and int(c["elo"])==faceit and not state["duel_offers"].has(id))
					var npc_stats: Dictionary=Aim.state(c)["npc_stats"][id]
					assert(int(npc_stats["played"])==npc_played+1 and not bool(npc_stats["recent"][0]["ranked"]))
					assert(Aim.rating(c,Accounts.owner(c,id))==npc_rating)
					assert(Aim.play_challenge(c,id,12345).is_empty())
					found_duel=true
				break
			if found_party and found_duel: break
		if found_party and found_duel: break
	assert(found_party and found_duel,"Both real offer paths must be reachable")
	var weak:=result.duplicate(true)
	weak["scoreboard"][0]["kills"]=10
	weak["player_rating"]=0.8
	assert(Reactions.standout(weak).is_empty())
	assert(Rules.maybe_opponent_reaction(c,weak,impression,rng).is_empty())
	s=Rules.social(c)
	s["duel_offers"][id]={"expires":int(c["day"])+2,"mode":"RIFLE"}
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(Rules.social(restored)["duel_offers"].has(id))
	Rules.set_restriction(restored,id,"blocked",true)
	assert(not Rules.social(restored)["duel_offers"].has(id))
	var restored_state := Rules.social(c)
	restored_state["duel_offers"][id]={"expires":int(c["day"])+1,"mode":"RIFLE"}
	c["day"]+=1
	assert(not Rules.social(c)["duel_offers"].has(id))
	print("PASS opponent party, real unranked duel, no repeat reward, weak match gate, persistent invitations, block")
	quit()
