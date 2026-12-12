extends RefCounted
## Presentation only: no timers for game rules, no input delay, no layout motion.
## Tweens are bound to their target and cancelled on rapid navigation.

const REVEAL := &"_nr_motion_reveal"
const ALPHA := &"_nr_motion_alpha"
const FEEDBACK := &"_nr_motion_feedback"

static func enabled(root: Node) -> bool:
	return is_instance_valid(root) and root.get("animate_pages")==true

# Locally rebuilt widgets can inherit the root's animation preference without
# holding a reference to the game controller.
static func enabled_in_tree(node: Node) -> bool:
	while is_instance_valid(node):
		if enabled(node): return true
		node=node.get_parent()
	return false

static func reset(control: Control) -> void:
	if not is_instance_valid(control) or not control.has_meta(REVEAL): return
	var old: Tween = control.get_meta(REVEAL)
	if old!=null and old.is_valid(): old.kill()
	control.modulate.a=float(control.get_meta(ALPHA,1.0))
	control.remove_meta(REVEAL)
	control.remove_meta(ALPHA)

static func reveal(control: Control, duration: float = 0.12, strength: float = 0.86) -> Tween:
	if not is_instance_valid(control) or not control.is_inside_tree() or not control.is_visible_in_tree(): return null
	reset(control)
	var alpha := control.modulate.a
	if alpha<=0.0: return null
	control.set_meta(ALPHA,alpha)
	control.modulate.a=alpha*strength
	var tween := control.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	control.set_meta(REVEAL,tween)
	tween.tween_property(control,"modulate:a",alpha,duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.finished.connect(func():
		if is_instance_valid(control) and control.has_meta(REVEAL):
			control.remove_meta(REVEAL)
			control.remove_meta(ALPHA))
	return tween

static func watch_tabs(tabs: TabContainer, root: Node) -> void:
	if tabs.has_meta(&"_nr_motion_tabs"): return
	tabs.set_meta(&"_nr_motion_tabs",true)
	tabs.tab_changed.connect(func(index: int):
		if index<0 or index>=tabs.get_tab_count(): return
		# Hidden tabs must not keep running transitions after rapid switching.
		for i in range(tabs.get_tab_count()):
			if i!=index: reset(tabs.get_tab_control(i))
		if not enabled(root) or not tabs.is_visible_in_tree(): return
		var page := tabs.get_tab_control(index)
		reveal(page,0.11,0.88))

# Animate authored content only, not the native window frame or its hit area.
# PopupMenu and native dialogs without authored content need no extra tween.
static func watch_window(window: Window, root: Node) -> void:
	if window.has_meta(&"_nr_motion_window"): return
	window.set_meta(&"_nr_motion_window",true)
	window.visibility_changed.connect(func():
		if window.visible:
			_reveal_window(window,root)
		else:
			for child in window.get_children():
				if child is Control: reset(child))
	if window.visible: _reveal_window(window,root)

static func _reveal_window(window: Window, root: Node) -> void:
	if not enabled(root): return
	for child in window.get_children():
		if child is Control and child.visible:
			reveal(child,0.12,0.84)

# Only the hovered button receives feedback. No per-button processing, no
# layout scaling and no mutation of theme resources or click handling.
static func feedback(button: Button, target: Color, duration: float = 0.075) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree(): return
	if not button.is_visible_in_tree():
		clear_feedback(button)
		return
	if button.has_meta(FEEDBACK):
		var old: Tween = button.get_meta(FEEDBACK)
		if old!=null and old.is_valid(): old.kill()
	elif button.self_modulate!=Color.WHITE:
		return # Preserve authored color effects.
	if button.self_modulate==target:
		if target==Color.WHITE and button.has_meta(FEEDBACK): button.remove_meta(FEEDBACK)
		return
	var tween := button.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	button.set_meta(FEEDBACK,tween)
	tween.tween_property(button,"self_modulate",target,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if target==Color.WHITE:
		tween.finished.connect(func():
			if is_instance_valid(button) and button.has_meta(FEEDBACK): button.remove_meta(FEEDBACK))

static func clear_feedback(button: Button) -> void:
	if not is_instance_valid(button) or not button.has_meta(FEEDBACK): return
	var old: Tween = button.get_meta(FEEDBACK)
	if old!=null and old.is_valid(): old.kill()
	button.self_modulate=Color.WHITE
	button.remove_meta(FEEDBACK)
