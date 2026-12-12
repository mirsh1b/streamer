extends Control
const View = preload("res://scripts/faceit_statistics_view.gd")
func _ready() -> void:
	var bg:=ColorRect.new(); bg.color=View.BG; add_child(bg); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shell:=HBoxContainer.new(); add_child(shell); shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); shell.add_theme_constant_override("separation",0)
	var rail:=PanelContainer.new(); rail.custom_minimum_size.x=176; shell.add_child(rail)
	var style:=StyleBoxFlat.new(); style.bg_color=Color("#191919"); style.content_margin_left=12; style.content_margin_right=12; style.content_margin_top=20; rail.add_theme_stylebox_override("panel",style)
	var nav:=VBoxContainer.new(); nav.add_theme_constant_override("separation",8); rail.add_child(nav)
	var logo:=Label.new(); logo.text="◢ FACEIT"; logo.add_theme_font_size_override("font_size",24); logo.add_theme_color_override("font_color",View.ORANGE); nav.add_child(logo)
	var sub:=Label.new(); sub.text="CS2 · EU CENTRAL"; sub.add_theme_color_override("font_color",View.MUTED); nav.add_child(sub)
	for title in ["Играть","Профиль","Рейтинг","Статистика","История матчей","Друзья","Поиск пати","LIVE · Матчи","Ладдер месяца","Сезон","Жалобы"]:
		var b:=Button.new(); b.text=title; b.alignment=HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y=37; nav.add_child(b); b.disabled=title!="Статистика"
		if title=="Статистика": b.add_theme_color_override("font_color",View.ORANGE)
	var scroll:=ScrollContainer.new(); scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL; scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; shell.add_child(scroll)
	var v:=View.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; scroll.add_child(v)
	v.set_data({"demo":true,"name":"xglyGod","level":3,"elo":890,"peak":948,"to_peak":58,"peak_progress":93.9,"metrics":[["МАТЧИ","49","29 W / 20 L"],["ВИНРЕЙТ","59.2%","49 исходов"],["RATING","0.85","За карьеру"],["K/D","0.86","720 K / 841 D"],["ADR","57.67","Урон за раунд"],["HS%","24.7%","Доля хедшотов"]],"trend":[635,650,630,649,669,680,654,675,704,732,707,699,680,710,734,719,750,722,756,780,800,789,820,850,831,808,843,852,874,912,932,948,933,919,893,916,895,914,924,940,914,901,868,894,890,890],"recent":[-19,13,9,22,-31,-13,-27,17,19,-13],"wins":29,"losses":20,"winrate":59.2,"form":"1.05 Rating · 1.24 K/D","change":"−23","maps":[["Mirage",26,"61.5%","0.85",".webp"],["Inferno",3,"66.7%","0.37",".png"],["Ancient",11,"54.5%","0.95",".webp"],["Nuke",7,"57.1%","0.86",".jpg"],["Anubis",2,"50.0%","1.36",".jpg"]],"records":[["Макс. убийств","36"],["Лучший рейтинг","1.81"],["MVP","4"],["Раунды","1 229"],["KAS","59.8%"],["CT / T · WR","— / —"]],"coverage":"МАКЕТ · данные из примера, кривая ELO демонстрационная · 49 / 49 подробных матчей"})
	v.section_requested.connect(func(section): notice("Демо: открыть раздел «%s»"%section))
	v.match_requested.connect(func(index): notice("Демо: открыть протокол матча %d"%(index+1)))
func notice(message: String) -> void:
	var dialog:=AcceptDialog.new(); dialog.dialog_text=message; add_child(dialog); dialog.confirmed.connect(dialog.queue_free); dialog.popup_centered()
