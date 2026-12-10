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

# Merge overnight carry with today's window and subtract known commitments.
# Intervals are half-open, and a shift may not use elapsed time.
static func windows(today: Vector2i,yesterday: Vector2i,day: int,from_minute: int=0,blocks: Array=[]) -> Array:
	var result: Array=[]
	var carry:=yesterday.y if day>1 and yesterday.x>yesterday.y else (today.y if day==1 and today.x>today.y else 0)
	var end:=1440 if today.x>today.y else today.y
	if carry>0: result.append(Vector2i(0,carry))
	if end>today.x:
		if not result.is_empty() and int(result[-1].y)>=today.x:
			result[-1]=Vector2i(0,maxi(carry,end))
		else: result.append(Vector2i(today.x,end))
	var clipped: Array=[]
	for span in result:
		var low:=maxi(int(span.x),clampi(from_minute,0,1440))
		if low<int(span.y): clipped.append(Vector2i(low,int(span.y)))
	for block in blocks:
		var next: Array=[]
		for span in clipped:
			var low:=int(span.x)
			var high:=int(span.y)
			var left:=maxi(low,int(block.x))
			var right:=mini(high,int(block.y))
			if left>=right: next.append(span)
			else:
				if low<left: next.append(Vector2i(low,left))
				if right<high: next.append(Vector2i(right,high))
		clipped=next
	return clipped

static func slots_in_windows(ranges: Array) -> Array:
	var result: Array=[]
	for span in ranges:
		var start:=ceili(float(span.x)/STEP)*STEP
		for minute in range(start,int(span.y)-STEP+1,STEP):
			result.append(minute)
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
