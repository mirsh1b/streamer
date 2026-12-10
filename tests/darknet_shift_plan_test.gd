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
	print("PASS shift planning across 1825 days: ",checked," pair-days; planned=",planned," no_overlap=",no_overlap)
	quit()
