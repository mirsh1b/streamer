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
				if int(estimate["maps"])==0: assert(int(estimate["percent"])==0)
				checked+=1
	assert(B.forecast({"start":1000,"target":1200},3000,-1,30)["percent"]==-1)
	var good: Dictionary={"maps":100,"delta":1000,"days":25,"sample_count":100,"sample_sum":1000,"sample_sq":70000,"done":5,"failed":1}
	var bad: Dictionary=good.duplicate(true)
	bad["delta"]=-500
	bad["sample_sum"]=-500
	bad["done"]=1
	bad["failed"]=5
	var job: Dictionary={"start":1000,"target":1200}
	assert(B.forecast(job,3000,70,30,good)["percent"]>B.forecast(job,3000,70,30,bad)["percent"])
	assert(B.forecast(job,3000,70,30,good)["sample"]==100)
	assert(B.repeat_size({"done":3,"failed":0},200)==125)
	assert(B.reserved_for({"preferred_worker":"you","preferred_until":8},7)=="you")
	assert(B.reserved_for({"preferred_worker":"you","preferred_until":8},8)=="")
	var closed: Dictionary={"status":"COMPLETED","client":"client","closed":32,"kind":"BOOST","completion_forecast":{"percent":70},"paid":1,"maps":3}
	B.record(s,closed,"you")
	assert(s["forecast_calibration"]["1:7"]["orders"]==1 and s["forecast_calibration"]["1:7"]["completed"]==1)
	assert(is_equal_approx(float(s["forecast_calibration"]["1:7"]["brier_sum"]),0.09))
	assert(B.repeat_priority({"done":2,"failed":0,"preferred":"npc","next_day":21},20)==0)
	assert(B.repeat_priority({"done":2,"failed":0,"preferred":"npc","next_day":21},21)>0)
	assert(B.extension_days({"term":70})==14 and B.extension_days({"term":14})==3)
	assert(B.year_months(s,"you","2027").size()==12)
	var retention: Dictionary={"customer_memory":{"a":{"preferred":"you","done":2,"failed":0,"repeat_worker":1},"b":{"preferred":"you","done":1,"failed":2},"c":{"preferred":"npc","done":9,"failed":0}}}
	assert(B.client_summary(retention,"you")=={"preferred":2,"satisfied":1,"repeat":1})
	var returning: Dictionary={"status":"COMPLETED","client":"a","closed":32,"kind":"BOOST","reason":"REPEAT","preferred_worker":"you","paid":5,"maps":4}
	B.record(retention,returning,"you")
	assert(retention["business_cohorts"]["returning"]["completed"]==1 and retention["business_cohorts"]["returning"]["same_worker"]==1)
	var report:=B.market_report(s)
	assert(int(report["earned"])+int(report["fees"])==int(report["spent"]))
	assert(absf(B.hitting_chance(50.0,0.0,625.0,16)-0.617075)<0.00001)
	assert(B.hitting_chance(100.0,-5.0,625.0,60)<B.hitting_chance(100.0,5.0,625.0,60))
	for drift in [-25.0,-5.0,0.0,5.0,25.0]:
		var last:=0.0
		for maps in range(1,201):
			var probability:=B.hitting_chance(200.0,drift,625.0,maps)
			assert(probability>=last-0.00001 and probability<=1.0)
			last=probability
			checked+=1
	var bands: Dictionary=good.duplicate(true)
	bands["bands"]={"2":bad}
	assert(B.relevant_evidence(bands,1200)==bad and B.relevant_evidence(bands,3000)==bands)
	assert(B.forecast(job,3000,70,30,bands)["percent"]==B.forecast(job,3000,70,30,bad)["percent"])
	print("PASS business finance, calendar, reload, repeat demand and ",checked," forecast cases")
	quit()
