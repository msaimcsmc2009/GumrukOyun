class_name PauseMenu
extends Control
## Oyun içi duraklatma (Esc açar/kapatır). Açıkken `get_tree().paused` true olur: mesai saati, araçlar ve tüm tween'ler
## durur. Bu düğüm PROCESS_MODE_ALWAYS çalışır, oyun düğümleri durur. Ana Menü, bugünkü ilerlemeyi atacağı için önce onay ister.
## Sahne geçişini bu sınıf yapmaz: `main_menu_requested` sinyalini main.gd işler.

signal opened   # main: yarım kalan sürüklemeleri bırakır
signal resumed
signal main_menu_requested

var resume_button: Button
var menu_button: Button
var quit_button: Button
var confirm_yes: Button
var confirm_no: Button
var confirm_label: Label
var warning_text := "Bugünkü ilerleme kaydedilmez, gün baştan başlar."

var _menu_box: Control
var _confirm_box: Control


func _init() -> void:
	name = "PauseMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	add_child(MenuUi.dim("Dim"))
	var center := MenuUi.centered("Center")
	add_child(center)
	var p := MenuUi.panel("Panel", Vector2(760, 0))
	center.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	p.add_child(box)

	_menu_box = VBoxContainer.new()
	_menu_box.name = "MenuBox"
	_menu_box.add_theme_constant_override("separation", 18)
	box.add_child(_menu_box)
	_menu_box.add_child(MenuUi.label("Duraklatıldı", 64, MenuUi.COLOR_TITLE))
	resume_button = _button(_menu_box, "ResumeButton", "Devam", "green", close)
	menu_button = _button(_menu_box, "MenuButton", "Ana Menü", "blue", _ask_main_menu)
	quit_button = _button(_menu_box, "QuitButton", "Çıkış", "red", _on_quit)
	quit_button.visible = not OS.has_feature("web")

	_confirm_box = VBoxContainer.new()
	_confirm_box.name = "ConfirmBox"
	_confirm_box.add_theme_constant_override("separation", 26)
	_confirm_box.visible = false
	box.add_child(_confirm_box)
	confirm_label = MenuUi.label("", 34)
	confirm_label.name = "ConfirmLabel"
	_confirm_box.add_child(confirm_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	_confirm_box.add_child(row)
	confirm_yes = MenuUi.button("Ana Menüye Dön", "red", Vector2(340, 76), 30)
	confirm_yes.name = "ConfirmYesButton"
	confirm_yes.pressed.connect(_on_confirm_yes)
	row.add_child(confirm_yes)
	confirm_no = MenuUi.button("Vazgeç", "gray", Vector2(260, 76), 30)
	confirm_no.name = "ConfirmNoButton"
	confirm_no.pressed.connect(_back_to_menu_box)
	row.add_child(confirm_no)


func _button(parent: Control, node_name: String, text: String, tone: String, handler: Callable) -> Button:
	var b := MenuUi.button(text, tone, Vector2(520, 80))
	b.name = node_name
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(handler)
	parent.add_child(b)
	return b


func is_open() -> bool:
	return visible


func toggle() -> void:
	if visible:
		if _confirm_box.visible:
			_back_to_menu_box()  # onay açıkken Esc: bir adım geri
		else:
			close()
	else:
		open()


func open() -> void:
	if visible:
		return
	Sfx.play("click")
	_back_to_menu_box(false)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_tree().paused = true
	resume_button.grab_focus()
	opened.emit()


func close() -> void:
	if not visible:
		return
	Sfx.play("click")
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().paused = false
	resumed.emit()


func _ask_main_menu() -> void:
	Sfx.play("click")
	confirm_label.text = warning_text
	_menu_box.visible = false
	_confirm_box.visible = true
	confirm_no.grab_focus()


func _back_to_menu_box(play_sound: bool = true) -> void:
	if play_sound:
		Sfx.play("click")
	_confirm_box.visible = false
	_menu_box.visible = true
	if visible:
		menu_button.grab_focus()


func _on_confirm_yes() -> void:
	Sfx.play("click")
	main_menu_requested.emit()


func _on_quit() -> void:
	get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		toggle()
		get_viewport().set_input_as_handled()
