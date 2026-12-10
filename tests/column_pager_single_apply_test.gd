extends SceneTree

class CountingPager extends "res://scripts/column_pager.gd":
	var applications := 0
	func _apply(index: int) -> void:
		applications += 1
		super._apply(index)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var table := GridContainer.new()
	table.columns = 11
	table.set_meta("ladder",true)
	for i in range(88):
		var label := Label.new()
		label.text = str(i)
		label.custom_minimum_size.x = 65
		table.add_child(label)
	var pager := CountingPager.new()
	root.add_child(pager)
	pager.size = Vector2(350,0)
	pager.setup(table)
	for i in range(10): await process_frame
	assert(pager.pages.size()>1)
	var seen := {}
	var expected_applications := 0
	pager.applications = 0
	for index in range(pager.pages.size()):
		pager._select(index)
		expected_applications += 1
		assert(pager.page==index)
		for i in range(table.get_child_count()):
			assert(table.get_child(i).visible == (i%11 in pager.pages[index]))
			if table.get_child(i).visible: seen[i]=true
	assert(seen.size()==88)
	pager._select(-1)
	expected_applications += 1
	assert(pager.page==0)
	pager._select(999)
	expected_applications += 1
	assert(pager.page==pager.pages.size()-1)
	print("APPLY count=",pager.applications," expected=",expected_applications)
	if pager.applications!=expected_applications:
		quit(1)
		return
	pager.hide()
	pager._select(0)
	assert(pager.page==0)
	pager.show()
	for i in range(10): await process_frame
	assert(pager.page==0)
	print("PASS: one page application per navigation; all cells, pinned identities and hidden navigation preserved")
	quit()
