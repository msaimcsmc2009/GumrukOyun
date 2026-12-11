class_name MainMenu
extends Control
## Ana menü: Devam Et (yalnız kayıt varken) / Yeni Oyun / Krediler / Çıkış. Krediler ve "kayıt silinecek" onayı
## aynı sahnede panel olarak açılır. Oyuna geçiş `game_requested` sinyaliyle bildirilir; `change_scenes` açıkken
## (varsayılan) ayrıca main.tscn'e geçilir (testler kapatır). Yeni Oyun, kaydı silip oyunu başlatır;
## Devam Et yalnızca oyun sahnesine geçer (main.gd kaydı kendisi yükler).

signal game_requested(new_game: bool)

const GAME_SCENE := "res://scenes/main.tscn"
const BUTTON_SIZE := Vector2(520, 84)

var change_scenes := true

var continue_button: Button
var continue_info: Label
var new_button: Button
var credits_button: Button
var quit_button: Button
var credits_panel: Control     # Krediler (karartma + panel)
var credits_back: Button
var confirm_panel: Control     # "Kayıtlı oyun silinecek" onayı
var confirm_label: Label
var confirm_yes: Button
var confirm_no: Button

var _main_box: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(Sfx.new())
	_build_background()
	_build_main_box()
	_build_credits()
	_build_confirm()
	refresh()


## Kayıt durumuna göre Devam Et'i gösterir/gizler ve ilk odağı verir.
func refresh() -> void:
	var career := SaveSystem.load_career()
	continue_button.visible = career != null
	continue_info.visible = career != null
	if career != null:
		continue_info.text = "Gün %d/%d  ·  %d ₺" % [career.day_number, GameData.LAST_DAY, career.money]
	_focus_first()


func _focus_first() -> void:
	if continue_button.visible:
		continue_button.grab_focus()
	else:
		new_button.grab_focus()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if confirm_panel.visible:
			close_confirm()
		elif credits_panel.visible:
			close_credits()
		else:
			return
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Eylemler

func _on_continue() -> void:
	Sfx.play("click")
	_start(false)


func _on_new_game() -> void:
	Sfx.play("click")
	var career := SaveSystem.load_career()
	if career == null:
		_start(true)
		return
	confirm_label.text = "Kayıtlı oyun silinecek (Gün %d). Emin misin?" % career.day_number
	confirm_panel.visible = true
	_main_box.visible = false
	confirm_no.grab_focus()  # yanlışlıkla Enter ile kayıt silinmesin


func _on_confirm_yes() -> void:
	Sfx.play("click")
	_start(true)


func close_confirm() -> void:
	Sfx.play("click")
	confirm_panel.visible = false
	_main_box.visible = true
	new_button.grab_focus()


func open_credits() -> void:
	Sfx.play("click")
	credits_panel.visible = true
	_main_box.visible = false
	credits_back.grab_focus()


func close_credits() -> void:
	Sfx.play("click")
	credits_panel.visible = false
	_main_box.visible = true
	credits_button.grab_focus()


## Oyuna geçiş. new_game: kaydı sil (main.gd kayıt bulamayıp yeni oyun başlatır).
func _start(new_game: bool) -> void:
	if new_game:
		SaveSystem.delete()
	game_requested.emit(new_game)
	if change_scenes:
		get_tree().change_scene_to_file(GAME_SCENE)


func _on_quit() -> void:
	get_tree().quit()


# ---------------------------------------------------------------- Kurulum

## Sade sahne: gökyüzü, tepeler, yol (oyun penceresiyle aynı katmanlar) ve yolda duran bir tır; üstüne hafif karartma.
func _build_background() -> void:
	var w := 1920.0
	var h := 1080.0
	var horizon := h * 0.62
	_layer("Sky", "env/close_sky", Vector2.ZERO, Vector2(w, horizon), Color(0.55, 0.70, 0.82))
	_layer("Hills", "env/close_hills", Vector2.ZERO, Vector2(w, horizon), Color(0.45, 0.58, 0.45))
	_layer("Road", "env/close_road", Vector2(0, horizon), Vector2(w, h - horizon), Color(0.12, 0.12, 0.12))
	var truck := Art.sprite("vehicle/car", "Truck")
	if truck != null:
		truck.position = Vector2(w - truck.size.x + 120.0, h - truck.size.y - 40.0)
		add_child(truck)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.05, 0.04, 0.08, 0.40)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _layer(node_name: String, art_id: String, pos: Vector2, sz: Vector2, fallback: Color) -> void:
	var s: Control = Art.sprite(art_id, node_name)
	if s == null:
		var r := ColorRect.new()
		r.name = node_name
		r.color = fallback
		s = r
	s.position = pos
	s.size = sz
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(s)


