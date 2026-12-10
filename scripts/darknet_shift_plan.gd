extends RefCounted
# Schedule only within both workers' ordinary online windows. No extra maps.
const STEP := 15
const MINUTES := 90
const MAX_MINUTES := 150

static func slots(today: Vector2i, yesterday: Vector2i, day: int) -> Array:
	var result: Array=[]
	for minute in range(0,1440,STEP):
		var available:=day>1 and yesterday.x>yesterday.y and minute<yesterday.y
		if today.x>today.y:
			available=available or minute>=today.x or (day==1 and minute<today.y)
		else:
			available=available or (minute>=today.x and minute<today.y)
		if available: result.append(minute)
	return result

static func choose(token: String,day: int,lead: Array,partner: Array=[],paired: bool=false,not_before: int=0) -> Dictionary:
	var other: Dictionary={}
	if paired:
		for minute in partner: other[int(minute)]=true
	var available: Dictionary={}
	for minute in lead:
		if int(minute)>=not_before and (not paired or other.has(int(minute))): available[int(minute)]=true
	var options: Array=[]
	for minute in range(0,1440,STEP):
		var duration:=0
		while duration<MAX_MINUTES and available.has(minute+duration): duration+=STEP
		if duration>=MINUTES: options.append({"day":day,"start":minute,"end":minute+duration})
	if options.is_empty(): return {"day":day,"start":-1,"end":-1}
	var offset:=posmod(hash(token+"/shift/"+str(day)),options.size())
	return options[offset]

static func inside(shift: Dictionary,day: int,minute: int) -> bool:
	return int(shift.get("day",0))==day and int(shift.get("start",-1))>=0 and minute>=int(shift["start"]) and minute<int(shift["end"])
