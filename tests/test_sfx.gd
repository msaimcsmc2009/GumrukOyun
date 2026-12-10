extends "res://tests/base_test.gd"
## Ses efektleri: dosyalar var/yüklenir, bilinmeyen id sessizce yok sayılır, M ile mute, olaylar ses isteği üretir.

const MAIN_SCENE := "res://scenes/main.tscn"


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


func test_all_sound_files_load() -> void:
	for id in Sfx.IDS:
		var path: String = Sfx.DIR + id + ".wav"
		assert_true(ResourceLoader.exists(path), "dosya yok: %s" % path)
		var s := load(path) as AudioStream
		assert_true(s != null and s.get_length() > 0.02, "yüklenemedi/boş: %s" % id)


func test_unknown_id_is_ignored() -> void:
	Sfx.play("yok_boyle_bir_ses")
	Sfx.play("")
	assert_eq(Sfx.last_id, "")
	var main := _new_main()
	Sfx.play("yok_boyle_bir_ses")
	assert_true(Sfx.has_stream("click"), "ses akışları yüklenmeli")
	assert_false(Sfx.has_stream("yok_boyle_bir_ses"))
	_free_main(main)
	assert_true(Sfx.instance == null, "main silinince örnek temizlenmeli")


func test_mute_toggle_with_m_key() -> void:
	var main := _new_main()
	var was := Sfx.is_muted()
	var sfx: Sfx = Sfx.instance
	var ev := InputEventKey.new()
	ev.keycode = KEY_M
	ev.pressed = true
	sfx._unhandled_key_input(ev)
	assert_eq(Sfx.is_muted(), not was)
	sfx._unhandled_key_input(ev)
	assert_eq(Sfx.is_muted(), was)
	AudioServer.set_bus_mute(0, was)
	_free_main(main)


func test_decision_requests_stamp_sound() -> void:
	var main := _new_main()
	main.work_area.bulletin_button.pressed.emit()
	assert_eq(Sfx.last_id, "engine_arrive")
	main._kill_tween()
	main._on_vehicle_arrived()
	main.work_area.pass_button.pressed.emit()
	# damga sesi istendi; sonra karar sesleri (coin/warning gecikmeli, engine_leave anında)
	assert_true(Sfx.last_id in ["barrier", "engine_leave", "coin", "warning"], "son istek: %s" % Sfx.last_id)
	_free_main(main)
	var count := Sfx.request_count
	var wa := WorkArea.new()
	wa._on_stamp(false)
	assert_eq(Sfx.last_id, "stamp_reject")
	assert_eq(Sfx.request_count, count + 1)
	wa.free()