func _build_main_box() -> void:
	var center := MenuUi.centered("MainCenter")
	add_child(center)
	_main_box = VBoxContainer.new()
	_main_box.name = "MainBox"
	_main_box.add_theme_constant_override("separation", 18)
	center.add_child(_main_box)

	var title := MenuUi.label(GameData.GAME_TITLE, 120, MenuUi.COLOR_TITLE)
	title.name = "Title"
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_color_override("font_outline_color", Color(0.24, 0.15, 0.19))
	title.add_theme_constant_override("outline_size", 14)
	_main_box.add_child(title)
	var sub := MenuUi.label(GameData.GAME_SUBTITLE, 40, Color(0.99, 0.91, 0.67))
	sub.name = "Subtitle"
	sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	sub.add_theme_color_override("font_outline_color", Color(0.24, 0.15, 0.19))
	sub.add_theme_constant_override("outline_size", 8)
	_main_box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 40)
	_main_box.add_child(gap)

	continue_button = MenuUi.button("Devam Et", "green", BUTTON_SIZE)
	continue_button.name = "ContinueButton"
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	continue_button.pressed.connect(_on_continue)
	_main_box.add_child(continue_button)
	continue_info = MenuUi.label("", 28, MenuUi.COLOR_DIM)
	continue_info.name = "ContinueInfo"
	Art.use_value_font(continue_info, 28)
	_main_box.add_child(continue_info)

	new_button = _menu_button("NewButton", "Yeni Oyun", "blue", _on_new_game)
	credits_button = _menu_button("CreditsButton", "Krediler", "purple", open_credits)
	quit_button = _menu_button("QuitButton", "Çıkış", "red", _on_quit)
	quit_button.visible = not OS.has_feature("web")


func _menu_button(node_name: String, text: String, tone: String, handler: Callable) -> Button:
	var b := MenuUi.button(text, tone, BUTTON_SIZE)
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(handler)
	_main_box.add_child(b)
	return b


func _build_credits() -> void:
	credits_panel = MenuUi.centered("CreditsCenter")
	credits_panel.visible = false
	add_child(credits_panel)
	var p := MenuUi.panel("CreditsPanel", Vector2(1000, 0))
	credits_panel.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	p.add_child(box)
	box.add_child(MenuUi.label("Krediler", 64, MenuUi.COLOR_TITLE))
	box.add_child(MenuUi.label(GameData.GAME_TITLE, 44, Color(0.99, 0.91, 0.67)))
	var lines := [
		["Yapım", GameData.AUTHOR],
		["Motor", "Godot Engine (MIT lisansı)"],
		["Yazı tipleri", "Pixelify Sans ve VT323 (SIL Open Font License 1.1)"],
		["Renk paleti", "Endesga 32 (Lospec)"],
		["Görseller ve sesler", "Tüm sprite'lar ve ses efektleri bu projede koddan üretilmiştir; üçüncü taraf görsel ya da ses kullanılmamıştır."],
	]
	for l in lines:
		box.add_child(MenuUi.label(l[0], 26, MenuUi.COLOR_DIM))
		box.add_child(MenuUi.label(l[1], 32))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	box.add_child(gap)
	credits_back = MenuUi.button("Geri", "gray", Vector2(360, 76))
	credits_back.name = "CreditsBackButton"
	credits_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_back.pressed.connect(close_credits)
	box.add_child(credits_back)


func _build_confirm() -> void:
	confirm_panel = MenuUi.centered("ConfirmCenter")
	confirm_panel.visible = false
	add_child(confirm_panel)
	var p := MenuUi.panel("ConfirmPanel", Vector2(900, 0))
	confirm_panel.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 30)
	p.add_child(box)
	confirm_label = MenuUi.label("", 38)
	confirm_label.name = "ConfirmLabel"
	box.add_child(confirm_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	box.add_child(row)
	confirm_yes = MenuUi.button("Evet", "red", Vector2(300, 80))
	confirm_yes.name = "ConfirmYesButton"
	confirm_yes.pressed.connect(_on_confirm_yes)
	row.add_child(confirm_yes)
	confirm_no = MenuUi.button("Vazgeç", "gray", Vector2(300, 80))
	confirm_no.name = "ConfirmNoButton"
	confirm_no.pressed.connect(close_confirm)
	row.add_child(confirm_no)
