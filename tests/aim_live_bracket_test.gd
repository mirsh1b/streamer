extends SceneTree
const AimSkin=preload("res://scripts/aim_hub_ui.gd")
const Aim=preload("res://scripts/aim_hub.gd")

# Synthetic display data only: this regression never runs the match engine.
class FixtureUI extends Control:
	var ui_language="ru"
	var career: Dictionary={"player_name":"Player"}
	func _nickname_button(_id:String,caption:String,font_size:int,tint:Color) -> Button:
		var b:=Button.new()
		b.text=caption
		b.clip_text=true
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size",font_size)
		b.add_theme_color_override("font_color",tint)
		b.tooltip_text=caption
		return b

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var ui:=FixtureUI.new()
	root.add_child(ui)
	ui.size=Vector2(1280,900)
	var panel:=VBoxContainer.new()
	panel.size=Vector2(1100,800)
	panel.theme=AimSkin.platform_theme()
	ui.add_child(panel)
	for capacity in [16,32,64]:
		var roster: Array=[]
		roster.resize(capacity)
		roster.fill("")
		roster[0]="you"
		var cup: Dictionary={"id":"probe-%d"%capacity,"capacity":capacity,"roster":roster,"results":[],"status":"ACTIVE","stage":0,"display_live":false}
		var stages:=AimSkin.cup_pairs(cup)
		var path:=AimSkin.player_path(cup,stages)
		assert(path.size()==Aim.rounds_for(capacity))
		AimSkin._bracket(ui,panel,cup)
		var bracket:=panel.find_child("AimCupBracket",true,false) as Control
		assert(is_instance_valid(bracket))
		AimSkin._sync_bracket(ui,bracket,cup,stages,0)
		var target: Control=bracket.get_meta("cup_target")
		var scroll:=target.find_child("AimBracketScroll",true,false)
		var slots: Dictionary=target.get_meta("slots")
		assert(slots.size()==capacity-1)
		var minimap:=target.find_child("AimBracketMiniMap",true,false) as Control
		assert(is_instance_valid(minimap))
		var inspect:=slots["0:0"].find_child("AimInspectMatch",true,false) as Button
		assert(is_instance_valid(inspect))
		inspect.pressed.emit()
		var inspector:=bracket.find_child("AimMatchInspector",true,false) as Control
		assert(inspector.visible and bracket.get_meta("inspected_match")=="0:0")
		var untouched: Control=slots["0:1"].get_child(0)
		var changed: Control=slots["0:0"].get_child(0)
		cup["display_live"]=true
		AimSkin._sync_bracket(ui,bracket,cup,AimSkin.cup_pairs(cup),0)
		assert(target.find_child("AimBracketScroll",true,false)==scroll)
		assert(slots["0:1"].get_child(0)==untouched)
		assert(slots["0:0"].get_child(0)!=changed)
		cup["display_live"]=false
		cup["results"]=[{"stage":0,"a":"you","b":"","winner":"you","score":"—:—","bye":true}]
		cup["stage"]=1
		var ledger:=JSON.stringify(cup)
		AimSkin._sync_bracket(ui,bracket,cup,AimSkin.cup_pairs(cup),0)
		assert(JSON.stringify(cup)==ledger)
		assert(target.find_child("AimBracketScroll",true,false)==scroll)
		assert(target.find_child("AimBracketMiniMap",true,false)==minimap)
		assert(inspector.visible and bracket.get_meta("inspected_match")=="0:0")
		assert(inspector.find_children("*","Label",true,false).any(func(item):return str(item.text).contains("Карта не игралась")))
		AimSkin._sync_bracket(ui,bracket,cup,AimSkin.cup_pairs(cup),Aim.rounds_for(capacity)+1)
		assert(target.find_child("AimBracketMiniMap",true,false)==null)
		assert(target.get_meta("slots").size()==Aim.rounds_for(capacity))
		cup["results"]=[{"stage":0,"a":"you","b":"other","winner":"other","score":"4:13"}]
		assert(AimSkin.player_path(cup,AimSkin.cup_pairs(cup)).size()==1)
		var frame:=bracket.get_parent()
		panel.remove_child(frame)
		frame.queue_free()
		await process_frame
	print("PASS: live bracket keeps unchanged match cards, scroll and exact saved results for 16/32/64 entrants")
	quit()
