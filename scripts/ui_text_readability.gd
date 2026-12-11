extends Node
## Native UI typography only. No time, saves, gameplay or input handling.
## Apply once to new text controls after construction, including controls
## created by a local tab, dialog, paginated list or live widget.

const CAPTION := 13
const BODY := 15
const CONTROL_TEXT := 14
const TOOLTIP := 16
var _pending: Array[WeakRef] = []
var _scheduled := false

static func label_size(requested: int) -> int:
	return maxi(CAPTION,requested)

static func _floor(control: Control,key: String,minimum: int) -> void:
	if control.get_theme_font_size(key)<minimum:
		control.add_theme_font_size_override(key,minimum)

static func supported(node: Node) -> bool:
	return node is Label or node is Button or node is LineEdit or node is TextEdit or node is Tree or node is ItemList or node is RichTextLabel or node is TabBar or node is TabContainer or node is ProgressBar

static func polish(node: Node) -> void:
	# Very dense painted graphs and logos are intentionally not native labels.
	# Preserve larger authored sizes; never shrink text to squeeze a column.
	if node is Label:
		var label := node as Label
		var prose := label.text.length()>32 or label.text.contains("\n")
		_floor(label,"font_size",CONTROL_TEXT if prose else CAPTION)
		if prose and label.autowrap_mode!=TextServer.AUTOWRAP_OFF and label.get_theme_constant("line_spacing")<3:
			label.add_theme_constant_override("line_spacing",3)
	elif node is Button:
		var button := node as Button
		if not button.text.is_empty():
			_floor(button,"font_size",CONTROL_TEXT)
			if button.tooltip_text.is_empty():
				button.tooltip_text=button.text
	elif node is Tree:
		var tree := node as Tree
		_floor(tree,"font_size",CONTROL_TEXT)
		_floor(tree,"title_button_font_size",CAPTION)
		if tree.get_theme_constant("v_separation")<5:
			tree.add_theme_constant_override("v_separation",5)
	elif node is RichTextLabel:
		var rich := node as RichTextLabel
		for key in ["normal_font_size","bold_font_size","italics_font_size","bold_italics_font_size","mono_font_size"]:
			_floor(rich,key,CONTROL_TEXT)
	elif node is LineEdit or node is TextEdit or node is ItemList or node is TabBar or node is TabContainer:
		_floor(node as Control,"font_size",CONTROL_TEXT)
	elif node is ProgressBar:
		if node.show_percentage: _floor(node as Control,"font_size",CAPTION)

static func apply_theme(theme: Theme) -> void:
	theme.default_font_size=maxi(theme.default_font_size,BODY)
	for kind in ["Button","OptionButton","CheckButton","CheckBox","LineEdit","TextEdit","Tree","ItemList","PopupMenu","TabBar","TabContainer"]:
		theme.set_font_size("font_size",kind,CONTROL_TEXT)
	theme.set_font_size("title_button_font_size","Tree",CAPTION)
	for key in ["normal_font_size","bold_font_size","italics_font_size","bold_italics_font_size","mono_font_size"]:
		theme.set_font_size(key,"RichTextLabel",CONTROL_TEXT)
	theme.set_font_size("font_size","TooltipLabel",TOOLTIP)
	theme.set_constant("line_spacing","TooltipLabel",4)
	theme.set_font_size("title_font_size","Window",BODY)

func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(node: Node) -> void:
	var root := get_parent()
	if root==null or not supported(node) or not root.is_ancestor_of(node): return
	_pending.append(weakref(node))
	if _scheduled: return
	_scheduled=true
	call_deferred("_flush")

func _flush() -> void:
	_scheduled=false
	var root := get_parent()
	var batch := _pending
	_pending=[]
	if root==null: return
	for item in batch:
		var node = item.get_ref()
		if is_instance_valid(node) and node.is_inside_tree() and root.is_ancestor_of(node):
			polish(node)
