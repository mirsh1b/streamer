extends SceneTree
const Data = preload("res://scripts/darknet_preview.gd")
const Trade = preload("res://scripts/darknet_trade.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
var saved: Dictionary={}
func _persist(c: Dictionary) -> bool:
	saved=JSON.parse_string(JSON.stringify(c))
	return true
func _reject(_c: Dictionary) -> bool:
	return false
func _initialize() -> void:
	var c := {"player_name":"QA","day":21,"elo":2350,"matches":20,"pro_career":{"balance":200},"faceit_players":[{"id":"npc_0995","name":"Secret","elo":2500,"matches":100,"history":[{"id":"npc_0995","name":"Secret","news_match":{"name":"Secret"},"kills":20,"deaths":10,"won":true,"damage":1800,"rounds":20}]}],"faceit_account_economy":{"intentions":{"npc_0995":{"kind":"SELL","account_id":"npc_0995"}}}}
	Accounts.state(c)
	var owned := Data.own_accounts(c)
	assert(owned.size()==1 and int(owned[0]["elo"])==2350)
	assert(Trade.publish(c,"npc_0995",Trade.slot_uid(c,"npc_0995","npc_0995"),1000,21))
	var offers := Data.offers(c)
	assert(offers.size()==1 and offers[0]["seller"]!= "Secret")
	assert(not JSON.stringify(offers).contains("npc_0995") and not JSON.stringify(offers).contains("Secret"))
	assert(Data.metrics(offers[0]["history"])["kd"]=="2.00")
	assert(Data.metrics(offers[0]["history"])["adr"]=="90.0")
	assert(Data.boost_quote(650,750)==5)
	assert(Data.boost_quote(1500,1600)==10)
	assert(Data.boost_quote(950,1050)==6
	assert(Data.boost_quote(650,657)==0))
	var before := JSON.stringify(c)
	assert(not Data.change_draft(c,"sale","main",1000,_reject))
	assert(JSON.stringify(c)==before)
	assert(Data.change_draft(c,"sale","main",1000,_persist))
	assert(c["pro_career"]["balance"]==200 and Accounts.has_account(c))
	assert(Data.drafts(saved)["sale"]["main"]["amount"]==1000)
	assert(not Data.change_draft(c,"sale","missing",1000,_persist))
	assert(Data.change_draft(c,"boost","main",2450,_persist))
	assert(not Data.change_draft(c,"boost","main",4500,_persist))
	assert(Data.change_draft(c,"sale","main",0,_persist,true))
	assert(Data.drafts(c)["sale"].is_empty())
	assert(c["pro_career"]["balance"]==200)
	c["faceit_players"][0]["public_handle"]="reference"
	assert(Data.offers(c).is_empty())
	print("PASS: darknet real intentions, anonymous projection, price and draft persistence without charges")
	quit()
