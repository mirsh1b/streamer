extends SceneTree
# Pure equivalence fixtures. No simulated matches, calendar advancement or
# user saves are involved. Run only on an explicit verification request.
const Life=preload("res://scripts/living_world.gd")
const TeamLife=preload("res://scripts/team_life.gd")
const Match=preload("res://scripts/match_simulator.gd")
const UI=preload("res://scripts/interface_ui.gd")
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func old_boundary(c: Dictionary,day: int,minute: int,limit: int) -> int:
	var s: Dictionary=c.get("living_world",{})
	if int(s.get("personal_clock_day",-1))!=day: return limit
	var result: Array=[]
	for key in ["sleep_slots","training_slots","training_finish_slots"]:
		for value in s.get(key,{}):
			if not int(value) in result: result.append(int(value))
	var step:=limit-minute
	for boundary in result:
		if minute<int(boundary): step=mini(step,int(boundary)-minute)
	return minute+step
func old_plan(match_state,side: int,pistol: bool) -> String:
	if pistol: return "PISTOL"
	var budget: Dictionary=match_state._team_budget(side)
	if int(budget["ready"])>=3: return "FULL"
	if Match.ScoreRules.match_point(match_state.score[side],match_state.score[1-side],match_state.overtime_rules_version): return "FORCE"
	if int(budget["carried"])>=2 and int(budget["cash"])>=11000: return "FORCE"
	return "SAVE"
func _initialize() -> void:
	var c: Dictionary={"living_world":{"personal_clock_day":4,"sleep_slots":{"480":["npc_1"],"540":["npc_2"]},"training_slots":{"480":["npc_3"],"600":["npc_4"]},"training_finish_slots":{"510":["npc_5"],"630":["npc_6"]}}}
	var before:=c.duplicate(true)
	check(Life.personal_boundaries(c,4)==[480,540,600,510,630],"unique boundary order preserved")
	for day in [3,4,5]:
		for minute in [0,479,480,481,509,510,539,540,599,600,630,1439]:
			for step in [1,3,15,60,1440-minute]:
				var limit:=mini(1440,minute+step)
				check(Life.next_personal_boundary(c,day,minute,limit)==old_boundary(c,day,minute,limit),"same calendar boundary")
	check(c==before,"boundary reads do not mutate career")
	c["living_world"]["training_slots"]["495"]=["npc_7"]
	check(Life.next_personal_boundary(c,4,480,600)==495,"new live retry visible")
	# Unsorted, overlapping, completed and legacy default-start sessions.
	var team_c: Dictionary={"team_life":{"plan":{"day":4,"settled":false,"sessions":[{"start":630},{"start":480},{"start":480},{"start":495,"done":true},{"start":600},{}]}}}
	for settled in [false,true]:
		team_c["team_life"]["plan"]["settled"]=settled
		var team_before:=team_c.duplicate(true)
		for day in [3,4,5]:
			var old: Array=TeamLife.boundaries(team_c,day)
			for minute in [0,479,480,481,495,599,600,629,630,TeamLife.TIME,1439]:
				check(TeamLife.has_boundary(team_c,day,minute)==(minute in old),"same team boundary membership")
				for step in [0,1,15,60,1440-minute]:
					var limit:=mini(1440,minute+step)
					var expected:=limit
					for boundary in old:
						if int(boundary)>minute: expected=mini(expected,int(boundary))
					check(TeamLife.next_boundary(team_c,day,minute,limit)==expected,"same next team boundary")
		check(team_c==team_before,"team boundary reads do not mutate career")
	team_c["team_life"]["plan"]["settled"]=false
	team_c["team_life"]["plan"]["sessions"].append({"start":490})
	check(TeamLife.next_boundary(team_c,4,480,600)==490,"new team session visible")
	team_c["team_life"]["plan"]["sessions"].back()["done"]=true
	check(not TeamLife.has_boundary(team_c,4,490),"completed team session no longer visible")
	var sim:=Match.new()
	for scenario in range(4):
		sim.players.clear()
		for i in range(10):
			sim.players.append({"money":[800,2300,4200,6000][scenario]+i*80,"saved":i%3==0,"weapon":"RIFLE" if i%3==0 else "PISTOL"})
		for scores in [[0,0],[12,10],[14,14]]:
			sim.score.assign(scores)
			for side in range(2):
				for pistol in [false,true]:
					var budget:=sim._team_budget(side)
					check(sim._auto_plan(side,pistol,budget)==old_plan(sim,side,pistol),"same buy policy with reused totals")
					check(sim._auto_plan(side,pistol)==old_plan(sim,side,pistol),"legacy buy policy call unchanged")
	var button:=Button.new()
	button.text="CONTINUE"
	UI.set_button_hint(button,"Wait")
	check(button.tooltip_text=="CONTINUE","enabled tooltip")
	button.disabled=true
	UI.set_button_hint(button,"Wait")
	check(button.tooltip_text=="CONTINUE\nWait","disabled tooltip")
	UI.set_button_hint(button,"Wait")
	check(button.tooltip_text=="CONTINUE\nWait","stable repeated tooltip")
	UI.set_button_hint(button,"Other","Custom")
	check(button.tooltip_text=="Custom\nOther","custom caption")
	button.free()
	print("HOT PATH EQUIVALENCE: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
