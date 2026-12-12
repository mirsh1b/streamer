extends SceneTree
# Deterministic component checks only: no simulated career.
const Cache=preload("res://scripts/texture_cache.gd")
const Pager=preload("res://scripts/virtual_history_page.gd")
const Chronicle=preload("res://scripts/npc_career_history.gd")

func _initialize() -> void:
	call_deferred("_run")

func _rows(body: VBoxContainer,first: int,last: int) -> void:
	for i in range(first,last):
		var row:=Label.new()
		row.text=str(i)
		body.add_child(row)

func _run() -> void:
	var cache:=Cache.new(3,4096)
	var texture:=ImageTexture.create_from_image(Image.create_empty(8,8,false,Image.FORMAT_RGBA8))
	for i in range(3): cache.store(str(i),texture)
	assert(cache.lookup("0")==texture)
	cache.store("3",texture)
	assert(cache.lookup("1")==null and cache.lookup("0")==texture)
	assert(int(cache.metrics()["entries"])==3)
	var large:=ImageTexture.create_from_image(Image.create_empty(64,64,false,Image.FORMAT_RGBA8))
	assert(cache.store("large",large)==large and cache.lookup("large")==null)
	cache.clear()
	assert(int(cache.metrics()["estimated_bytes"])==0)

	var pager:=Pager.new()
	root.add_child(pager)
	pager.setup(10003,8,_rows)
	assert(pager.body.get_child_count()==8 and pager.body.get_child(0).text=="0")
	pager.select_page(pager.page_count-1)
	assert(pager.body.get_child_count()==3 and pager.body.get_child(2).text=="10002")
	pager.select_page(0)
	assert(pager.body.get_child_count()==8 and pager.body.get_child(0).text=="0")
	pager.queue_free()
	await process_frame
	await process_frame

	var c:={"day":20,"world_prehistory":{"maps":[{"day":2,"rows":[{"id":"npc_test","elo_before":800,"elo_after":850,"rating":1.2,"kills":20}]},{"day":3,"scoreboard":[{"id":"npc_test","elo_before":850,"elo_after":860,"rating":1.4,"kills":21}]}]}}
	var p:={"id":"npc_test","elo":860,"skill":50.0}
	var report:=Chronicle.report(c,p)
	assert(report["samples"].size()==4 and report["best"].size()==2)
	assert(int(Chronicle.cache_metrics()["packed_bytes"])==16)
	Chronicle.clear_index()
	assert(int(Chronicle.cache_metrics()["rows"])==0)
	assert(Chronicle.report(c,p)==report)
	Chronicle.clear_index()
	print("PASS: bounded texture cache, on-demand history pages and compact archive index")
	quit()
