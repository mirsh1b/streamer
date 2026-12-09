extends RefCounted
# Small identity-local financial traits; migrations do not reset money or items.
const VERSION := 2
const COLLECTION := {"SAVER":Vector2i(3,7),"COLLECTOR":Vector2i(12,20),"TRADER":Vector2i(5,10),"SPENDER":Vector2i(6,12),"FAMILY":Vector2i(3,6),"GRINDER":Vector2i(4,8)}
const STYLES := ["SAVER","COLLECTOR","TRADER","SPENDER","FAMILY","GRINDER"]
const RESERVE := {"SAVER":60,"COLLECTOR":21,"TRADER":30,"SPENDER":10,"FAMILY":50,"GRINDER":35}
const SPEND := {"SAVER":0.10,"COLLECTOR":0.66,"TRADER":0.48,"SPENDER":0.72,"FAMILY":0.14,"GRINDER":0.25}
const LIVING := {"SAVER":0.80,"COLLECTOR":1.10,"TRADER":0.92,"SPENDER":1.42,"FAMILY":1.05,"GRINDER":1.00}

static func new_goal(f: Dictionary,rng: RandomNumberGenerator) -> void:
	var options: Array = ["PC","HOME","TRAVEL","RESERVE"]
	match str(f["style"]):
		"SAVER": options=["RESERVE","RESERVE","HOME"]
		"COLLECTOR": options=["RESERVE","PC","TRAVEL"]
		"TRADER": options=["RESERVE","RESERVE","PC"]
		"SPENDER": options=["TRAVEL","PC","HOME"]
		"FAMILY": options=["HOME","HOME","RESERVE"]
		"GRINDER": options=["PC","PC","RESERVE"]
	f["life_goal"]=options[rng.randi_range(0,options.size()-1)]
	match str(f["life_goal"]):
		"PC": f["goal_cost"]=rng.randi_range(1000,6000)
		"HOME": f["goal_cost"]=rng.randi_range(1800,10000)
		"TRAVEL": f["goal_cost"]=rng.randi_range(600,4000)
		_: f["goal_cost"]=rng.randi_range(2000,18000)

static func collection_goal(f: Dictionary,rng: RandomNumberGenerator) -> void:
	var bounds: Vector2i = COLLECTION.get(str(f.get("style","GRINDER")),Vector2i(4,8))
	f["collection_goal"]=rng.randi_range(bounds.x,bounds.y)

static func ensure(s: Dictionary,p: Dictionary,f: Dictionary,day: int) -> void:
	var old := int(f.get("trait_version",0))
	if old==VERSION: return
	var rng := RandomNumberGenerator.new()
	rng.seed=hash("skin-personality-v1:"+str(p["id"]))
	if old==1:
		collection_goal(f,rng)
		f["trait_version"]=VERSION
		return
	var roll := rng.randf()
	f["style"]="SAVER" if roll<0.20 else ("COLLECTOR" if roll<0.39 else ("TRADER" if roll<0.52 else ("SPENDER" if roll<0.65 else ("FAMILY" if roll<0.82 else "GRINDER"))))
	f["trait_version"]=VERSION
	f["review_day"]=day+rng.randi_range(180,360)
	f["style_changes"]=0
	f["listing_day"]=day+rng.randi_range(1,14)
	f["reserve"]=0
	f["costs"]={}
	var market = load("res://scripts/skin_market.gd")
	for key in f["ids"]: f["costs"][key]=market.price_in(s,str(key))
	new_goal(f,rng)
	collection_goal(f,rng)

static func evolve(p: Dictionary,f: Dictionary,rng: RandomNumberGenerator,day: int) -> void:
	if day<int(f["review_day"]): return
	f["review_day"]=day+rng.randi_range(180,360)
	var age := int(p.get("development",{}).get("age",22))
	var next := str(f["style"])
	var stressed := int(f["balance"])<int(f["reserve"]) and int(f["value"])<int(f["reserve"])
	if stressed and next=="SPENDER" and rng.randf()<0.24: next="SAVER"
	elif age>=30 and next!="FAMILY" and rng.randf()<0.13: next="FAMILY"
	elif age<=23 and next!="GRINDER" and rng.randf()<0.11: next="GRINDER"
	elif int(f["recent_salary"])>=1200 and int(f["balance"])>=30000 and rng.randf()<0.10: next="COLLECTOR" if rng.randf()<0.55 else "TRADER"
	elif rng.randf()<0.035: next=str(STYLES[rng.randi_range(0,STYLES.size()-1)])
	if next!=str(f["style"]):
		f["style"]=next
		f["style_changes"]=int(f["style_changes"])+1
		new_goal(f,rng)
		collection_goal(f,rng)
