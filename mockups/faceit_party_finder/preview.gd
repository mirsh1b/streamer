extends Control
const View = preload("res://scripts/faceit_party_finder_view.gd")
var view: MarginContainer

func _player(id: String, nickname: String, elo: int, level: int, role: String, portrait: int) -> Dictionary:
	return {"id":id,"name":nickname,"elo":elo,"level":level,"role":role,"avatar":"res://assets/facepack/npc_%04d.webp"%portrait}

func _ready() -> void:
	var background:=ColorRect.new(); background.color=View.BG; background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(background); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view=View.new(); view.demo=true; add_child(view); view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var demo_groups := [
		{"id":"a","players":[_player("a","riceek",1038,5,"AWP",1)],"avg":1038,"wanted":"ENTRY","left":18,"reason":""},
		{"id":"b","players":[_player("b","byte77",941,4,"SUPPORT",2),_player("c","n0signal",1091,5,"RIFLER",3)],"avg":1016,"target":3,"wanted":"AWP","left":27,"reason":""},
		{"id":"closed_duo","players":[_player("closed1","Kestrel",1310,6,"IGL",3),_player("closed2","Raven",1280,6,"AWP",4)],"avg":1295,"target":2,"phase":"QUEUED","wanted":"","left":0,"reason":"Пати уже укомплектована."},
		{"id":"d","players":[_player("d","northside",1172,6,"IGL",4)],"avg":1172,"target":2,"wanted":"SUPPORT","left":9,"reason":""},
		{"id":"e","players":[_player("e","tO0RO",2525,12,"SUPPORT",5)],"avg":2525,"wanted":"RIFLER","left":34,"reason":"Слишком большая разница ELO для пати"},
		{"id":"f","players":[_player("f","m1rage",1440,7,"ENTRY",6)],"avg":1440,"wanted":"IGL","left":12,"reason":"Игрок сейчас недоступен"}
	]
	view.set_data(demo_groups,_player("you","xglyGod",890,4,"RIFLER",8))
	view.join_requested.connect(func(ids): view.show_notice("ДЕМО: запрос к контроллеру для %s. Игровое состояние не изменено."%", ".join(ids)))
	view.profile_requested.connect(func(id): view.show_notice("ДЕМО: запрос открытия профиля %s."%id))
	view.refresh_requested.connect(func(): view.set_data(demo_groups,_player("you","xglyGod",890,4,"RIFLER",8)); view.show_notice("ДЕМО: список обновлён."))
