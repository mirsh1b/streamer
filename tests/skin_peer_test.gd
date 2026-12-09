extends SceneTree
const Market = preload("res://scripts/skin_market.gd")
const Peer = preload("res://scripts/skin_peer_market.gd")
const Catalog = preload("res://scripts/skin_catalog.gd")

func _initialize() -> void:
	var p := {"id":"npc_trade","name":"Friend","elo":2300}
	var buyer := {"id":"npc_buyer","name":"Buyer","elo":2200}
	var c := {"day":1,"pro_career":{"balance":500000},"faceit_players":[p,buyer],"faceit_social":{"friends":["npc_trade"],"bonds":{"npc_trade":{"trust":80}}}}
	Market.bootstrap(c,1)
	var s := Market.state(c)
	var f := Market.finance(c,p)
	var g := Market.finance(c,buyer)
	f["balance"]=500000
	f["opening"]=500000
	g["balance"]=500000
	g["opening"]=500000
	var first := str(Catalog.ITEMS[0]["id"])
	var second := ""
	for row in Catalog.ITEMS:
		var price := int(row["price"])
		if str(row["id"])!=first and price>=Market.price(c,first)*0.6 and price<=Market.price(c,first)*1.6:
			second=str(row["id"])
			break
	assert(not second.is_empty())
	assert(Market._npc_buy(s,f,first,1,p["id"]))
	assert(Market.buy(c,second))
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	Peer.publish(s,p,f,1,rng,true)
	var q := Peer.listing(c,p["id"])
	assert(q["id"]==first and int(q["minimum"])<=int(q["ask"]))
	var before := JSON.stringify(c)
	assert(not Peer.buy_listing(c,p["id"],first,int(q["minimum"])-1))
	assert(JSON.stringify(c)==before)
	var treasury := int(s["treasury"])
	var stock: Dictionary = s["stock"].duplicate()
	var total := Market.wallet(c)+int(f["balance"])+int(g["balance"])
	assert(Peer.buy_listing(c,p["id"],first,int(q["minimum"])))
	assert(first in s["own"] and not first in f["ids"])
	assert(not Peer.buy_listing(c,p["id"],first,int(q["minimum"])))
	assert(Market.wallet(c)+int(f["balance"])+int(g["balance"])==total)
	assert(s["stock"]==stock and int(s["treasury"])==treasury)
	assert(Market.sell(c,first))
	assert(Market._npc_buy(s,f,first,1,p["id"]))
	f["wish"]=second
	Peer.publish(s,p,f,1,rng,true)
	var swap := Peer.swap_quote(c,p["id"],first)
	assert(not swap.is_empty())
	total=Market.wallet(c)+int(f["balance"])+int(g["balance"])
	stock=s["stock"].duplicate()
	treasury=int(s["treasury"])
	assert(not Peer.accept_swap(c,p["id"],first,second,int(swap["net"])+1))
	assert(Peer.accept_swap(c,p["id"],first,second,int(swap["net"])))
	assert(first in s["own"] and second in f["ids"] and not second in s["own"])
	assert(Market.wallet(c)+int(f["balance"])+int(g["balance"])==total)
	assert(s["stock"]==stock and int(s["treasury"])==treasury)
	assert(not Peer.accept_swap(c,p["id"],first,second,int(swap["net"])))
	f["wish"]=first
	# Natural generation on a trusted friendship, no more than one offer,
	# and a cooldown that survives decline and repeated daily ticks.
	s["offer_next"]=2
	var generated := {}
	for day in range(2,366):
		c["day"]=day
		Peer.daily_offer(c,s,{p["id"]:p,buyer["id"]:buyer},day)
		generated=Peer.friend_offer(c)
		if not generated.is_empty(): break
	assert(not generated.is_empty() and generated["kind"]=="BUY")
	var offered_day := int(generated["created"])
	assert(int(s["offer_next"])>=offered_day+28)
	assert(Peer.decline_friend(c))
	for day in range(offered_day,offered_day+28):
		c["day"]=day
		Peer.daily_offer(c,s,{p["id"]:p,buyer["id"]:buyer},day)
		assert(Peer.friend_offer(c).is_empty())
	c["day"]=1
	s["friend_offer"]={"owner":p["id"],"name":p["name"],"id":first,"kind":"BUY","created":1,"expires":8}
	var offer := Peer.friend_offer(c)
	assert(not offer.is_empty())
	c["faceit_accounts"]={"active":"alt"}
	assert(Peer.friend_offer(c).is_empty() and not Peer.accept_friend(c,offer))
	c["faceit_accounts"]={"active":"main"}
	c["day"]=8
	assert(Peer.friend_offer(c).is_empty() and not Peer.accept_friend(c,offer))
	c["day"]=2
	assert(Peer.accept_friend(c,offer))
	assert(first in f["ids"] and not first in s["own"] and s["friend_offer"].is_empty())
	# NPC-to-NPC listing transfers the same item, no stock change.
	Peer.publish(s,p,f,2,rng,true)
	q=Peer.listing(c,p["id"])
	var key := str(q["id"])
	var idx := Peer.index(s,{p["id"]:p,buyer["id"]:buyer},2)
	stock=s["stock"].duplicate()
	total=Market.wallet(c)+int(f["balance"])+int(g["balance"])
	# Make the quoted price attractive through an actual urgent listing.
	s["listings"][p["id"]]["markup"]=98
	assert(Peer.match_listing(c,s,g,buyer["id"],key,2,idx))
	assert(key in g["ids"] and not key in f["ids"] and s["stock"]==stock)
	assert(Market.wallet(c)+int(f["balance"])+int(g["balance"])==total)
	assert(int(s["direct_count"])==4)
	print("PASS: peer trade cash conservation, negotiation, barter, friend expiry, alias privacy, duplicate prevention")
	quit()
