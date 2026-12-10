extends "res://tests/base_test.gd"
## Plomba (gümrük mührü): SealRules, mühür kutusu, yük kapısına sürükle-bırak, usul hatası, anahtar (SEAL_FEATURE) kapalı akış.

const MAIN_SCENE := "res://scenes/main.tscn"


func _new_main(day_number: int = 1, inspect: bool = false) -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.career.day_number = day_number
	main.career.inspect_unlocked = inspect
	main.work_area.set_inspect_unlocked(inspect)
	main._start_day()
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


func _arrive(main: Control, type: String = "") -> void:
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	if type != "":
		main.day.current_case().vehicle_type = type
		main._apply_vehicle(main.day.current_case())  # araç görünümü yeni türe göre kurulur
	main._on_vehicle_arrived()


## Temiz (kesin GEÇ) ya da plaka uyuşmaz vakayla değiştirir.
func _force_case(main: Control, faulty: bool) -> void:
	var old: VehicleCase = main.day.current_case()
	var gen := CaseGenerator.new(11, main.day.today, main.day.rules)
	var c := gen.generate_case(VehicleCase.REASON_PLATE if faulty else CaseGenerator.MODE_CLEAN)
	c.vehicle_type = old.vehicle_type
	main.day.cases[main.day.index] = c
	var wa: WorkArea = main.work_area
	wa.clear_cards()
	wa.show_case(c, main.day.rules, main.day.today)
	wa.set_stamps_enabled(true)


## Gereken belgelerin hepsine kaşe basar (plomba takmaz).
func _stamp_required(wa: WorkArea, pass_it: bool) -> void:
	wa.desk.open_all()
	for card in wa.required_cards():
		wa.stamp_card(card, pass_it)


# ------------------------------------------------------------------ SealRules

func test_needs_seal_table() -> void:
	var dr := DayRules.load_day(2)
	for t in ["Araba", "Kamyon", "Tır"]:
		for pass_it in [true, false]:
			var want: bool = t != "Araba" and pass_it
			assert_eq(SealRules.needs_seal(dr, t, pass_it), want, "%s pass=%s" % [t, pass_it])
	var saved := GameData.SEAL_FEATURE
	GameData.SEAL_FEATURE = false
	for t in ["Araba", "Kamyon", "Tır"]:
		assert_false(SealRules.needs_seal(dr, t, true), "anahtar kapalı: plomba yok")
	assert_eq(SealRules.bulletin_line(dr, 2), "")
	assert_eq(SealRules.booklet_line(dr), "")
	GameData.SEAL_FEATURE = saved
	assert_false(SealRules.needs_seal(null, "Tır", true))


func test_day_resources_have_distinct_series() -> void:
	var seen := {}
	for d in range(1, 8):
		var dr := DayRules.load_day(d)
		assert_true(dr.seal_required, "gün %d" % d)
		assert_true(dr.seal_series != "")
		assert_false(seen.has(dr.seal_series), "seri günler arasında farklı")
		seen[dr.seal_series] = true


func test_make_choices_four_unique_one_correct_deterministic() -> void:
	for d in range(1, 8):
		var series := SealRules.series_for_day(d)
		for seed_value in [0, 1, 7, 12345, -5]:
			var a := SealRules.make_choices(series, seed_value)
			var b := SealRules.make_choices(series, seed_value)
			assert_eq(a, b, "aynı seed aynı sonuç")
			assert_eq(a.size(), 4)
			assert_eq(a.count(series), 1, "tam bir doğru")
			var uniq := {}
			for s in a:
				uniq[s] = true
			assert_eq(uniq.size(), 4, "benzersiz: %s" % str(a))
	var c := SealRules.make_choices("GM-47", 3)
	assert_true("GM-74" in c or "GN-47" in c or "GM-41" in c or "GM-48" in c or "GM-17" in c or "HM-47" in c, "sahteler benzer: %s" % str(c))


func test_bulletin_and_booklet_text() -> void:
	var d1 := SealRules.bulletin_line(DayRules.load_day(1), 1)
	assert_true(d1.contains("plomba") and d1.contains("GM-47"), d1)
	assert_eq(SealRules.bulletin_line(DayRules.load_day(2), 2), "Bugünün mühür serisi: GM-18.")
	assert_eq(SealRules.booklet_line(DayRules.load_day(3)), "Mühür serisi: GM-63")
	var main := _new_main(1)
	assert_true(main.work_area.bulletin_body.text.contains("GM-47"))
	main.career.day_number = 2
	main._start_day()
	assert_true(main.work_area.bulletin_body.text.contains("Bugünün mühür serisi: GM-18."))
	_arrive(main)
	main.work_area.open_all_documents()
	var texts: Array[String] = []
	for l in main.work_area.rules_card.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	assert_true("\n".join(texts).contains("Mühür serisi: GM-18"), "kitapçıkta seri satırı")
	_free_main(main)


