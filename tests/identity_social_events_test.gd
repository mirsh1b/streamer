extends SceneTree
const E=preload("res://scripts/identity_social_events.gd")
const K=preload("res://scripts/identity_knowledge.gd")
const Memory=preload("res://scripts/identity_encounter_memory.gd")
var checks:=0
var failures:=0
func ck(label: String,ok: bool) -> void:
	checks+=1
	if ok: print("PASS ",label)
	else:
		failures+=1
		printerr("FAIL ",label)
func pair(reader: String,peer: String,serial: int=2,origin_reader: bool=false,name: String="Sender") -> Array:
	var ru:=E.Identity.uid_for(reader)
	var pu:=E.Identity.uid_for(peer)
	var out: Dictionary={"id":reader,"source":"PLAYER","author_link_uid":pu,"recipient_link_uid":ru,"author_name":name,"recipient_name":"Reader","origin_uid":ru if origin_reader else pu,"origin_serial":serial,"serial":serial+10 if origin_reader else serial,"minute":1439,"topic":"AIM","text":"Hello","delivery":"READ"}
	var incoming:=out.duplicate(true)
	incoming["id"]=peer
	incoming["source"]="DIRECT"
	incoming["serial"]=serial if origin_reader else serial+20
	incoming.erase("delivery")
	return [incoming,out]
