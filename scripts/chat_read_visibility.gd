extends Node

# Reading is a UI action, not a calendar tick. Track only rendered unread
# messages while the game window is focused, and batch the receipt mutation.
# No simulated time, RNG, full roster scan, or automatic rebuild.
var host: Control
var rows: Array=[]
var on_read: Callable
var elapsed:=0.0

static func attach(ui: Control,parent: Control,callback: Callable) -> Node:
	var observer=load("res://scripts/chat_read_visibility.gd").new()
	observer.host=ui
	observer.on_read=callback
	parent.add_child(observer)
	return observer

func watch(control: Control,key: int) -> void:
	rows.append({"node":control,"key":key,"visible_for":0.0})
	set_process(true)

func _ready() -> void:
	set_process(false)

func _can_observe() -> bool:
	if not is_instance_valid(host) or not host.is_visible_in_tree() or not host.get_window().has_focus(): return false
	if host.match_busy or host.activity_busy or host.planner_running or host.room_open: return false
	for window in host.find_children("*","Window",true,false):
		if window is Window and window.visible: return false
	return true

static func _visible(control: Control) -> bool:
	if not is_instance_valid(control) or not control.is_visible_in_tree(): return false
	var rect:=control.get_global_rect()
	if rect.size.x<=0.0 or rect.size.y<=0.0: return false
	var clipped:=rect.intersection(control.get_viewport_rect())
	var parent:=control.get_parent()
	while parent is Control:
		var box:=parent as Control
		if box is ScrollContainer or box.clip_contents:
			clipped=clipped.intersection(box.get_global_rect())
		if not clipped.has_area(): return false
		parent=parent.get_parent()
	# Long bubbles can exceed a viewport: require at least 75% of their
	# height or 100 visible pixels, and most of their width.
	return clipped.size.y>=minf(rect.size.y*0.75,100.0) and clipped.size.x>=rect.size.x*0.75

func _process(delta: float) -> void:
	elapsed+=delta
	if elapsed<0.25: return
	elapsed=0.0
	if rows.is_empty():
		set_process(false)
		return
	if not _can_observe():
		for item in rows: item["visible_for"]=0.0
		return
	var ready: Array=[]
	for item in rows.duplicate():
		var control=item["node"]
		if not is_instance_valid(control):
			rows.erase(item)
			continue
		item["visible_for"]=float(item["visible_for"])+0.25 if _visible(control) else 0.0
		if float(item["visible_for"])>=0.75:
			ready.append(int(item["key"]))
			rows.erase(item)
	if ready.is_empty(): return
	if on_read.is_valid() and on_read.call(ready):
		var saver:=host.get_node_or_null("/root/SaveManager")
		if saver!=null and not saver.stage_career(host.career): push_warning("Read receipts remain in memory: career staging failed")
	if rows.is_empty(): set_process(false)

static func stamp(c: Dictionary) -> int:
	return (int(c.get("day",1))-1)*1440+clampi(int(c.get("calendar",{}).get("minute",0)),0,1439)

static func delivery(ru: bool,read: bool,at: Variant=null) -> String:
	if not read: return "Отправлено" if ru else "Sent"
	if not (at is int or at is float) or int(at)<0: return "Прочитано" if ru else "Read"
	var minute:=int(at)
	return ("Прочитано · D%d %02d:%02d" if ru else "Read · D%d %02d:%02d")%[floori(float(minute)/1440.0)+1,floori(float(posmod(minute,1440))/60.0),posmod(minute,60)]