# ------------------------------------------------------------------ Akış

func test_truck_pass_waits_for_seal_then_decides() -> void:
	var main := _new_main(2)
	_arrive(main, "Kamyon")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	assert_false(wa.seal_box.visible, "plomba beklenmeden kutu görünmez")
	_stamp_required(wa, true)
	assert_true(wa.is_awaiting_seal())
	assert_false(main._leaving, "kaşelerden sonra karar gönderilmez")
	assert_eq(main.day.correct_count + main.day.wrong_count, 0)
	assert_true(wa.seal_box.visible)
	assert_eq(wa.hint_label.text, SealRules.HINT)
	assert_false(wa.pass_stamp.enabled or wa.reject_stamp.enabled, "plomba beklenirken kaşeler kilitli")
	assert_eq(wa.seal_box.tags.size(), 4)
	assert_true(wa.attach_seal(wa.seal_series()))
	assert_true(main._leaving)
	assert_eq(main.day.correct_count, 1)
	assert_eq(main.day.warning_count, 0)
	assert_false(wa.seal_box.visible, "takılınca kutu kapanır")
	assert_true(main._seal_on_door != null and main._seal_on_door.get_parent() == main.vehicle, "plomba araçta")
	_free_main(main)


func test_wrong_seal_is_procedure_error_once_and_returns() -> void:
	var main := _new_main(2)
	_arrive(main, "Tır")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	_stamp_required(wa, true)
	var wrong := ""
	for tag in wa.seal_box.tags:
		if tag.series != wa.seal_series():
			wrong = tag.series
			break
	assert_true(wrong != "")
	assert_false(wa.attach_seal(wrong))
	assert_eq(main.day.warning_count, 1, "usul hatası: uyarı +1")
	assert_eq(main.day.wrong_count, 0)
	assert_true(wa.message_label.text.begins_with("Usul hatası: yanlış mühür serisi (bugün GM-18)"), wa.message_label.text)
	assert_true(wa.is_awaiting_seal(), "doğrusu takılana kadar bekler")
	assert_false(main._leaving)
	assert_false(wa.attach_seal(wrong))
	assert_eq(main.day.warning_count, 1, "araç başına en fazla 1 ceza")
	assert_eq(main.day.penalty_total, 0)
	assert_true(wa.attach_seal(wa.seal_series()))
	assert_eq(main.day.correct_count, 1)
	assert_eq(main.day.warning_count, 1)
	_free_main(main)


func test_seal_and_stamp_procedure_errors_share_one_penalty() -> void:
	var main := _new_main(2)
	_arrive(main, "Kamyon")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	wa.stamp_card(wa.permit_card, true)  # gerekmeyen belge: usul hatası
	assert_eq(main.day.warning_count, 1)
	wa.stamp_card(wa.bill_card, true)
	var wrong := ""
	for tag in wa.seal_box.tags:
		if tag.series != wa.seal_series():
			wrong = tag.series
	wa.attach_seal(wrong)
	assert_eq(main.day.warning_count, 1, "aynı araçta tek usul cezası")
	_free_main(main)


func test_drag_tag_to_door_and_outside() -> void:
	var main := _new_main(2)
	_arrive(main, "Kamyon")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	main._apply_vehicle(main.day.current_case())  # tür sonradan değiştirildi: araç görünümü yeniden kurulur
	main.vehicle.position.x = main._stop_x
	var door: Rect2 = main._door_rect()
	wa.seal_drop_rect = door
	assert_true(door.size.x > 0 and door.size.y > 0, "kamyonun yük kapısı bölgesi var")
	assert_true(Rect2(0, 0, 608, 440).encloses(door), "kapı penceredeki görünür kısımda")
	_stamp_required(wa, true)
	var good: SealTag = wa.seal_box.tag_for_series(wa.seal_series())
	# pencere dışına bırak: hiçbir şey olmaz, plomba kutuya döner
	assert_true(good.begin_drag(good.global_position + Vector2(10, 10)))
	assert_true(wa.seal_door.visible, "sürüklerken kapı vurgulanır")
	good.drag_to(wa.global_position + Vector2(1200, 300))
	good.end_drag()
	assert_false(wa.seal_door.visible)
	assert_true(wa.is_awaiting_seal())
	assert_eq(main.day.warning_count, 0, "dışarı bırakmak ceza değil")
	assert_false(main._leaving)
	good.position = good.home_position
	# kapıya bırak
	assert_true(good.begin_drag(good.global_position + Vector2(10, 10)))
	good.drag_to(wa.global_position + door.get_center() - Vector2(good.FACE_LOCAL.x - 10, good.FACE_LOCAL.y - 10))
	good.end_drag()
	assert_false(wa.is_awaiting_seal())
	assert_true(main._leaving)
	assert_eq(main.day.correct_count, 1)
	_free_main(main)