func _initialize() -> void:
	var c: Dictionary={}
	var p:=pair("you","npc_1")
	p[1]["delivery"]="UNREAD"
	ck("queued message gives no knowledge",not E.remember_read(c,"you","npc_1",p[0],p[1],1440) and c.is_empty())
	p[1]["delivery"]="READ"
	ck("actual read",E.remember_read(c,"you","npc_1",p[0],p[1],1440))
	var facts:=K.evidence(c,"you","npc_1","link_name")
	ck("frozen name and actual read day",facts=={"link-dm:link:npc_1:2":{"value":"Sender","source":"direct","day":2}})
	ck("no reverse inference",K.evidence(c,"npc_1","you","link_name").is_empty())
	ck("no third party or account link",K.evidence(c,"npc_2","npc_1","link_name").is_empty() and K.evidence(c,"you","npc_1","account_link").is_empty())
	var saved:=c.duplicate(true)
	ck("duplicate receipt no mutation",E.remember_read(c,"you","npc_1",p[0],p[1],1441) and c==saved)
	var later:=pair("you","npc_1",3)
	ck("repeat same name no growth",E.remember_read(c,"you","npc_1",later[0],later[1],1441) and c==saved)
	var renamed:=pair("you","npc_1",4,false,"New name")
	ck("changed name is separate historical fact",E.remember_read(c,"you","npc_1",renamed[0],renamed[1],1441) and K.evidence(c,"you","npc_1","link_name").size()==2)
	var conflict:=pair("you","npc_1",2,false,"Fake name")
	ck("origin conflict rejected",not E.remember_read(c,"you","npc_1",conflict[0],conflict[1],1441))
	var npc:=pair("npc_2","npc_1",5)
	ck("NPC reads NPC",E.remember_read(c,"npc_2","npc_1",npc[0],npc[1],1441))
	var human:=pair("npc_1","you",6)
	ck("NPC reads human",E.remember_read(c,"npc_1","you",human[0],human[1],1441))
	var generated:=pair("you","npc_3",7,true)
	for row in generated:
		row.erase("text")
		row["reply"]={"ru":"Привет","en":"Hi"}
	ck("reply originated in reader inbox",E.remember_read(c,"you","npc_3",generated[0],generated[1],1441))
	ck("wrong reader",E.paired("npc_4","npc_3",generated[0],generated[1],1441).is_empty())
	ck("future event",E.paired("you","npc_1",p[0],p[1],1438).is_empty())
	var bad: Dictionary=p[0].duplicate(true); bad["text"]="different"
	ck("different mirrored content",E.paired("you","npc_1",bad,p[1],1441).is_empty())
	bad=p[0].duplicate(true); bad["origin_serial"]=2.5
	ck("fractional origin",E.paired("you","npc_1",bad,p[1],1441).is_empty())
	bad=p[1].duplicate(true); bad["serial"]=99
	ck("origin local serial mismatch",E.paired("you","npc_1",p[0],bad,1441).is_empty())
	bad=p[0].duplicate(true); bad.erase("author_link_uid")
	ck("unstamped legacy rejected",E.paired("you","npc_1",bad,p[1],1441).is_empty())
	ck("alias rejected",E.paired("you","npc_alt_1",p[0],p[1],1441).is_empty())
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	var copies: Array=JSON.parse_string(JSON.stringify(generated))
	var before:=restored.duplicate(true)
	ck("JSON replay exact and idempotent",E.remember_read(restored,"you","npc_3",copies[0],copies[1],1442) and restored==before)
	var actual: Dictionary={}
	var delivery:=pair("you","npc_5",9)
	delivery[1]["delivery"]="UNREAD"
	var feed_copy: Dictionary=delivery[1].duplicate(true)
	ck("real receipt updates both detached copies",E.mark_receipts(actual,"you","npc_5",[delivery[0]],[delivery[1]],[feed_copy],1440)==1 and delivery[1]["delivery"]=="READ" and feed_copy["delivery"]=="READ")
	ck("receipt writes private memory",K.evidence(actual,"you","npc_5","link_name").size()==1)
	ck("reopening same thread is idempotent",E.mark_receipts(actual,"you","npc_5",[delivery[0]],[delivery[1]],[feed_copy],1441)==0 and K.evidence(actual,"you","npc_5","link_name").size()==1)
	var blocked:=pair("you","npc_6",10)
	blocked[1]["delivery"]="UNREAD"
	var fake_feed: Dictionary=blocked[1].duplicate(true)
	fake_feed["text"]="wrong"
	ck("conflicting feed does not grant receipt",E.mark_receipts(actual,"you","npc_6",[blocked[0]],[blocked[1]],[fake_feed],1440)==0 and blocked[1]["delivery"]=="UNREAD" and K.evidence(actual,"you","npc_6","link_name").is_empty())
	var fake_incoming: Dictionary=blocked[0].duplicate(true)
	fake_incoming["author_name"]="Wrong"
	ck("conflicting incoming rows rejected",E.mark_receipts(actual,"you","npc_6",[blocked[0],fake_incoming],[blocked[1]],[],1440)==0 and blocked[1]["delivery"]=="UNREAD")
	ck("missing mirror does not invent evidence",E.mark_receipts(actual,"you","npc_6",[blocked[0]],[],[],1440)==0 and K.evidence(actual,"you","npc_6","link_name").is_empty())
	ck("retained feed mirror sufficient",E.mark_receipts(actual,"you","npc_6",[blocked[0]],[],[blocked[1]],1440)==1 and K.evidence(actual,"you","npc_6","link_name").size()==1)
	var familiar_local: Dictionary={}
	var familiar_ledger: Dictionary={}
	var familiar_accounts: Dictionary={}
	for i in range(20):
		var uid: String="familiar_%d"%i
		familiar_ledger[uid]=[{"day":1,"map":"MIRAGE","role":"AWP","rating":1.1,"rating_model_version":1,"kills":20,"headshots":10}]
		familiar_accounts[uid]={"team":0,"rating":1.2,"rating_model_version":1,"kills":20,"headshots":10,"role":"AWP"}
	familiar_local[Memory.FAMILIAR_BRANCH]=familiar_ledger
	Memory._compare_encounters({}, "observer", "1000", [], 1000, {}, familiar_local, {"accounts":familiar_accounts,"own_team":0,"map":"MIRAGE"}, {})
	var familiar_saved: Dictionary=familiar_local[Memory.FAMILIAR_BRANCH]
	ck("lifetime familiarity retains old days and more than 16 peers",familiar_saved.size()==20 and familiar_saved["familiar_0"]["days"].has("1") and familiar_saved["familiar_0"]["days"].has("1000") and familiar_saved["familiar_0"]["events"].has("1000"))
	var first_local: Dictionary={}
	Memory._compare_encounters({}, "observer_first", "1001", [], 1001, {}, first_local, {"accounts":{"first_peer":{"team":0,"rating":1.1,"rating_model_version":1,"kills":20,"headshots":10,"role":"AWP"}},"own_team":0,"map":"MIRAGE"}, {})
	ck("first encounter is remembered immediately",first_local[Memory.FAMILIAR_BRANCH]["first_peer"]["events"].has("1001"))
	var reply_local: Dictionary={}
	var reply_ledger: Dictionary={}
	var reply_accounts: Dictionary={}
	for i in range(40):
		var uid: String="reply_%d"%i
		reply_ledger[uid]=[{"day":1,"event":"event_old","kind":"COOPERATIVE"}]
		reply_accounts[uid]={"responses":["FOCUS"]}
	reply_local[Memory.REPLY_BRANCH]=reply_ledger
	Memory._remember_replies({},reply_local,"observer","1000",1000,{"accounts":reply_accounts})
	var replies_saved: Dictionary=reply_local[Memory.REPLY_BRANCH]
	ck("lifetime reply memory retains old days and more than 32 peers",replies_saved.size()==40 and replies_saved["reply_0"]["days"].has("1") and replies_saved["reply_0"]["days"].has("1000") and replies_saved["reply_0"]["events"].has("1000"))
	Memory._remember_replies({},reply_local,"observer","1001",1000,{"accounts":{"reply_0":{"responses":["RUDE"]}}})
	ck("same-day replies are all remembered without double-counting the day",replies_saved["reply_0"]["events"].has("1001") and replies_saved["reply_0"]["days"].size()==2)
	print("RESULT ",checks-failures,"/",checks)
	quit(1 if failures else 0)
