extends RefCounted

const META_KEY := "_nr_anchored_button_fit_driver"

var _button_ref: WeakRef
var _content_ref: WeakRef
var _padding := Vector2.ZERO
var _fit_width := false
var _floor_size := Vector2.ZERO
var _pending := false

func attach(button: Button,content: Control,padding: Vector2,fit_width: bool) -> void:
	if not is_instance_valid(button) or not is_instance_valid(content):
		return
	var previous_content := _get_content()
	if is_instance_valid(previous_content):
		_disconnect_content(previous_content)
	var previous_button := _get_button()
	if is_instance_valid(previous_button):
		if previous_button.tree_entered.is_connected(_schedule):
			previous_button.tree_entered.disconnect(_schedule)
		if previous_button.tree_exiting.is_connected(_on_button_exiting):
			previous_button.tree_exiting.disconnect(_on_button_exiting)
	_button_ref = weakref(button)
	_content_ref = weakref(content)
	_padding = padding
	_fit_width = fit_width
	_floor_size = button.custom_minimum_size
	if not content.minimum_size_changed.is_connected(_schedule):
		content.minimum_size_changed.connect(_schedule)
	if not content.resized.is_connected(_schedule):
		content.resized.connect(_schedule)
	if not content.tree_exiting.is_connected(_on_content_exiting):
		content.tree_exiting.connect(_on_content_exiting)
	if not button.tree_entered.is_connected(_schedule):
		button.tree_entered.connect(_schedule)
	if not button.tree_exiting.is_connected(_on_button_exiting):
		button.tree_exiting.connect(_on_button_exiting)
	_schedule()

func _get_button() -> Button:
	if _button_ref == null:
		return null
	return _button_ref.get_ref() as Button

func _get_content() -> Control:
	if _content_ref == null:
		return null
	return _content_ref.get_ref() as Control

func _schedule() -> void:
	if _pending:
		return
	_pending = true
	call_deferred("_apply")

func _apply() -> void:
	_pending = false
	var button := _get_button()
	var content := _get_content()
	if not is_instance_valid(button) or not is_instance_valid(content):
		return
	if not button.is_inside_tree() or button.is_queued_for_deletion():
		return
	var required := content.get_combined_minimum_size()+_padding
	var target := Vector2(maxf(_floor_size.x,required.x) if _fit_width else _floor_size.x,maxf(_floor_size.y,required.y))
	if not button.custom_minimum_size.is_equal_approx(target):
		button.custom_minimum_size = target

func _disconnect_content(content: Control) -> void:
	if content.minimum_size_changed.is_connected(_schedule):
		content.minimum_size_changed.disconnect(_schedule)
	if content.resized.is_connected(_schedule):
		content.resized.disconnect(_schedule)
	if content.tree_exiting.is_connected(_on_content_exiting):
		content.tree_exiting.disconnect(_on_content_exiting)

func _on_button_exiting() -> void:
	var button := _get_button()
	var content := _get_content()
	if is_instance_valid(content):
		_disconnect_content(content)
	if is_instance_valid(button):
		if button.tree_entered.is_connected(_schedule):
			button.tree_entered.disconnect(_schedule)
		if button.tree_exiting.is_connected(_on_button_exiting):
			button.tree_exiting.disconnect(_on_button_exiting)
		if button.has_meta(META_KEY) and button.get_meta(META_KEY)==self:
			button.remove_meta(META_KEY)
	_button_ref = null
	_content_ref = null
	_pending = false

func _on_content_exiting() -> void:
	var button := _get_button()
	var content := _get_content()
	if is_instance_valid(content):
		_disconnect_content(content)
	if is_instance_valid(button):
		if button.tree_entered.is_connected(_schedule):
			button.tree_entered.disconnect(_schedule)
		if button.tree_exiting.is_connected(_on_button_exiting):
			button.tree_exiting.disconnect(_on_button_exiting)
		if button.has_meta(META_KEY) and button.get_meta(META_KEY)==self:
			button.remove_meta(META_KEY)
	_button_ref = null
	_content_ref = null
	_pending = false