func test_car_pass_and_truck_reject_need_no_seal() -> void:
	var main := _new_main(2)
	_arrive(main, "Araba")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	_stamp_required(wa, true)
	assert_false(wa.is_awaiting_seal())
	assert_true(main._leaving, "araba GEÇ: eski akış")
	_free_main(main)
	var m2 := _new_main(2)
	_arrive(m2, "Kamyon")
	_force_case(m2, true)
	assert_true(m2.work_area.decide_by_stamps(false))
	assert_false(m2.work_area.is_awaiting_seal(), "GEÇME'de plomba yok")
	assert_true(m2.work_area.seal_series() == "")
	assert_true(m2._leaving)
	_free_main(m2)


func test_seal_box_hidden_when_next_vehicle_arrives() -> void:
	var main := _new_main(1)
	_arrive(main, "Tır")
	_force_case(main, false)
	_stamp_required(main.work_area, true)
	assert_true(main.work_area.seal_box.visible)
	main.work_area.clear_cards()
	assert_false(main.work_area.seal_box.visible)
	assert_false(main.work_area.is_awaiting_seal())
	_free_main(main)


# ------------------------------------------------------------------ Anahtar kapalı = eski akış

func test_feature_off_keeps_old_flow() -> void:
	var saved := GameData.SEAL_FEATURE
	GameData.SEAL_FEATURE = false
	var main := _new_main(2)
	assert_false(main.work_area.bulletin_body.text.contains("mühür"), main.work_area.bulletin_body.text)
	_arrive(main, "Tır")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	_stamp_required(wa, true)
	assert_false(wa.is_awaiting_seal())
	assert_false(wa.seal_box.visible)
	assert_true(main._leaving, "karar kaşelerle tamamlanır")
	assert_eq(main.day.correct_count, 1)
	var texts: Array[String] = []
	for l in wa.rules_card.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	assert_false("\n".join(texts).contains("Mühür serisi"), "kitapçıkta plomba satırı yok")
	_free_main(main)
	_play_career(false)
	GameData.SEAL_FEATURE = saved


func test_full_career_with_seals() -> void:
	_play_career(true)


## 7 günlük tam kariyer; seals=true ise kamyon/tır GEÇ plombasız karar gitmez.
func _play_career(seals: bool) -> void:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.career.inspect_unlocked = true
	main.work_area.set_inspect_unlocked(true)
	var seal_count := 0
	for n in range(1, GameData.LAST_DAY + 1):
		main.work_area.bulletin_button.pressed.emit()
		for i in GameData.VEHICLES_PER_DAY:
			main._kill_tween()
			main._on_vehicle_arrived()
			var wa: WorkArea = main.work_area
			var c: VehicleCase = main.day.current_case()
			var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
			if verdict["pass"]:
				if seals and c.vehicle_type != "Araba":
					_stamp_required(wa, true)
					assert_true(wa.is_awaiting_seal(), "gün %d %s" % [n, c.vehicle_type])
					assert_false(main._leaving)
					assert_true(wa.attach_seal(wa.seal_series()))
					seal_count += 1
				else:
					assert_true(wa.decide_by_stamps(true))
					assert_false(wa.is_awaiting_seal() or wa.seal_box.visible)
			else:
				_reject(main, verdict["reasons"][0])
			assert_true(main._leaving)
			flush_stamp_hold(main)
			main._kill_tween()
			main._on_vehicle_left()
		assert_true(main.day.is_finished())
		assert_eq(main.day.wrong_count, 0, "gün %d hatasız" % n)
		assert_eq(main.day.warning_count, 0, "gün %d usul hatası yok" % n)
		if n < GameData.LAST_DAY:
			main.work_area.restart_button.pressed.emit()
	assert_true(main.career.completed)
	assert_eq(main.career.total_correct, 56)
	if seals:
		assert_true(seal_count > 0, "kariyerde plomba takılan araç var")
	_free_main(main)


func _reject(main: Control, reason: String) -> void:
	var wa: WorkArea = main.work_area
	if reason == VehicleCase.REASON_HIDDEN:
		wa.scan()
	wa.open_all_documents()
	wa.set_inspect(true)
	for pair in RuleChecker.PAIRS:
		if pair[2] == reason:
			wa.inspect.click_field(pair[0])
			wa.inspect.click_field(pair[1])
			if wa.inspect.has_flags():
				break
	assert_true(wa.inspect.has_flags(), "neden %s işaretlenebilmeli" % reason)
	assert_true(wa.decide_by_stamps(false))
