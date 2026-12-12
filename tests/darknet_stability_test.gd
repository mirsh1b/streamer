extends SceneTree
const Ledger=preload("res://scripts/darknet_order_ledger.gd")
const Terms=preload("res://scripts/darknet_service_terms.gd")
var checks:=0
var failures:=0

func check(ok: bool,caption: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+caption)

func _initialize() -> void:
	var s: Dictionary={"posted":{},"posted_clients":{},"posted_uids":{}}
	var wallet: Dictionary={"balance":200}
	var order: Dictionary={"id":"job_1","client":"npc_1","uid":"account_1","escrow":20,"reserved":true}
	check(Ledger.reserve(s,wallet,order),"reserve")
	check(wallet["balance"]==180,"debit once")
	check(not Ledger.reserve(s,wallet,order),"duplicate reserve")
	s=JSON.parse_string(JSON.stringify(s))
	check(Ledger.posted_valid(s,"job_1"),"JSON reload")
	s["posted_clients"].clear()
	s["posted_uids"].clear()
	check(Ledger.posted_valid(s,"job_1"),"legacy missing indexes")
	var other:=order.duplicate(true)
	other["id"]="job_2"
	check(not Ledger.reserve(s,wallet,other),"duplicate without indexes")
	s["posted"]["job_2"]=other
	check(not Ledger.posted_valid(s,"job_1"),"conflicting legacy posting")
	check(Ledger.refund(s,wallet,"job_1").is_empty(),"no conflicting refund")
	check(wallet["balance"]==180 and s["posted"].size()==2,"preserve disputed records and cash")
	s["posted"].erase("job_2")
	s["posted_clients"]["npc_1"]="wrong"
	check(not Ledger.posted_valid(s,"job_1"),"wrong reverse index")
	check(not Ledger.resize(s,wallet,"job_1",660,20,25,100),"no conflicting reprice")
	s["posted_clients"].clear()
	s["posted"]["job_1"]["escrow"]=-20
	check(Ledger.refund(s,wallet,"job_1").is_empty(),"negative escrow rejected")
	s["posted"]["job_1"]["escrow"]=20.5
	check(not Ledger.posted_valid(s,"job_1"),"fractional escrow rejected")
	s["posted"]["job_1"]["escrow"]=20.0
	var funded: Dictionary=s["posted"]["job_1"]
	funded["reserved"]=false
	check(Ledger.refund(s,wallet,"job_1").is_empty(),"unfunded record cannot refund")
	funded.erase("reserved")
	check(Ledger.consume(s,"job_1").is_empty(),"missing funding marker cannot become loan")
	funded["reserved"]=true
	funded["price"]=40
	check(not Ledger.posted_valid(s,"job_1"),"price escrow mismatch")
	check(Ledger.refund(s,wallet,"job_1").is_empty(),"mismatched quote cannot refund")
	funded["price"]=20.0
	s["posted_uids"]["foreign_account"]="job_1"
	check(not Ledger.posted_valid(s,"job_1"),"conflicting reverse alias")
	s["posted_uids"].clear()
	check(wallet["balance"]==180 and s["posted"].has("job_1"),"disputed funding unchanged")
	check(not Ledger.refund(s,wallet,"job_1").is_empty(),"valid legacy refund")
	check(Ledger.refund(s,wallet,"job_1").is_empty() and wallet["balance"]==200,"refund once")
	var job: Dictionary={"id":"job_1","uid":"account_1","client":"npc_1","slot":"alt_1","accepted":5,"deadline":20,"start":650,"target":750,"escrow":20}
	var key:=Ledger.settlement_key(job,"you")
	check(not key.is_empty(),"legacy contract key")
	var closed:=job.duplicate(true)
	closed["closed"]=6
	var book: Dictionary={"history":[closed]}
	check(Ledger.already_settled(book,job,"you"),"legacy completion evidence")
	Ledger.mark_settled(book,job,"you")
	book["history"].clear()
	book=JSON.parse_string(JSON.stringify(book))
	job=JSON.parse_string(JSON.stringify(job))
	check(Ledger.settlement_key(job,"you")==key,"stable numeric key on reload")
	check(Ledger.already_settled(book,job,"you"),"receipt survives history pruning")
	job["accepted"]=5.5
	check(Ledger.already_settled({},job,"you"),"invalid settlement key blocks payout")
	job["accepted"]=5
	check(not Terms.record(job,"old",20,670,4,3),"precontract match rejected")
	check(Terms.record(job,"m1",20,670,5,3),"current match recorded")
	job=JSON.parse_string(JSON.stringify(job))
	check(not Terms.record(job,"m1",20,690,6,3),"duplicate match after reload")
	check(job["completed_maps"]==1 and job["net_match_delta"]==20,"no duplicate progress")
	job["settled_matches"]={}
	check(not Terms.record(job,"m2",20,690,6,3),"malformed receipt list retained")
	var stamped: Dictionary={"lobby":{"_identity_at_start":{"you":{"account_uid":"account_1","slot":"alt_1","operator_id":"you","owner_id":"npc_1"}}}}
	check(Ledger.match_belongs_to_loan(stamped,job,"you"),"correct immutable match attribution")
	stamped["lobby"]["_identity_at_start"]["you"]["owner_id"]="npc_2"
	check(not Ledger.match_belongs_to_loan(stamped,job,"you"),"wrong original owner rejected")
	var c: Dictionary={"faceit_accounts":{"own":{"alt_1":{"account_uid":"account_1"}},"npc":{}},"faceit_players":[{"id":"npc_1","faceit_no_account":true,"faceit_account_uid":"account_1"}]}
	check(Ledger.unique_live_uid(c,"account_1","you","alt_1"),"unique borrowed UID")
	c["faceit_players"][0]["faceit_no_account"]=false
	check(not Ledger.unique_live_uid(c,"account_1","you","alt_1"),"duplicate live UID rejected")
	var a: Dictionary={"active":job,"npc_active":{}}
	check(Ledger.unique_loan(a,job,"you"),"unique loan")
	a["npc_active"]["npc_3"]={"client":"npc_1","uid":"account_2"}
	check(not Ledger.unique_loan(a,job,"you"),"conflicting loan")
	print("DARKNET STABILITY: %d/%d checks passed"%[checks-failures,checks])
	quit(0 if failures==0 else 1)
