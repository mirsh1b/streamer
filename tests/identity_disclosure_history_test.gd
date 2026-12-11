extends SceneTree
const H=preload("res://scripts/identity_disclosure_history.gd")
const K=preload("res://scripts/identity_knowledge.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)
func remember(c: Dictionary,viewer: String,subject: String,uid: String,day: int,source: String="disclosure") -> bool:
	return K.observe(c,viewer,subject,"account_link",uid,source,H.event_id(subject,uid),day)
func _initialize() -> void:
	var c: Dictionary={"day":12,"faceit_players":[{"id":"npc_secret","account_uid":"a"}]}
	check(H.comparison(c,"you","a","b")["shared"].is_empty(),"no roster inference")
	check(remember(c,"you","npc_1","a",2),"acknowledged first link")
	check(remember(c,"you","npc_1","b",5),"acknowledged second link")
	var view:=H.comparison(c,"you","a","b")
	check(view=={"first_days":[2],"second_days":[5],"shared":[{"first_day":2,"second_day":5}]},"same historical discloser")
	check(H.comparison(c,"npc_9","a","b")["shared"].is_empty(),"observer-local isolation")
	check(remember(c,"npc_9","npc_1","a",2) and remember(c,"npc_9","npc_1","b",5),"NPC acknowledgement fixture")
	check(H.comparison(c,"npc_9","a","b")==view,"NPC same projection")
	check(H.comparison(c,"you","a","a")["shared"].is_empty(),"same account not a pair")
	check(H.comparison(c,"you","a")["first_days"]==[2],"single account history")
	check(H.comparison(c,"you","b","a")["shared"]==[{"first_day":5,"second_day":2}],"reverse comparison")
	remember(c,"you","npc_2","a",8)
	remember(c,"you","npc_3","b",9)
	check(H.comparison(c,"you","a","b")=={"first_days":[2,8],"second_days":[5,9],"shared":[{"first_day":2,"second_day":5}]},"separate historical holders not merged")
	remember(c,"you","npc_4","a",13)
	remember(c,"you","npc_4","b",13)
	check(H.comparison(c,"you","a","b")["shared"].size()==1,"future not visible")
	remember(c,"you","npc_5","a",6,"public")
	remember(c,"you","npc_5","b",6,"direct")
	check(H.comparison(c,"you","a","b")["first_days"]==[2,8],"non-disclosure source rejected")
	K.observe(c,"you","npc_6","account_link","a","disclosure","legacy:unverified",6)
	check(H.comparison(c,"you","a","b")["first_days"]==[2,8],"legacy key not trusted")
	remember(c,"you","you","a",4)
	check(H.comparison(c,"you","a")["first_days"]==[2,8],"self disclosure excluded")
	c[K.FIELD]["you"]["_ranked_encounters"]=["1","2"]
	c[K.FIELD]["you"]["npc_alt_1_2"]={"account_link":{H.event_id("npc_alt_1_2","a"):{"value":"a","day":2,"source":"disclosure"}}}
	check(H.comparison(c,"you","a")["first_days"]==[2,8],"reserved and alias keys ignored")
	var before:=c.duplicate(true)
	var p:=H.comparison(c,"you","a","b")
	check(not JSON.stringify(p).contains("npc_") and not p.has("owner"),"no subject or owner identifiers returned")
	p["shared"][0]["first_day"]=99
	check(c==before,"read-only detached projection")
	var saved: Dictionary=JSON.parse_string(JSON.stringify(c))
	check(H.comparison(saved,"you","a","b")==H.comparison(c,"you","a","b"),"JSON round trip")
	c[K.FIELD]["you"]["npc_1"]["account_link"][H.event_id("npc_1","a")]["day"]=2.5
	check(H.comparison(c,"you","a","b")["shared"].is_empty(),"fractional day rejected")
	check(H.comparison({"day":12,K.FIELD:{"you":null}},"you","a","b")["first_days"].is_empty(),"malformed root safe")
	print("Identity disclosure history: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
