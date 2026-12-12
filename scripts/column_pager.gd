extends Control
const Motion = preload("res://scripts/ui_motion.gd")

# A bounded-width table with repeated identity columns on every page.
# Retain the original controls and signals; only their visibility changes.
var grid: GridContainer
var nav: HBoxContainer
var prev: Button
var next: Button
var counter: Label
var layout: VBoxContainer
var column_count := 0
var page := 0
var pages: Array = []
var _queued := false
var _busy := false

func setup(table: GridContainer) -> void:
	grid = table
	column_count = table.columns
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation",4)
	add_child(layout)
	layout.add_child(grid)
	nav = HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(nav)
	prev = Button.new()
	prev.name = "ColumnsPrevious"
	prev.text = "‹"
	prev.custom_minimum_size = Vector2(30,26)
	nav.add_child(prev)
	counter = Label.new()
	nav.add_child(counter)
	next = Button.new()
	next.name = "ColumnsNext"
	next.text = "›"
	next.custom_minimum_size = Vector2(30,26)
	nav.add_child(next)
	prev.pressed.connect(func(): _select(page-1))
	next.pressed.connect(func(): _select(page+1))
	nav.hide()
	resized.connect(_schedule)
	visibility_changed.connect(_schedule)
	grid.child_order_changed.connect(_schedule)
	layout.minimum_size_changed.connect(_schedule)
	_schedule()

func _schedule() -> void:
	if _queued or _busy or is_queued_for_deletion(): return
	_queued = true
	_flush_rebuild.call_deferred()

func _flush_rebuild() -> void:
	# A manual page switch may have already consumed the queued layout.
	if _queued: _rebuild()

func _rebuild(requested_page: int = -1) -> bool:
	_queued = false
	if not is_inside_tree() or not is_visible_in_tree() or size.x<=0 or is_queued_for_deletion() or not is_instance_valid(grid) or column_count<=0: return false
	_busy = true
	var widths: Array[float] = []
	widths.resize(column_count)
	widths.fill(0.0)
	var cells := grid.get_children()
	for i in range(cells.size()):
		var cell := cells[i] as Control
		if cell!=null: widths[i%column_count] = maxf(widths[i%column_count],cell.get_combined_minimum_size().x)
	var gap := float(grid.get_theme_constant("h_separation"))
	var pinned := mini(column_count,2 if grid.has_meta("ladder") else 1)
	var fixed: Array[int] = []
	var used := 0.0
	for col in range(pinned):
		fixed.append(col)
		used += widths[col]+(gap if col>0 else 0.0)
	pages.clear()
	var selected := fixed.duplicate()
	var total := used
	for col in range(pinned,column_count):
		if selected.size()>pinned and total+gap+widths[col]>size.x:
			pages.append(selected)
			selected = fixed.duplicate()
			total = used
		selected.append(col)
		total += gap+widths[col]
	pages.append(selected)
	_apply(clampi(page if requested_page<0 else requested_page,0,pages.size()-1))
	_busy = false
	return true

func _select(index: int) -> void:
	if pages.is_empty() or not is_instance_valid(grid) or is_queued_for_deletion(): return
	# Hidden controls may change without emitting minimum_size_changed.
	# Recompute the table before showing a different group of columns.
	# Apply the requested page as part of the reflow, not the old page first.
	var previous := page
	if not _rebuild(maxi(0,index)):
		# Preserve programmatic navigation while hidden or outside the scene tree.
		_busy = true
		_apply(clampi(index,0,pages.size()-1))
		_busy = false
	if page!=previous and Motion.enabled_in_tree(self): Motion.reveal(grid,0.11,0.88)

func _apply(index: int) -> void:
	page = index
	var shown: Array = pages[page]
	var changed := grid.columns!=shown.size()
	if changed: grid.columns = shown.size()
	var cells := grid.get_children()
	for i in range(cells.size()):
		if cells[i] is Control:
			var visible_cell := i%column_count in shown
			if cells[i].visible!=visible_cell:
				cells[i].visible=visible_cell
				changed=true
	var show_nav := pages.size()>1
	if nav.visible!=show_nav:
		nav.visible=show_nav
		changed=true
	var caption := "%d / %d" % [page+1,pages.size()]
	if counter.text!=caption:
		counter.text=caption
		changed=true
	prev.disabled = page==0
	next.disabled = page==pages.size()-1
	var height := layout.get_combined_minimum_size().y
	if not is_equal_approx(layout.size.x,size.x) or not is_equal_approx(layout.size.y,height):
		layout.size=Vector2(size.x,height)
		changed=true
	if not is_equal_approx(custom_minimum_size.y,height):
		custom_minimum_size.y=height
		changed=true
	# Unchanged deferred reflows must not enqueue another entire scroll layout.
	if not changed: return
	layout.queue_sort()
	var ancestor := get_parent()
	while ancestor!=null and not ancestor is ScrollContainer:
		ancestor=ancestor.get_parent()
	if ancestor is ScrollContainer: ancestor.queue_sort.call_deferred()
