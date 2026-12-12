extends SceneTree
const M = preload("res://scripts/career_memories.gd")
func _initialize() -> void:
	var s := {"rivals":{"npc_a":{"played":2,"wins":0}},"friends":[],"blocked":[],"muted":[]}
	var match_data := {"won":false,"map":"MIRAGE","our_score":4,"enemy_score":13,"lobby":{"theirs":[{"id":"npc_a","name":"Rival","club":"TST"},{"id":"npc_b","name":"Second"}]},"scoreboard":[{"id":"you","rating":0.7,"kills":1,"deaths":4},{"id":"npc_a"},{"id":"npc_b"}],"rounds":[{"events":[{"type":"kill","actor":1,"target":0},{"type":"kill","actor":1,"target":0},{"type":"kill","actor":1,"target":0},{"type":"kill","actor":1,"target":0},{"type":"kill","actor":0,"target":1},{"type":"kill","actor":-1,"target":0}]}]}
	M.rivals(s,match_data,1,{"npc_a":"TOXIC"})
	assert(s.rivals.npc_a.played==3 and s.rivals.npc_a.kills==1 and s.rivals.npc_a.deaths==4 and s.rivals.npc_a.tracked==1)
	assert(match_data.rival_notes.size()==1 and match_data.rival_notes[0].kind=="TEASE")
	M.rivals(s,match_data,2,{})
	assert(match_data.rival_notes.is_empty())
	match_data.won=true
	M.rivals(s,match_data,8,{})
	assert(match_data.rival_notes[0].kind=="REVENGE")
	assert(M.rivalry_status(s,"npc_a",8)=="RIVAL")
	s.friends=["npc_a"]
	assert(M.rivalry_status(s,"npc_a",8)=="FRIEND")
	s.friends=[]
	s.muted=["npc_a","npc_b"]
	for i in range(20): M.rivals(s,match_data,20+i,{})
	# Stored chronologically; presentation reverses a copy, never the ledger.
	assert(s.rivals.npc_a.recent.size()==23 and int(s.rivals.npc_a.recent[0].day)==1 and int(s.rivals.npc_a.recent[-1].day)==39 and match_data.rival_notes.is_empty())
	assert(M.rivalry_status(s,"npc_a",200)=="DORMANT")
	var c := {"day":42,"pro_career":{"earned":999999}}
	M.match_result(c,match_data,"FACEIT")
	assert(M.museum(c).unlocked.FIRST_PRO_WIN.day==42)
	M.unlock(c,"FIRST_CONTRACT",42,"TST")
	M.unlock(c,"FIRST_CONTRACT",43,"OTHER")
	assert(M.museum(c).unlocked.FIRST_CONTRACT.detail=="TST")
	var before := M.income(c)
	c.pro_career.earned=1000000
	M.income_changed(c,before)
	assert(M.museum(c).unlocked.MILLION.day==42)
	var loaded := JSON.parse_string(JSON.stringify(c)) as Dictionary
	assert(M.museum(loaded).unlocked.FIRST_PRO_WIN.day==42)
	var legacy := {"day":100,"pro_career":{"highest_tier":1,"best_rating":1.5},"tournaments":{"player_titles":2}}
	var old := M.legacy(legacy,{"stats_totals":{"best_rating":1.7}})
	assert(old.unlocked.FIRST_CONTRACT.day==0 and old.unlocked.FIRST_TROPHY.day==0 and old.best.rating==1.7 and not old.unlocked.has("MAJOR"))
	print("PASS: rival records, real direct kills, cooldown, revenge, friendship, full rival history, museum, legacy and JSON roundtrip")
	quit()
