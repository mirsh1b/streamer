extends SceneTree
const B=preload("res://scripts/darknet_business.gd")
func _initialize()->void:
	var s: Dictionary={}
	B.ensure(s,1)
	var row: Dictionary={"status":"COMPLETED","client":"client","helper":"mate","closed":31,"accepted":20,"paid":7,"helper_paid":3,"fee":1,"maps":12,"net_match_delta":200}
	B.record(s,row,"you")
	assert(B.totals(s,"you","2026-12")["earned"]==7)
	assert(B.totals(s,"mate","2026")["earned"]==3)
	assert(B.totals(s,"client","2026")["spent"]==11)
	row["closed"]=32
	row["status"]="EXPIRED"
	row["paid"]=2
	row["helper_paid"]=0
	B.record(s,row,"you")
	assert(B.totals(s,"you","2027")["failed"]==1)
	assert(B.months(s,"you")==["2027-01","2026-12"])
	s=JSON.parse_string(JSON.stringify(s))
	B.ensure(s,100)
	assert(B.totals(s,"you","2026")["earned"]==7)
	var checked:=0
	for gap in [50,100,200,500,1000]:
		for claimed in [1200,1800,2500,3500,4500]:
			for capacity in range(0,201):
				var estimate:=B.forecast({"start":1000,"target":1000+gap},claimed,capacity,30)
				assert(int(estimate["percent"])>=0 and int(estimate["percent"])<=95)
				assert(int(estimate["maps"])<=capacity)
				if capacity<3 or capacity*25<gap: assert(int(estimate["percent"])==0)
				checked+=1
	assert(B.forecast({"start":1000,"target":1200},3000,-1,30)["percent"]==-1)
	assert(B.repeat_priority({"done":2,"failed":0,"preferred":"npc","next_day":21},20)==0)
	assert(B.repeat_priority({"done":2,"failed":0,"preferred":"npc","next_day":21},21)>0)
	assert(B.extension_days({"term":70})==14 and B.extension_days({"term":14})==3)
	print("PASS business finance, calendar, reload, repeat demand and ",checked," forecast cases")
	quit()
