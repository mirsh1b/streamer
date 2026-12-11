extends SceneTree
const E = preload("res://scripts/identity_boost_evidence.gd")
const S = preload("res://scripts/identity_account_suspicion.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func match_card(c: Dictionary, history: Array, event: int, day: int, observer: String, role: String, rating: float) -> void:
	var board: Array=[]
	var stamps: Dictionary={}
	for i in range(10):
		var id: String="slot_%d"%i
		var uid: String="uid_%d"%i if i!=1 else "target"
		var name: String="Nick_%d"%i
		board.append({"id":id,"name":name,"team":int(i>=5),"role":role if i==1 else "RIFLER","rating":rating if i==1 else 1.0,"rating_model_version":2,"skill":99})
		stamps[id]={"account_uid":uid,"operator_id":observer if i==0 else "npc_%d"%i,"nick":name,"owner_id":"SECRET"}
	var key:=str(event)
	c["profile_match_archive"]["maps"][key]={"day":day,"map":"Mirage","scoreboard":board}
	c["profile_match_archive"]["identity_by_match"][key]=stamps
	history.append({"profile_match_id":key})

func _initialize() -> void:
	var c: Dictionary={"profile_match_archive":{"maps":{},"identity_by_match":{}}}
	var history: Array=[]
	for i in range(1,4): match_card(c,history,i,i,"you","ENTRY",1.0)
	check(E.report(c,"you","target",history,3)["state"]=="UNKNOWN","baseline alone not a suspicion")
	match_card(c,history,4,4,"you","AWP",1.7)
	check(E.report(c,"you","target",history,4)["state"]=="UNKNOWN","one changed encounter insufficient")
	match_card(c,history,5,4,"you","AWP",1.7)
	check(E.report(c,"you","target",history,4)["state"]=="UNKNOWN","same-day matches do not amplify")
	match_card(c,history,6,5,"you","AWP",1.7)
	check(E.report(c,"you","target",history,5)["state"]=="POSSIBLE","two independent days")
	match_card(c,history,7,6,"you","AWP",1.7)
	var before:=c.duplicate(true)
	var report:=E.report(c,"you","target",history,6)
	check(report["state"]=="SUSPICIOUS" and report["support"]==6 and not report["confirmed"],"repeated role and performance evidence")
	check(c==before,"read-only direct projection")
	check(E.report(c,"outsider","target",history,6)["state"]=="UNKNOWN","foreign history rejected")
	check(E.report(c,"you","other",history,6)["state"]=="UNKNOWN","different account isolated")
	check(not E.discuss(c,"you","friend","target",history,"talk:1",6,false),"noncontact cannot receive rumor")
	check(E.discuss(c,"you","friend","target",history,"talk:1",6,true),"private contact rumor")
	var received:=E.report(c,"friend","target",[],6)
	check(received["state"]=="HEARSAY" and received["support"]==0 and not received["confirmed"],"hearsay not proof")
	check(not E.discuss(c,"friend","other","target",[],"talk:2",6,true),"hearsay cannot originate rumor")
	check(not E.discuss(c,"you","friend","target",history,"talk:3",6,true),"repeat rumor rejected")
	check(E.report(c,"other","target",[],6)["state"]=="UNKNOWN","no global fan-out")
	check(E.report(JSON.parse_string(JSON.stringify(c)),"friend","target",[],6)==received,"JSON reload")
	for i in range(8,11): match_card(c,history,i,i-1,"you","ENTRY",1.0)
	check(E.report(c,"you","target",history,9)["state"]=="COUNTER_EVIDENCE","ordinary play weakens suspicion")
	check(E.report(c,"you","target",history,100)["state"]=="UNKNOWN","old evidence expires")
	var npc_history: Array=[]
	for i in range(11,17): match_card(c,npc_history,i,i-10,"npc_observer","ENTRY" if i<14 else "AWP",1.0 if i<14 else 1.7)
	check(E.report(c,"npc_observer","target",npc_history,6)["state"]=="SUSPICIOUS","same NPC policy")
	check(E.discuss(c,"npc_observer","you","target",npc_history,"talk:4",6,true),"NPC source uses actual encounter evidence")
	var scratch: Dictionary={}
	check(S.observe(scratch,"you","target","comm",10,"COMMUNICATION",true),"authenticated communication channel accepted")
	check(S.observe(scratch,"you","target","comm",10,"COMMUNICATION",false),"conflicting record retained")
	check(S.summary(scratch,"you","target",10)["ambiguous"]==1 and S.summary(scratch,"you","target",10)["support"]==0,"conflict excluded")
	check(S.summary({S.FIELD:{"you":{"target":[{},null,{"day":[]} ]}}},"you","target",10)["state"]=="UNKNOWN","malformed rows ignored")
	print("IDENTITY BOOST EVIDENCE: %d checks; %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
