extends "res://tests/base_test.gd"
## Arayüz akışı (headless): bülten -> mesai -> alan hedefleri -> kararlar -> gün sonu -> oyun sonu.
## Ana sahne ağaca eklenir; animasyonlar atlanır (tween öldürülüp doğrudan çağrılar yapılır).

const MAIN_SCENE := "res://scenes/main.tscn"

const FIELDS_BY_RULE := {
	VehicleCase.REASON_PLATE: [RuleChecker.FIELD_PERMIT_PLATE, RuleChecker.FIELD_BILL_PLATE],
	VehicleCase.REASON_EXPIRED: [RuleChecker.FIELD_PERMIT_EXPIRY, RuleChecker.FIELD_RULES_DATE],
	VehicleCase.REASON_BANNED: [RuleChecker.FIELD_BILL_CARGO, RuleChecker.FIELD_RULES_BANNED],
	VehicleCase.REASON_WEIGHT: [RuleChecker.FIELD_BILL_WEIGHT, RuleChecker.FIELD_SCENE_SCALE],
	VehicleCase.REASON_HIDDEN: [RuleChecker.FIELD_XRAY_CONTENT],
	VehicleCase.REASON_SEAL: [RuleChecker.FIELD_BILL_SEAL, RuleChecker.FIELD_SCENE_SEAL],
	VehicleCase.REASON_REGISTRATION: [
		RuleChecker.FIELD_REG_PLATE, RuleChecker.FIELD_REG_TYPE, RuleChecker.FIELD_SCENE_VEHICLE],
}


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


func _targets(main: Control) -> Array:
	return main.work_area.inspect._targets.keys()


## Bülten kapanır, ilk araç durur (animasyon atlanır).
func _begin_shift_and_arrive(main: Control) -> void:
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main._on_vehicle_arrived()


func test_bulletin_blocks_clock_and_vehicle() -> void:
	var main := _new_main()
	assert_true(main.work_area.is_bulletin_visible(), "gün başında bülten açık")
	assert_false(main.vehicle.visible, "bülten açıkken araç yok")
	var t0: float = main.day.minutes
	main._process(30.0)
	assert_eq(main.day.minutes, t0, "bülten açıkken saat akmaz")
	main.work_area.bulletin_button.pressed.emit()
	assert_false(main.work_area.is_bulletin_visible())
	assert_true(main.vehicle.visible)
	main._process(30.0)
	assert_true(main.day.minutes > t0, "mesai başlayınca saat akar")
	_free_main(main)


func test_day_targets_match_active_rules() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var main := _new_main()
		main.career.day_number = n
		main._start_day()
		_begin_shift_and_arrive(main)
		var expected: Array = []
		for r in main.day.rules:
			for f in FIELDS_BY_RULE[r]:
				expected.append(f)
		if VehicleCase.REASON_HIDDEN in main.day.rules:
			assert_false(main.work_area.xray_card.visible, "gün %d: X-Ray TARA'dan önce kapalı" % n)
			main.work_area.scan()
			assert_true(main.work_area.xray_card.visible)
		var got := _targets(main)
		got.sort()
		expected.sort()
		assert_eq(got, expected, "gün %d alan hedefleri" % n)
		if n == 1:
			assert_eq(got.size(), 2, "1. gün yalnız iki plaka")
			assert_false(main.work_area.rules_card.visible)
			assert_false(main.work_area.scan_button.visible)
		if n == 7:
			assert_eq(got.size(), 14, "7. gün hepsi")
		_free_main(main)


func test_scan_closes_on_next_vehicle() -> void:
	var main := _new_main()
	main.career.day_number = 5
	main._start_day()
	_begin_shift_and_arrive(main)
	main.work_area.scan()
	assert_true(main.work_area.is_scanned())
	main.work_area.pass_button.pressed.emit()
	assert_false(main.work_area.xray_card.visible, "karar sonrası X-Ray kartı kapanır")
	assert_false(main.work_area.is_scanned())
	_free_main(main)


## Bir aracı doğru karara bağlar (gerekirse İNCELE ile tutarsızlık işaretleyip GEÇME).
func _decide_correctly(main: Control) -> void:
	var wa: WorkArea = main.work_area
	var c: VehicleCase = main.day.current_case()
	var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
	if verdict["pass"]:
		wa.pass_button.pressed.emit()
		return
	var reason: String = verdict["reasons"][0]
	if reason == VehicleCase.REASON_HIDDEN:
		wa.scan()
	wa.set_inspect(true)
	for pair in RuleChecker.PAIRS:
		if pair[2] == reason:
			wa.inspect.click_field(pair[0])
			wa.inspect.click_field(pair[1])
			if wa.inspect.has_flags():
				break
	assert_true(wa.inspect.has_flags(), "neden %s işaretlenebilmeli" % reason)
	wa.reject_button.pressed.emit()


func test_full_career_via_ui() -> void:
	var main := _new_main()
	for n in range(1, GameData.LAST_DAY + 1):
		assert_eq(main.career.day_number, n)
		assert_true(main.work_area.is_bulletin_visible(), "gün %d bülteni" % n)
		main.work_area.bulletin_button.pressed.emit()
		for i in GameData.VEHICLES_PER_DAY:
			main._kill_tween()
			main._on_vehicle_arrived()
			_decide_correctly(main)
			main._kill_tween()
			main._on_vehicle_left()
		assert_true(main.day.is_finished(), "gün %d bitti" % n)
		assert_eq(main.day.wrong_count, 0, "gün %d hatasız" % n)
		if n < GameData.LAST_DAY:
			assert_true(main.work_area.is_summary_visible(), "gün %d özeti" % n)
			main.work_area.restart_button.pressed.emit()
	assert_true(main.work_area.is_end_visible(), "7. gün sonunda oyun tamamlandı ekranı")
	assert_true(main.career.completed)
	assert_eq(main.career.total_correct, 56)
	assert_eq(main.career.total_wrong, 0)
	assert_eq(main.career.money, 7 * (80 - GameData.DAILY_EXPENSE))
	main.work_area.end_button.pressed.emit()
	assert_eq(main.career.day_number, 1, "yeni oyun 1. günden başlar")
	assert_true(main.work_area.is_bulletin_visible())
	_free_main(main)


func test_bankruptcy_screen() -> void:
	var main := _new_main()
	main.career.money = -100
	main.career.consecutive_negative_days = 1
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main.day.finished = true
	main._show_summary()
	assert_true(main.career.game_over)
	assert_true(main.work_area.is_end_visible())
	assert_true(main.work_area.end_title.text.begins_with("İflas"))
	main.work_area.end_button.pressed.emit()
	assert_eq(main.career.money, 0)
	assert_false(main.career.game_over)
	_free_main(main)
