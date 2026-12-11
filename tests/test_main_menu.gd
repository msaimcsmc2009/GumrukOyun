extends "res://tests/base_test.gd"
## Ana menü, krediler, Yeni Oyun onayı ve oyun içi duraklatma (headless). Sahne geçişi kapatılır (change_scenes = false);
## geçiş `game_requested` / `menu_requested` sinyalleri ve bayraklarla doğrulanır.

const MENU_SCENE := "res://scenes/menu.tscn"
const MAIN_SCENE := "res://scenes/main.tscn"
var SS = load("res://scripts/logic/save_system.gd")

var _game_requests: Array = []
var _menu_requests := 0


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _new_menu() -> MainMenu:
	var m: MainMenu = load(MENU_SCENE).instantiate()
	m.change_scenes = false
	_game_requests = []
	m.game_requested.connect(func(new_game: bool) -> void: _game_requests.append(new_game))
	_root().add_child(m)
	return m


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	main.change_scenes = false
	_menu_requests = 0
	main.menu_requested.connect(func() -> void: _menu_requests += 1)
	_root().add_child(main)
	return main


func _free_main(main: Control) -> void:
	_tree().paused = false
	main._kill_tween()
	main.free()


func _save_career(day_number: int, money: int) -> void:
	var c := CareerState.new()
	c.new_game()
	c.day_number = day_number
	c.money = money
	SS.save(c)


func _esc() -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	return e


# ---------------------------------------------------------------- Ana menü

func test_menu_is_main_scene() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), MENU_SCENE)


func test_title_comes_from_game_data() -> void:
	var m := _new_menu()
	assert_eq((m.find_child("Title", true, false) as Label).text, GameData.GAME_TITLE)
	m.free()


func test_continue_hidden_without_save() -> void:
	var m := _new_menu()
	assert_false(m.continue_button.visible)
	assert_false(m.continue_info.visible)
	assert_true(m.new_button.has_focus(), "kayıt yokken ilk odak Yeni Oyun")
	m.free()


func test_continue_visible_with_save_and_info() -> void:
	_save_career(3, 85)
	var m := _new_menu()
	assert_true(m.continue_button.visible)
	assert_true(m.continue_info.text.contains("Gün 3"), m.continue_info.text)
	assert_true(m.continue_info.text.contains("85 ₺"), m.continue_info.text)
	assert_true(m.continue_button.has_focus(), "kayıt varken ilk odak Devam Et")
	m.free()


func test_continue_does_not_touch_save() -> void:
	_save_career(3, 85)
	var m := _new_menu()
	m.continue_button.pressed.emit()
	assert_eq(_game_requests, [false])
	assert_true(SS.has_save())
	m.free()


func test_new_game_without_save_starts_directly() -> void:
	var m := _new_menu()
	m.new_button.pressed.emit()
	assert_eq(_game_requests, [true])
	assert_false(m.confirm_panel.visible)
	m.free()


func test_new_game_with_save_asks_confirmation() -> void:
	_save_career(4, 10)
	var m := _new_menu()
	m.new_button.pressed.emit()
	assert_true(m.confirm_panel.visible)
	assert_true(m.confirm_label.text.contains("Gün 4"), m.confirm_label.text)
	assert_eq(_game_requests.size(), 0)
	assert_true(SS.has_save())
	m.free()


func test_confirm_cancel_keeps_save() -> void:
	_save_career(4, 10)
	var m := _new_menu()
	m.new_button.pressed.emit()
	m.confirm_no.pressed.emit()
	assert_false(m.confirm_panel.visible)
	assert_true(SS.has_save())
	assert_eq(_game_requests.size(), 0)
	m.free()


func test_confirm_escape_cancels() -> void:
	_save_career(4, 10)
	var m := _new_menu()
	m.new_button.pressed.emit()
	m._input(_esc())
	assert_false(m.confirm_panel.visible)
	assert_true(SS.has_save())
	m.free()


func test_confirm_yes_deletes_save_and_starts() -> void:
	_save_career(4, 10)
	var m := _new_menu()
	m.new_button.pressed.emit()
	m.confirm_yes.pressed.emit()
	assert_false(SS.has_save())
	assert_eq(_game_requests, [true])
	m.free()


