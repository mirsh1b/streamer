extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Network = preload("res://scripts/career_network.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const D = preload("res://scripts/social_dialogue.gd")
const Mail = preload("res://scripts/player_mail.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	c["day"]=100
	c["elo"]=1000
	c["calendar"]={"minute":1080}
	var a := {"id":"npc_9001","name":"OldFriend","elo":1050,"skill":45.0,"career_life":{"club":"","relations":{"npc_9002":5,"npc_9003":5}}}
	var b := {"id":"npc_9002","name":"Mutual","elo":1100,"skill":45.0,"career_life":{"club":"","relations":{"npc_9001":5}}}
	var stranger := {"id":"npc_9003","name":"NotMutual","elo":1100,"skill":45.0,"career_life":{"club":"","relations":{}}}
	c["faceit_players"]=[a,b,stranger]
	a["npc_category"]="GRINDER"
	b["npc_category"]="GRINDER"
	var s := Rules.social(c)
	s["friends"]=[a["id"]]
	s["friend_links"][a["id"]]={"day":1,"matches_at_start":0,"contact_days":15,"earned_level":4}
	D.bond(s,str(a["id"]))["trust"]=90
	assert(Network.sponsor_ready(c,s,str(a["id"])))
	assert(Network.contacts(c,s,str(a["id"]))==[b["id"]])
	assert(not Network.introduce(c,s,str(a["id"]),str(stranger["id"])))
	assert(Network.introduce(c,s,str(a["id"]),str(b["id"])))
	assert(not b["id"] in s["friends"])
	assert(not Network.introduce(c,s,str(a["id"]),str(b["id"])))
	var letter: Dictionary=Mail.state(c)["messages"][0]
	assert(letter["kind"]=="INTRO" and not Mail.opportunity(c,letter).is_empty())
	assert(Rules.respond_friend(c,str(b["id"]),true))
	Mail.sync(c)
	assert(letter["status"]=="ACCEPTED" and b["id"] in s["friends"])
	assert(Network.create_mix(c,s,str(a["id"]),str(b["id"])))
	assert(not Network.create_mix(c,s,str(a["id"]),str(b["id"])))
	var invite: Dictionary=Network.state(c)["mix"]
	var mix_mail: Dictionary=Mail.state(c)["messages"][0]
	assert(mix_mail["kind"]=="MIX" and not Mail.opportunity(c,mix_mail).is_empty())
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(Network.state(restored)["mix"]["key"]==invite["key"])
	assert(not Mail.opportunity(restored,Mail.find(restored,int(mix_mail["id"]))).is_empty())
	var rs := Rules.social(restored)
	rs["friends"].erase(b["id"])
	var accepted: Array = []
	for day in range(100,103):
		restored["day"]=day
		for minute in range(0,1440,60):
			restored["calendar"]["minute"]=minute
			if Network.mix_reason(restored,Network.state(restored)["mix"]).is_empty():
				var guest_before: Dictionary=rs["requeue_until"].duplicate(true)
				assert(Network.mix_reason(restored,Network.state(restored)["mix"]).is_empty())
				assert(rs["requeue_until"]==guest_before,"Preview changed guest permissions")
				accepted=Network.accept_mix(restored,Network.state(restored)["mix"])
				break
		if not accepted.is_empty():
			break
	assert(accepted==[a["id"],b["id"]],"No valid mix session found")
	assert(not b["id"] in rs["friends"],"A mix must not grant automatic friendship")
	assert(Rules.queue_party_reason(restored,accepted).is_empty())
	assert(Network.accept_mix(restored,Network.state(restored)["mix"]).is_empty())
	Mail.sync(restored)
	assert(Mail.find(restored,int(mix_mail["id"]))["status"]=="ACCEPTED")
	# A busy or strained sponsor cannot be forced into the party.
	D.bond(s,str(a["id"]))["tension"]=80
	var before: Dictionary=s["requeue_until"].duplicate(true)
	assert(Network.accept_mix(c,invite).is_empty())
	assert(s["requeue_until"]==before)
	D.bond(s,str(a["id"]))["tension"]=0
	c["day"]=103
	assert(Network.accept_mix(c,invite).is_empty())
	Mail.sync(c)
	assert(mix_mail["status"]=="EXPIRED")
	var alt := c.duplicate(true)
	# Registration now has a real fee. Prove an unfunded request fails without a debit,
	# then fund this isolated fixture and verify the actual paid account creation.
	alt["pro_career"]["balance"]=0
	assert(not Accounts.create(alt,"ALT_NETWORK_TEST"),"Unfunded registration must fail")
	assert(int(alt["pro_career"]["balance"])==0)
	alt["pro_career"]["balance"]=Accounts.REGISTRATION_FEE
	assert(Accounts.create(alt,"ALT_NETWORK_TEST"),"Funded registration must succeed")
	assert(int(alt["pro_career"]["balance"])==0,"Registration must debit exactly the fee")
	assert(not Network.introduce(alt,Rules.social(alt),str(a["id"]),str(b["id"])))
	assert(Network.mix_reason(alt,invite)=="MAIN ACCOUNT REQUIRED")
	var report := {"score":57.0,"minimum":60.0,"samples":10,"factors":{"FORM":70.0}}
	assert(Network.referral_ready(report,10,50.0,0,65.0))
	assert(not Network.referral_ready(report,2,50.0,0,65.0))
	assert(not Network.referral_ready(report,10,30.0,0,65.0))
	assert(not Network.referral_ready(report,10,50.0,0,20.0))
	assert(not Network.referral_ready(report,10,50.0,2,65.0))
	report["score"]=50.0
	assert(not Network.referral_ready(report,10,50.0,0,65.0))
	# Daily event roll is stable and cannot be farmed by reopening pages.
	Network.state(c)["next_day"]=999
	Network.tick(c)
	var snapshot := JSON.stringify(Network.state(c))
	for i in range(50):
		Network.tick(c)
	assert(JSON.stringify(Network.state(c))==snapshot)
	print("PASS: real mutual-contact introductions, persistent mix offers, expiry, consent, scouting floors and stable daily network roll")
	quit()
