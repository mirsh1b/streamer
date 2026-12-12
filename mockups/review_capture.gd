extends Node

# Optional screenshot capture for native review scenes only. No gameplay,
# save changes, test scenarios, simulation, or per-frame polling.
var _directory: String = ""
var _revision: String = ""
var _quit_after_capture: bool = false
var _capturing: bool = false
var _sequence: int = 0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ui-review-dir="):
			_directory=arg.trim_prefix("--ui-review-dir=")
		elif arg.begins_with("--ui-review-revision="):
			_revision=arg.trim_prefix("--ui-review-revision=")
		elif arg=="--ui-review-quit":
			_quit_after_capture=true
	if _directory.is_empty(): return
	# Review output is opt-in and must not go into project resources or user://.
	if not _directory.is_absolute_path() or _directory.begins_with("res://") or _directory.begins_with("user://"):
		push_error("UI_REVIEW: требуется абсолютный внешний каталог")
		_directory=""
		return
	_directory=_directory.simplify_path()
	var project_dir:=ProjectSettings.globalize_path("res://").simplify_path().trim_suffix("/")
	var user_dir:=ProjectSettings.globalize_path("user://").simplify_path().trim_suffix("/")
	var out_dir:=_directory.trim_suffix("/")
	if out_dir==project_dir or out_dir.begins_with(project_dir+"/") or out_dir==user_dir or out_dir.begins_with(user_dir+"/"):
		push_error("UI_REVIEW: каталог проекта и сохранений запрещён")
		_directory=""
		return
	if DisplayServer.get_name()=="headless":
		push_error("UI_REVIEW: нужен графический запуск Godot, не headless")
		_directory=""
		return
	var error:=DirAccess.make_dir_recursive_absolute(_directory)
	if error!=OK:
		push_error("UI_REVIEW: не удалось создать каталог: %s"%error)
		_directory=""
		return
	_capture.call_deferred()

func _unhandled_key_input(event: InputEvent) -> void:
	if _directory.is_empty(): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F12:
		get_viewport().set_input_as_handled()
		_capture()

func _capture() -> void:
	if _capturing or _directory.is_empty(): return
	_capturing=true
	# Wait for actual rendered frames, including Container layout.
	for i in range(3):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	var scene:=get_tree().current_scene
	if scene==null or not scene.scene_file_path.begins_with("res://mockups/"):
		push_error("UI_REVIEW: допустимы только нативные сцены mockups")
		_finish(false)
		return
	var image:=get_viewport().get_texture().get_image()
	if image==null or image.is_empty():
		push_error("UI_REVIEW: движок не вернул изображение")
		_finish(false)
		return
	var stem: String="godot-frame" if _sequence==0 else "godot-frame-%03d"%_sequence
	while FileAccess.file_exists(_directory.path_join(stem+".png")) or FileAccess.file_exists(_directory.path_join(stem+".json")):
		_sequence+=1
		stem="godot-frame-%03d"%_sequence
	var png:=_directory.path_join(stem+".png")
	if image.save_png(png)!=OK:
		push_error("UI_REVIEW: не удалось сохранить PNG")
		_finish(false)
		return
	var window:=get_window()
	var window_size:=window.size
	var logical_size:=get_viewport().get_visible_rect().size
	var metadata: Dictionary={
		"format":"next-round-native-review-v1",
		"source":"Godot ViewportTexture",
		"kind":"native_prototype",
		"scene":scene.scene_file_path,
		"revision_supplied":_revision,
		"engine":Engine.get_version_info(),
		"window_size":[window_size.x,window_size.y],
		"content_scale_factor":window.content_scale_factor,
		"content_scale_size":[window.content_scale_size.x,window.content_scale_size.y],
		"logical_viewport_size":[logical_size.x,logical_size.y],
		"image_size":[image.get_width(),image.get_height()],
		"image_file":png.get_file(),
		"image_sha256":FileAccess.get_sha256(png),
		"captured_utc":Time.get_datetime_string_from_system(true)
	}
	var report:=FileAccess.open(_directory.path_join(stem+".json"),FileAccess.WRITE)
	if report==null:
		push_error("UI_REVIEW: PNG сохранён, но паспорт недоступен")
		_finish(false)
		return
	report.store_string(JSON.stringify(metadata,"\t")+"\n")
	report.close()
	print("UI_REVIEW_CAPTURED ",JSON.stringify(metadata))
	_sequence+=1
	_finish(true)

func _finish(success: bool) -> void:
	_capturing=false
	if _quit_after_capture:
		get_tree().quit(0 if success else 1)