func test_credits_open_and_close() -> void:
	var m := _new_menu()
	m.credits_button.pressed.emit()
	assert_true(m.credits_panel.visible)
	var texts := ""
	for l in m.credits_panel.find_children("*", "Label", true, false):
		texts += (l as Label).text + "\n"
	assert_true(texts.contains("Muhammed Saim Çeşmeci"))
	assert_true(texts.contains("Godot"))
	assert_true(texts.contains("Pixelify Sans"))
	assert_true(texts.contains("Endesga 32"))
	m.credits_back.pressed.emit()
	assert_false(m.credits_panel.visible)
	m.credits_button.pressed.emit()
	m._input(_esc())
	assert_false(m.credits_panel.visible, "Esc krediyi kapatır")
	m.free()


# ---------------------------------------------------------------- Duraklatma

func test_pause_stops_clock_and_resume_continues() -> void:
	var main := _new_main()
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	var t0: float = main.day.minutes
	main._process(30.0)
	assert_true(main.day.minutes > t0, "duraklatmadan önce saat ilerler")
	main.pause_menu.open()
	assert_true(_tree().paused)
	var t1: float = main.day.minutes
	main._process(30.0)
	assert_eq(main.day.minutes, t1, "duraklatmada saat durur")
	main.pause_menu.resume_button.pressed.emit()
	assert_false(_tree().paused)
	main._process(30.0)
	assert_true(main.day.minutes > t1, "Devam ile saat sürer")
	_free_main(main)


func test_escape_toggles_pause() -> void:
	var main := _new_main()
	main.pause_menu._unhandled_key_input(_esc())
	assert_true(main.pause_menu.is_open())
	assert_true(_tree().paused)
	main.pause_menu._unhandled_key_input(_esc())
	assert_false(main.pause_menu.is_open())
	assert_false(_tree().paused)
	_free_main(main)


func test_pause_works_on_bulletin_and_end_screens() -> void:
	var main := _new_main()
	assert_true(main.work_area.is_bulletin_visible())
	main.pause_menu.open()
	assert_true(main.pause_menu.is_open())
	main.pause_menu.close()
	main.work_area.show_end({"game_over": true, "day_number": 2, "earned": 0, "expense": 40, "money": -50,
		"total_correct": 1, "total_wrong": 2, "completed": false})
	main.pause_menu.open()
	assert_true(main.pause_menu.is_open())
	assert_true(main.pause_menu.warning_text != "")
	_free_main(main)


func test_pause_main_menu_asks_confirmation() -> void:
	var main := _new_main()
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main.pause_menu.open()
	main.pause_menu.menu_button.pressed.emit()
	assert_eq(_menu_requests, 0, "onaydan önce ana menüye gitmez")
	assert_true(main.pause_menu.confirm_label.text.contains("gün baştan başlar"), main.pause_menu.confirm_label.text)
	main.pause_menu._unhandled_key_input(_esc())
	assert_true(main.pause_menu.is_open(), "onayda Esc yalnız onayı kapatır")
	assert_eq(_menu_requests, 0)
	main.pause_menu.menu_button.pressed.emit()
	main.pause_menu.confirm_yes.pressed.emit()
	assert_eq(_menu_requests, 1)
	assert_false(_tree().paused, "ana menüye dönerken duraklatma kalkar")
	_free_main(main)


func test_pause_cancels_stamp_drag_without_deciding() -> void:
	var main := _new_main()
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main._on_vehicle_arrived()
	var stamp: StampTool = main.work_area.pass_stamp
	assert_true(stamp.begin_drag(stamp.global_position))
	main.pause_menu.open()
	assert_false(stamp.dragging)
	assert_false(main.work_area.has_any_stamp())
	_free_main(main)


func test_end_screen_has_main_menu_button() -> void:
	var main := _new_main()
	main.work_area.show_end({"game_over": false, "day_number": 7, "earned": 50, "expense": 40, "money": 100,
		"total_correct": 40, "total_wrong": 2, "completed": true})
	assert_true(main.work_area.end_menu_button.is_visible_in_tree())
	main.work_area.end_menu_button.pressed.emit()
	assert_eq(_menu_requests, 1)
	_free_main(main)
