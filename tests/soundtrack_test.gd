extends SceneTree

const Music = preload("res://scripts/soundtrack.gd")
const MusicUI = preload("res://scripts/music_settings_ui.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(Music.TRACKS.size()==34)
	assert(Music.Chill.TITLES.size()==24)
	var seen := {}
	for track in Music.TRACKS:
		assert(not seen.has(track["title"]))
		seen[track["title"]]=true
		if track.has("original"):
			assert(int(track["bpm"])>=76 and int(track["bpm"])<=116)
			continue
		var path: String = track["path"]
		assert(not seen.has(path) and ResourceLoader.exists(path))
		var stream := ResourceLoader.load(path) as AudioStreamWAV
		assert(stream!=null and stream.get_length()>20.0)
		seen[path] = true
	var instance := Music.new()
	instance.settings_path = "user://soundtrack_test_%d.cfg" % Time.get_ticks_usec()
	instance.allow_audio = false
	root.add_child(instance)
	instance.select_track(Music.TRACKS.size()-1)
	instance.next_track()
	assert(instance.track_index==0)
	instance.previous_track()
	assert(instance.track_index==Music.TRACKS.size()-1)
	instance.set_play_mode(Music.SHUFFLE)
	instance.next_track()
	assert(instance.track_index!=Music.TRACKS.size()-1)
	instance.set_play_mode(Music.REPEAT)
	instance.select_track(3)
	instance.set_music_volume(44)
	instance.set_enabled(false)
	instance.radio_position=Vector2(0.23,0.61)
	assert(instance.save_preferences())
	var restored := Music.new()
	restored.settings_path = instance.settings_path
	restored.allow_audio = false
	root.add_child(restored)
	assert(restored.track_index==3 and restored.music_volume==44 and not restored.enabled and restored.play_mode==Music.REPEAT)
	assert(restored.radio_position.is_equal_approx(Vector2(0.23,0.61)))
	var area:=Vector2(1280,720)
	var extent:=Vector2(124,36)
	var origin:=Music.MiniPlayer.dock_origin(area,extent,restored.radio_position)
	assert(Music.MiniPlayer.dock_fraction(area,extent,origin).is_equal_approx(restored.radio_position))
	assert(Music.MiniPlayer.dock_origin(area,extent,Vector2(5,-3))==Music.MiniPlayer.dock_origin(area,extent,Vector2(1,0)))
	# Real UI is bound to the permanent autoload, not an individual career.
	var ui := MusicUI.new()
	root.add_child(ui)
	var picker := ui.find_child("TrackPicker",true,false) as OptionButton
	assert(picker!=null and picker.item_count==34)
	assert(ui.find_child("MusicVolume",true,false)!=null)
	ui.free()
	var path := instance.settings_path
	instance.free()
	restored.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS: soundtrack assets, playlist and persistent settings")
	quit(0)
