extends SceneTree
const S=preload("res://scripts/darknet_shift_plan.gd")
func _initialize()->void:
	var checked:=0
	var planned:=0
	var no_overlap:=0
	for day in range(1,1826):
		for i in range(12):
			var a:=Vector2i((i*97+day*13)%1440,(i*97+day*13+480)%1440)
			var b:=Vector2i((i*137+day*7)%1440,(i*137+day*7+360)%1440)
			var x:=S.slots(a,a,day)
			var y:=S.slots(b,b,day)
			var plan:=S.choose(str(i),day,x,y,true)
			assert(plan==S.choose(str(i),day,x,y,true))
			if plan["start"]<0:
				no_overlap+=1
			else:
				planned+=1
				assert(int(plan["end"])-int(plan["start"])>=90 and int(plan["end"])-int(plan["start"])<=150)
				for m in range(int(plan["start"]),int(plan["end"]),15):
					assert(m in x and m in y and S.inside(plan,day,m))
				assert(not S.inside(plan,day,int(plan["end"])))
			checked+=1
	var ranges:=S.windows(Vector2i(360,1080),Vector2i(1200,480),2,300,[Vector2i(480,900)])
	assert(ranges==[Vector2i(300,480),Vector2i(900,1080)])
	var slots:=S.slots_in_windows(ranges)
	assert(slots.size()==24 and slots[0]==300 and slots[-1]==1065 and not 480 in slots)
	assert(S.windows(Vector2i(1200,240),Vector2i(1200,240),2,1260)==[Vector2i(1260,1440)])
	assert(S.slots_in_windows([Vector2i(301,330)])==[315])
	assert(S.choose("empty",1,[0,15,30,45,60,75],[],true)["start"]==-1)
	assert(S.slots(Vector2i(1200,240),Vector2i(1200,240),2).has(0))
	var day_slots:=S.slots(Vector2i(600,1320),Vector2i(600,1320),2)
	var late:=S.choose("late",2,day_slots,[],false,1207)
	assert(int(late["start"])>=1207 and int(late["end"])<=1320)
	assert(S.choose("too_late",2,day_slots,[],false,1260)["start"]==-1)
	var intensive_checked:=0
	for day in range(1,366):
		var x:=S.slots_in_windows([Vector2i(480,690),Vector2i(900,1320)])
		var y:=S.slots_in_windows([Vector2i(540,690),Vector2i(960,1260)])
		for budget in [240,360,450,540]:
			var plan:=S.intensive("intensive",day,x,y,true,570,budget)
			assert(plan==S.intensive("intensive",day,x,y,true,570,budget))
			assert(int(plan["planned_minutes"])<=budget and int(plan["planned_minutes"])>=240)
			assert(not S.inside(plan,day,750) and not S.inside(plan,day,555))
			var actual:=0
			for minute in range(0,1440,15):
				if S.inside(plan,day,minute):
					assert(minute in x and minute in y and minute>=570)
					actual+=15
			assert(actual==int(plan["planned_minutes"]))
			intensive_checked+=1
	assert(S.intensive("empty",1,[],[],true)["planned_minutes"]==0)
	assert(S.intensive("long",1,S.slots(Vector2i(600,1320),Vector2i(600,1320),1),[],false,600,540)["planned_minutes"]==540)
	var capacity_cases:=0
	for budget in [240,360,450,540]:
		var full:=S.slots_in_windows([Vector2i(0,540)])
		assert(S.map_capacity(full,[],false,budget)==floori(float(budget)/90.0))
		for offset in range(0,541,15):
			var partner:=S.slots_in_windows([Vector2i(offset,540)])
			assert(S.map_capacity(full,partner,true,budget)==mini(floori(float(540-offset)/90.0),floori(float(budget)/90.0)))
			capacity_cases+=1
	var broken:=S.slots_in_windows([Vector2i(0,60),Vector2i(120,180),Vector2i(240,300)])
	assert(S.map_capacity(broken)==0)
	var split:=S.slots_in_windows([Vector2i(0,195),Vector2i(300,495),Vector2i(600,705)])
	var planned_split:=S.intensive("split",1,split,[],false,0,450)
	assert(S.map_capacity(split,[],false,450)==5)
	var whole:=0
	for window in planned_split["windows"]: whole+=floori(float(int(window["end"])-int(window["start"]))/90.0)
	assert(whole==5)
	assert(not S.has_session({"day":2,"windows":[]},2))
	assert(not S.has_session({"day":2,"windows":[{"start":1200,"end":1260},{"start":1300,"end":1360}]},2))
	assert(S.has_session({"day":2,"windows":[{"start":1260,"end":1350}]},2))
	assert(not S.has_session({"day":2,"windows":[{"start":1260,"end":1350}]},3))
	assert(not S.has_session({"day":2,"start":1400,"end":1500},2))
	assert(S.has_session({"day":2,"start":1200,"end":1290},2))
	var invalid: Dictionary={"day":2,"windows":[null,"bad",{"start":1200},{"start":1200.5,"end":1320},{"start":1300,"end":1500},{"start":1200,"end":1260}]}
	assert(not S.has_session(invalid,2) and not S.inside(invalid,2,1220))
	var valid: Dictionary=JSON.parse_string(JSON.stringify({"day":2,"windows":[null,{"start":1200,"end":1290}]}))
	assert(S.has_session(valid,2) and S.inside(valid,2,1200) and not S.inside(valid,2,1290))
	print("PASS contiguous capacity: ",capacity_cases)
	print("PASS intensive shift combinations: ",intensive_checked)
	print("PASS shift planning across 1825 days: ",checked," pair-days; planned=",planned," no_overlap=",no_overlap)
	quit()
