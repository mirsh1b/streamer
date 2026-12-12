extends Control
signal authenticated(account: String)
const Auth = preload("res://account_auth.gd")
const INK := Color("f6f7fa")
const MUTED := Color("9da6b6")
const ORANGE := Color("ff6527")
var login: LineEdit
var password: LineEdit
var submit: Button
var message: Label
var worker: Thread
var failures := 0
var retry_at := 0

func skin(bg: String, border: String, radius: int=12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color=Color(bg)
	s.border_color=Color(border)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

func card(parent: Control, rect: Rect2, bg: String, border: String, radius: int=12) -> Panel:
	var p := Panel.new()
	p.position=rect.position
	p.size=rect.size
	p.add_theme_stylebox_override("panel",skin(bg,border,radius))
	parent.add_child(p)
	return p

func text(parent: Control, value: String, rect: Rect2, px: int, color: Color=INK) -> Label:
	var l := Label.new()
	l.text=value
	l.position=rect.position
	l.size=rect.size
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func field(parent: Control, rect: Rect2, hint: String, secret: bool=false) -> LineEdit:
	var e := LineEdit.new()
	e.position=rect.position
	e.size=rect.size
	e.placeholder_text=hint
	e.secret=secret
	e.max_length=128 if secret else 32
	e.add_theme_font_size_override("font_size",22)
	for state in ["normal","read_only"]: e.add_theme_stylebox_override(state,skin("10151e","394353",9))
	e.add_theme_stylebox_override("focus",skin("151b25","ff6527",9))
	parent.add_child(e)
	return e

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color=Color("090c12")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var left := card(self,Rect2(44,44,890,840),"101722","263344",22)
	card(left,Rect2(36,38,10,46),"ff6527","ff6527",4)
	text(left,"FTL  /  PRIVATE ACCESS",Rect2(60,40,710,42),23,ORANGE)
	text(left,"FROM FACEIT",Rect2(54,130,770,90),66)
	text(left,"TO LEGEND",Rect2(54,212,770,90),66)
	text(left,"ТВОЯ КАРЬЕРА. ТВОЙ ТЕМП.",Rect2(59,323,770,40),25,MUTED)
	card(left,Rect2(58,385,774,2),"354152","354152",0)
	text(left,"01  /  РАННИЙ ДОСТУП",Rect2(58,421,730,40),20,ORANGE)
	text(left,"Новые проверенные сборки из main",Rect2(58,465,730,38),27)
	text(left,"02  /  КОНТРОЛИРУЕМЫЙ РЕЛИЗ",Rect2(58,535,730,40),20,Color("87b6f9"))
	text(left,"Обновления по отдельному разрешению",Rect2(58,579,730,38),27)
	text(left,"ИГРОВЫЕ ВЕРСИИ  /  РАЗДЕЛЬНЫЕ КАТАЛОГИ",Rect2(58,740,770,38),18,MUTED)
	var right := card(self,Rect2(960,44,644,840),"121822","303b4b",22)
	text(right,"ВХОД В ЛАУНЧЕР",Rect2(46,57,552,44),30)
	text(right,"Авторизуйтесь, чтобы открыть свой канал.",Rect2(46,110,552,38),20,MUTED)
	text(right,"ЛОГИН",Rect2(46,211,552,32),17,MUTED)
	login=field(right,Rect2(46,250,552,64),"Имя аккаунта")
	text(right,"ПАРОЛЬ",Rect2(46,339,552,32),17,MUTED)
	password=field(right,Rect2(46,378,552,64),"Введите пароль",true)
	var reveal := CheckButton.new()
	reveal.text="Показать пароль"
	reveal.position=Vector2(46,458)
	reveal.size=Vector2(290,38)
	reveal.toggled.connect(func(on: bool): password.secret=not on)
	right.add_child(reveal)
	submit=Button.new()
	submit.text="ВОЙТИ  →"
	submit.position=Vector2(46,527)
	submit.size=Vector2(552,72)
	submit.add_theme_font_size_override("font_size",26)
	submit.add_theme_stylebox_override("normal",skin("e95018","ff895c",10))
	submit.add_theme_stylebox_override("hover",skin("ff6527","ffae8b",10))
	submit.add_theme_stylebox_override("pressed",skin("a53810","ff6527",10))
	submit.add_theme_stylebox_override("disabled",skin("343b47","454e60",10))
	submit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	submit.pressed.connect(_submit)
	right.add_child(submit)
	message=text(right,"Обновление игры начнётся только после входа.",Rect2(46,620,552,65),19,MUTED)
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	card(right,Rect2(46,725,552,1),"303b4b","303b4b",0)
	text(right,"FTL LAUNCHER   /   ACCOUNT ACCESS",Rect2(46,750,552,34),16,MUTED)
	login.text_submitted.connect(func(_value: String): password.grab_focus())
	password.text_submitted.connect(func(_value: String): _submit())
	_focus_login.call_deferred()
	if not FileAccess.file_exists(Auth.config_path()):
		message.text="Нет файла доступа launcher-accounts.dat. Поместите его рядом с лаунчером."

# Preview and fixture login can be removed before the deferred focus runs.
func _focus_login() -> void:
	if is_inside_tree() and is_instance_valid(login) and login.is_inside_tree() and login.is_visible_in_tree():
		login.grab_focus()

func _submit() -> void:
	if worker!=null or Time.get_ticks_msec()<retry_at: return
	var account := login.text.strip_edges().to_lower()
	var secret := password.text
	password.clear()
	if account.is_empty() or secret.is_empty():
		message.text="Введите логин и пароль."
		return
	if not FileAccess.file_exists(Auth.config_path()):
		message.text="Файл доступа не найден. Поместите его рядом с лаунчером."
		return
	submit.disabled=true
	login.editable=false
	password.editable=false
	message.text="Проверка данных аккаунта…"
	worker=Thread.new()
	if worker.start(Callable(Auth,"verify").bind(account,secret))!=OK:
		worker=null
		_finish(false,account)
		return
	while worker.is_alive(): await get_tree().process_frame
	var accepted: bool=worker.wait_to_finish()
	worker=null
	_finish(accepted,account)

func _finish(accepted: bool, account: String) -> void:
	if accepted:
		authenticated.emit(account)
		return
	failures+=1
	var seconds := mini(30,2*failures)
	retry_at=Time.get_ticks_msec()+seconds*1000
	message.text="Неверные данные. Повторите через %d сек."%seconds
	await get_tree().create_timer(seconds).timeout
	message.text="Введите логин и пароль."
	submit.disabled=false
	login.editable=true
	password.editable=true
	password.grab_focus()

func _exit_tree() -> void:
	if worker!=null and worker.is_started(): worker.wait_to_finish()
