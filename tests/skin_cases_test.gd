extends SceneTree
const Market=preload("res://scripts/skin_market.gd")
const Cases=preload("res://scripts/skin_cases.gd")
const Catalog=preload("res://scripts/skin_catalog.gd")

func _initialize() -> void:
	var p := {"id":"npc_case_test","elo":2300}
	var c := {"day":1,"pro_career":{"balance":1000000},"faceit_players":[p]}
	Market.bootstrap(c,1)
	var s := Market.state(c)
	var stock: Dictionary=s["stock"].duplicate()
	var all := {}
	for index in range(3):
		assert(Cases.price(s,index)>0)
		for tier in range(5):
			var pool := Cases.pool(index,tier)
			assert(not pool.is_empty())
			for key in pool:
				assert(not all.has(key))
				all[key]=true
	assert(all.size()==Catalog.ITEMS.size()-1)
	var price := Cases.price(s,0)
	var cash := Market.wallet(c)
	var snapshot := JSON.stringify(c)
	assert(Cases.open_player(c,0,price+1).is_empty())
	assert(JSON.stringify(c)==snapshot)
	c["faceit_accounts"]={"active":"alt"}
	assert(Cases.open_player(c,0,price).is_empty())
	c["faceit_accounts"]={"active":"main"}
	for i in range(Cases.MAX_DAILY):
		var result := Cases.open_player(c,0,price)
		assert(not result.is_empty())
		cash-=price-int(result["payout"])
		assert(Market.wallet(c)==cash)
	assert(Cases.remaining(c)==0 and Cases.open_player(c,0,price).is_empty())
	assert(int(s["case_total"])==3 and int(s["case_player_total"])==3)
	var saved: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(Cases.remaining(saved)==0)
	assert(saved["skin_market"]["case_last"]["id"]==s["case_last"]["id"])
	c["day"]=2
	assert(Cases.remaining(c)==Cases.MAX_DAILY)
	var f := Market.finance(c,p)
	f["balance"]=1000000
	f["opening"]=1000000
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	for i in range(50):
		var result := Cases.open_npc(s,f,0,rng,2,p["id"])
		assert(not result.is_empty())
	assert(int(s["case_npc"])==50)
	assert(int(f["balance"])==int(f["opening"])+int(f["sold_skin"])-int(f["spent_skin"]))
	var counts := {}
	for key in s["own"]: counts[key]=int(counts.get(key,0))+1
	for key in f["ids"]: counts[key]=int(counts.get(key,0))+1
	for key in stock:
		assert(int(s["stock"][key])+int(counts.get(key,0))==int(stock[key])+int(s["case_minted"].get(key,0)))
	var total := 0
	for n in s["case_minted"].values(): total+=int(n)
	assert(total==int(s["case_total"]))
	assert(s["player_history"].size()==3)
	var draws := [0,0,0,0,0]
	for i in range(100000):
		var roll := Cases._roll(1,rng)
		draws[int(roll["tier"])]+=1
	for i in range(5): assert(absi(int(draws[i])-int(Cases.ODDS[i])*10)<maxi(100,int(Cases.ODDS[i])*2))
	_test_insolvent_exchange()
	print("PASS: skin cases pools, daily limits, settlement, duplicate handling, cash, new item accounting, reload and odds; draws=",draws)
	quit()

func _test_insolvent_exchange() -> void:
	var c := {"day":1,"pro_career":{"balance":1000000},"faceit_players":[]}
	Market.bootstrap(c,1)
	var s := Market.state(c)
	var rare := str(Cases.pool(2,4)[0])
	assert(Market.buy(c,rare))
	var cost := Cases.price(s,2)
	assert(Market.sell_price(rare,c)>cost)
	s["treasury"]=0
	var snapshot := JSON.stringify(c)
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	var before := rng.state
	assert(Cases._settle(s,s["own"],2,cost,rng,1,"you").is_empty())
	assert(rng.state==before and JSON.stringify(c)==snapshot)
	assert(Cases.open_player(c,2,cost).is_empty())
	assert(JSON.stringify(c)==snapshot)
	s["treasury"]=100000000
	c["pro_career"]["balance"]=cost-1
	snapshot=JSON.stringify(c)
	assert(Cases.open_player(c,2,cost).is_empty())
	assert(JSON.stringify(c)==snapshot)
