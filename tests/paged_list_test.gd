extends SceneTree
const Pager = preload("res://scripts/paged_list.gd")
func _initialize() -> void:
	call_deferred("_run")
func settle() -> void:
	for i in range(6): await process_frame
func _run() -> void:
	var host := VBoxContainer.new()
	host.size = Vector2(500,500)
	root.add_child(host)
	var pager := Pager.new()
	var body := pager.setup(180)
	host.add_child(pager)
	for i in range(25):
		var b := Button.new()
		b.name = "Record%d" % i
		b.text = "Record %d" % i
		b.custom_minimum_size.y = 25
		body.add_child(b)
	await settle()
	assert(pager.page_count>1)
	var seen := {}
	for index in range(pager.page_count):
		pager.select_page(index)
		await settle()
		for child in body.get_children():
			if child.is_visible_in_tree():
				assert(not seen.has(child.name))
				seen[child.name]=true
	assert(seen.size()==25)
	assert(host.find_children("*","ScrollContainer",true,false).is_empty())
	var original := "История игрока. \n".repeat(80)+"Конец"
	var label := Label.new()
	host.add_child(label)
	Pager.attach_text(host,label,original)
	var all := label.text
	var next := host.find_child("TextNext",true,false) as Button
	while not next.disabled:
		next.pressed.emit()
		all+=label.text
	assert(all==original)
	print("PASS pagination: ",pager.page_count," pages, 25 controls, ",original.length()," chars, no lost text or rows")
	quit()
