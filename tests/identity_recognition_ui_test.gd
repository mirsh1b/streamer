extends SceneTree
const RecognitionPanel=preload("res://scripts/identity_recognition_ui.gd")
class FakeHost extends RefCounted:
	var career: Dictionary={}
	var ui_language: String="ru"
	func _card(parent: Control, heading: String, subtitle: String, _height: float) -> VBoxContainer:
		var box:=VBoxContainer.new()
		parent.add_child(box)
		box.add_child(_label(heading,20,Color.WHITE,true))
		box.add_child(_label(subtitle,12,Color.WHITE,false))
		return box
	func _label(value: String, font_size: int, tint: Color, _strong: bool) -> Label:
		var label:=Label.new()
		label.text=value
		label.add_theme_font_size_override("font_size",font_size)
		label.add_theme_color_override("font_color",tint)
		return label
var checks:=0
var failures:=0
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var host:=FakeHost.new()
	var parent:=VBoxContainer.new()
	root.add_child(parent)
	host.career={"day":4,"faceit_history":[{"profile_match_id":"1"}],"profile_match_archive":{"maps":{},"identity_by_match":{}}}
	var rows: Array=[]
	var stamps: Dictionary={}
	for i in range(10):
		var id: String="npc_%d"%i
		var uid: String="uid_%d"%i
		var nick: String="Player%d"%i
		rows.append({"id":id,"name":nick,"team":int(i>=5),"role":"ENTRY"})
		stamps[id]={"account_uid":uid,"operator_id":"you" if i==0 else id,"nick":nick,"owner_id":"SECRET"}
	host.career["profile_match_archive"]["maps"]["1"]={"day":2,"map":"Mirage","scoreboard":rows}
	host.career["profile_match_archive"]["identity_by_match"]["1"]=stamps
	var before:=host.career.duplicate(true)
	RecognitionPanel.build(host,parent,{"faceit_account_uid":"uid_1"},"npc_1")
	var picker:=parent.find_child("FaceitRecognitionCandidate",true,false) as OptionButton
	check(picker!=null,"candidate picker created")
	if picker!=null:
		check(picker.item_count==9,"eight other candidates and placeholder")
		picker.select(1)
		picker.item_selected.emit(1)
		var details:=parent.find_child("FaceitRecognitionEvidence",true,false) as VBoxContainer
		check(details!=null and details.get_child_count()>=4,"selection populates evidence")
		if details!=null:
			check((details.get_child(0) as Label).text=="Одновременная игра","Russian state")
			picker.item_selected.emit(0)
			check(details.get_child_count()==0,"placeholder clears evidence")
		for i in range(picker.item_count):
			check(not picker.get_item_text(i).contains("uid_") and not picker.get_item_text(i).contains("SECRET"),"no private option data")
	check(host.career==before,"no save mutation")
	host.ui_language="en"
	var empty:=VBoxContainer.new()
	root.add_child(empty)
	RecognitionPanel.build(host,empty,{"faceit_account_uid":"unknown"},"npc_123")
	check(empty.find_child("FaceitRecognitionCandidate",true,false)==null,"unknown profile cannot compare")
	parent.queue_free()
	empty.queue_free()
	await process_frame
	print("Recognition UI: %d checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
