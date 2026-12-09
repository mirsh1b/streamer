extends SceneTree
const Pager = preload("res://scripts/column_pager.gd")
func _initialize() -> void:
	call_deferred("_run")
func settle() -> void:
	for i in range(10): await process_frame
func _run() -> void:
	var host := Control.new()
	root.add_child(host)
	var table := GridContainer.new()
	table.columns=11
	table.set_meta("ladder",true)
	for row in range(4):
		for col in range(11):
			var cell := Label.new()
			cell.text="%d:%d"%[row,col]
			cell.custom_minimum_size.x=65
			table.add_child(cell)
	var pager := Pager.new()
	host.add_child(pager)
	pager.size=Vector2(350,0)
	pager.setup(table)
	await settle()
	assert(pager.pages.size()>1)
	var seen := {}
	for index in range(pager.pages.size()):
		pager._select(index)
		await settle()
		assert(table.get_combined_minimum_size().x<=350)
		for i in range(table.get_child_count()):
			if table.get_child(i).visible: seen[i]=true
		assert(table.get_child(0).visible and table.get_child(1).visible)
	assert(seen.size()==44)
	pager.size.x=1200
	await settle()
	assert(pager.pages.size()==1 and table.columns==11)
	print("PASS table pagination: 44 cells, pinned identities, narrow and wide layouts")
	quit()
