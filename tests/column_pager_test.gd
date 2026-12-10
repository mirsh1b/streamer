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
	var single := GridContainer.new()
	single.columns=1
	single.set_meta("ladder",true)
	for i in range(3):
		var label := Label.new()
		label.text=str(i)
		single.add_child(label)
	var single_pager := Pager.new()
	host.add_child(single_pager)
	single_pager.size=Vector2(350,0)
	single_pager.setup(single)
	await settle()
	assert(single_pager.pages.size()==1 and single.columns==1)
	for cell in single.get_children(): assert(cell.visible)
	print("PASS single-column fallback with ladder identity metadata")
	var dynamic_table := GridContainer.new()
	dynamic_table.columns=7
	for i in range(14):
		var label := Label.new()
		label.text=str(i)
		label.custom_minimum_size.x=60
		dynamic_table.add_child(label)
	var dynamic_pager := Pager.new()
	host.add_child(dynamic_pager)
	dynamic_pager.size=Vector2(260,0)
	dynamic_pager.setup(dynamic_table)
	await settle()
	assert(dynamic_pager.pages.size()==2)
	var hidden := dynamic_table.get_child(4) as Label
	assert(not hidden.visible)
	hidden.custom_minimum_size.x=150
	await settle()
	dynamic_pager._select(1)
	assert(dynamic_pager.pages.size()==3,"Hidden columns must reflow before navigation")
	await settle()
	assert(dynamic_table.get_combined_minimum_size().x<=260)
	hidden.custom_minimum_size.x=60
	dynamic_pager._select(0)
	await settle()
	assert(dynamic_pager.pages.size()==2)
	print("PASS hidden column reflow 2 -> 3 -> 2")
	quit()
