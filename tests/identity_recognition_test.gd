extends SceneTree
const Recognition=preload("res://scripts/identity_recognition.gd")
var checks:=0
var failures:=0

func check(condition: bool, label: String) -> void:
	checks+=1
	if not condition:
		failures+=1
		printerr("FAIL: "+label)

func _initialize() -> void:
	var observations: Array=[]
	var hero:=Recognition.clue("you","uid_b","uid_a","match:1",2,"MATCH_STYLE","SUPPORT")
	var npc:=Recognition.clue("npc_7","uid_a","uid_b","match:1",2,"MATCH_STYLE","SUPPORT")
	check(hero["first"]=="uid_a" and hero["second"]=="uid_b","canonical account pair")
	check(Recognition.record(observations,hero),"first observation")
	check(not Recognition.record(observations,hero),"exact duplicate")
	check(not Recognition.record(observations,Recognition.clue("you","uid_a","uid_b","match:1",2,"MATCH_STYLE","SUPPORT")),"reverse pair duplicate")
	check(Recognition.summary(observations,"npc_7","uid_a","uid_b",2)["state"]=="UNKNOWN","observer isolation")
	check(Recognition.record(observations,npc),"NPC same recording path")
	var view:=Recognition.summary(observations,"you","uid_a","uid_b",2)
	check(view==Recognition.summary(observations,"npc_7","uid_b","uid_a",2),"human NPC parity")
	check(view["support"]==1 and view["state"]=="POSSIBLE" and not view["confirmed"],"no confirmation from observation")
	check(Recognition.summary(observations,"you","uid_a","uid_b",1)["state"]=="UNKNOWN","no future knowledge")
	check(Recognition.summary(observations,"you","uid_a","uid_c",2)["state"]=="UNKNOWN","unrelated account pair")
	check(Recognition.clue("you","uid_a","uid_a","match:2",3,"MATCH_STYLE","SUPPORT").is_empty(),"self pair invalid")
	check(Recognition.clue("you","uid_a","uid_c","match:2",3,"OWNER_LOOKUP","SUPPORT").is_empty(),"hidden source rejected")
	check(Recognition.clue("you","uid_a","uid_c","match:2",3,"MATCH_STYLE","CONFIRMED").is_empty(),"confirmation rejected")
	check(Recognition.clue("you","uid_a","uid_c","match:2",0,"MATCH_STYLE","SUPPORT").is_empty(),"invalid day")
	check(not Recognition.record(observations,{"day":"2"}),"malformed event")
	var public_clue:=Recognition.clue("you","uid_a","uid_b","public:1",3,"PUBLIC_HISTORY","SUPPORT")
	public_clue["owner"]="secret_owner"
	public_clue["skill"]=99
	check(Recognition.record(observations,public_clue),"public evidence")
	check(not observations.back().has("owner") and not observations.back().has("skill"),"no private payload persisted")
	view=Recognition.summary(observations,"you","uid_b","uid_a",3)
	check(view["support"]==2 and view["sources"].size()==2 and not view["confirmed"],"multiple sources still uncertain")
	check(Recognition.record(observations,Recognition.clue("you","uid_a","uid_b","contact:1",3,"MUTUAL_CONTACT","COUNTER")),"counter evidence")
	view=Recognition.summary(observations,"you","uid_a","uid_b",3)
	check(view["state"]=="MIXED" and view["counter"]==1,"mixed evidence preserved")
	check(Recognition.record(observations,Recognition.clue("you","uid_a","uid_b","match:1",2,"MATCH_STYLE","COUNTER")),"conflicting event retained")
	view=Recognition.summary(observations,"you","uid_a","uid_b",3)
	check(view["ambiguous"]==1 and view["support"]==1 and view["counter"]==1,"ambiguous event excluded")
	check(Recognition.summary(observations,"npc_7","uid_a","uid_b",3)["support"]==1,"conflict local to observer")
	var before:=observations.duplicate(true)
	var roundtrip: Array=JSON.parse_string(JSON.stringify(observations))
	check(view==Recognition.summary(roundtrip,"you","uid_b","uid_a",3),"JSON round trip")
	check(not Recognition.record(roundtrip,hero),"JSON replay duplicate")
	check(observations==before,"read-only projection")
	var damaged: Array=observations.duplicate(true)
	damaged.append(null)
	damaged.append({"observer":"you","first":"uid_a","second":"uid_b","event":"bad","day":2.5,"source":"MATCH_STYLE","direction":"SUPPORT"})
	check(view==Recognition.summary(damaged,"you","uid_a","uid_b",3),"malformed rows ignored")
	damaged.reverse()
	check(view==Recognition.summary(damaged,"you","uid_a","uid_b",3),"order independent")
	print("Identity recognition: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
