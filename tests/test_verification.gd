extends "res://tests/base_test.gd"
## Bağımsız doğrulama (Faz 2 + Faz 3): gün sonu özetinin tutarlılığı (gerçek UI akışı), vakaların aktif kurallara
## uygunluğu, her ihlalin İNCELE ile işaretlenebilirliği, uyarı sıfırlanması, iflas, zaman aşımı yolları.

const MAIN_SCENE := "res://scenes/main.tscn"
const SEEDS := [1, 2, 3, 7, 42, 99, 123, 2026, 31337, 555]


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	# eski davranış testleri İNCELE'nin açık olduğunu varsayar
	main.career.inspect_unlocked = true
	main.work_area.set_inspect_unlocked(true)
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


## Gün N'yi (tohumlu vakalarla) hazırlar. Kariyer gün numarası zaten doğru olmalı.
func _seed_day(main: Control, seed_value: int) -> void:
	main.day = main.career.start_day(seed_value)
	main.device_strip.update_info(main.day, main.career.day_number)


func _start_shift(main: Control) -> void:
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()


func _arrive(main: Control) -> void:
	main._kill_tween()
	main._on_vehicle_arrived()


func _leave(main: Control) -> void:
	main._kill_tween()
	main._on_vehicle_left()


## Aracı doğru karara bağlar (gerekirse İNCELE ile işaretleyip GEÇME). Dönüş: işaretlenebildi mi.
func _decide_correctly(main: Control) -> bool:
	var wa: WorkArea = main.work_area
	var c: VehicleCase = main.day.current_case()
	var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
	if verdict["pass"]:
		assert_true(wa.reject_button.disabled, "temiz araçta GEÇME kapalı olmalı")
		wa.pass_button.pressed.emit()
		return true
	var reason: String = verdict["reasons"][0]
	if reason == VehicleCase.REASON_HIDDEN:
		assert_false(wa.inspect._targets.has(RuleChecker.FIELD_XRAY_CONTENT), "TARA'dan önce xray hedefi yok")
		wa.scan()
	wa.open_all_documents()
	wa.set_inspect(true)
	for pair in RuleChecker.PAIRS:
		if pair[2] == reason:
			wa.inspect.click_field(pair[0])
			wa.inspect.click_field(pair[1])
			if wa.inspect.has_flags():
				break
	var ok: bool = wa.inspect.has_flags()
	assert_true(ok, "gün %d: %s işaretlenebilmeli" % [main.career.day_number, reason])
	if not ok:
		# yine de ilerlemek için GEÇ'e bas (testi kilitlemesin)
		wa.pass_button.pressed.emit()
		return false
	assert_false(wa.reject_button.disabled, "işaret varken GEÇME açık")
	wa.reject_button.pressed.emit()
	return true


## Günü oynar. wrong_rate: ihlalli araçta yanlışlıkla GEÇ deme olasılığı (UI'dan yalnız bu yanlış mümkün).
func _play_day(main: Control, rng: RandomNumberGenerator, wrong_rate: float) -> void:
	for i in GameData.VEHICLES_PER_DAY:
		_arrive(main)
		var c: VehicleCase = main.day.current_case()
		var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
		if not verdict["pass"] and rng.randf() < wrong_rate:
			main.work_area.pass_button.pressed.emit()
		else:
			_decide_correctly(main)
		_leave(main)


func _int_after(text: String, prefix: String) -> int:
	for line in text.split("\n"):
		if line.begins_with(prefix):
			var re := RegEx.new()
			re.compile("-?\\d+")
			var m := re.search(line.substr(prefix.length()).replace("−", "-"))
			if m != null:
				return int(m.get_string())
	return -999999


# ------------------------------------------------------------------ 1. Gün sonu özeti tutarlılığı

func test_summary_consistency_real_flow() -> void:
	for seed_value in SEEDS:
		var main := _new_main()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var wrong_rate: float = [0.0, 0.5, 1.0, 0.3][seed_value % 4]
		for n in range(1, GameData.LAST_DAY + 1):
			var prev_money: int = main.career.money
			_seed_day(main, seed_value * 10 + n)
			_start_shift(main)
			_play_day(main, rng, wrong_rate)
			var d: DayState = main.day
			assert_true(d.is_finished(), "gün %d bitti" % n)
			var tag := "tohum %d gün %d" % [seed_value, n]
			assert_eq(d.correct_count + d.wrong_count, 8, tag + " 8 araç")
			assert_eq(d.penalty_total, 5 * maxi(0, d.wrong_count - 2), tag + " ceza formülü")
			assert_eq(d.money, 10 * d.correct_count - d.penalty_total, tag + " gün kazancı formülü")
			assert_eq(d.mistakes.size(), d.wrong_count, tag + " hata sayısı")
			var mistake_pen := 0
			for m in d.mistakes:
				mistake_pen += int(m["penalty"])
				for r in m["reasons"]:
					assert_true(r in d.rules, tag + " hata nedeni aktif kural değil: " + r)
			assert_eq(mistake_pen, d.penalty_total, tag + " hata cezaları toplamı")
			assert_eq(main.career.money, prev_money + d.money - GameData.DAILY_EXPENSE, tag + " kariyer parası")
			if n == GameData.LAST_DAY or main.career.game_over:
				# Son gün ya da iflas (gider 40 ₺ ile hep yanlış oynayan 2. günde iflas eder)
				assert_true(main.work_area.is_end_visible(), tag + " oyun sonu")
				break
			assert_true(main.work_area.is_summary_visible(), tag + " özet")
			var wa: WorkArea = main.work_area
			var st: String = wa.summary_label.text
			var mt: String = wa.mistakes_label.text
			var ct: String = wa.career_label.text
			assert_eq(_int_after(st, "Doğru karar:"), d.correct_count, tag + " özet doğru")
			assert_eq(_int_after(st, "Yanlış karar:"), d.wrong_count, tag + " özet yanlış")
			assert_eq(_int_after(st, "Kesilen ceza:"), d.penalty_total, tag + " özet ceza")
			assert_eq(mt.count("[−5 ₺]") * 5, d.penalty_total, tag + " hata satırı cezaları = kesilen ceza")
			assert_eq(_int_after(ct, "Gün kazancı:"), 10 * d.correct_count - d.penalty_total, tag + " özet kazanç")
			assert_eq(_int_after(ct, "Toplam para:"), main.career.money, tag + " özet toplam para")
			for r in VehicleCase.CAREER_REASONS:
				if not (r in d.rules):
					assert_false(mt.contains(VehicleCase.reason_text(r)), tag + " aktif olmayan neden listede: " + r)
			wa.restart_button.pressed.emit()
		_free_main(main)


func test_summary_money_matches_info_line() -> void:
	var main := _new_main()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_seed_day(main, 77)
	_start_shift(main)
	_play_day(main, rng, 1.0)
	assert_true(main.device_strip.money_label.text.contains("₺%d" % main.day.money), "bilgi satırı gün parası")
	assert_true(main.device_strip.money_label.text.contains("H%d" % main.day.wrong_count))
	_free_main(main)


# ------------------------------------------------------------------ 2. Üretilen vakalar (tüm günler)

func test_generated_cases_respect_active_rules() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var cs := CareerState.new()
		cs.day_number = n
		var rules: Array[String] = cs.current_rules().rules
		for s in range(0, 60):
			var d := cs.start_day(s)
			var clean := 0
			for c in d.cases:
				var tag := "gün %d tohum %d" % [n, s]
				for r in c.reasons:
					assert_true(r in rules, tag + " üretilen neden aktif değil: " + r)
				var v := RuleChecker.evaluate(c, d.today, rules)
				assert_reasons(v["reasons"], c.reasons, tag + " check = generator nedenleri")
				assert_eq(v["pass"], c.expected_pass, tag + " expected_pass")
				if c.reasons.is_empty():
					clean += 1
					assert_true(v["pass"], tag + " temiz vaka temiz olmalı")
				else:
					assert_eq(c.reasons.size(), 1, tag + " tek tutarsızlık")
				# Aktif olmayan kural alanları tutarsız yazılmamalı: kapalı kural ihlali temiz vakada yok
				if c.reasons.is_empty():
					for r in VehicleCase.CAREER_REASONS:
						assert_false(RuleChecker._violates(c, r, d.today), tag + " temiz vakada gizli ihlal: " + r)
				# tam kural setinde actual_plate-yalnız fark üretilmemeli
				if RuleChecker.is_full_rule_set(rules):
					if c.reasons.is_empty() or not (VehicleCase.REASON_PLATE in c.reasons):
						assert_eq(c.actual_plate, c.permit_plate, tag + " plaka (araç = izin)")
						assert_eq(c.actual_plate, c.bill_plate, tag + " plaka (araç = konşimento)")
			assert_eq(clean, 4, "gün %d yarısı temiz" % n)


func test_generated_clean_weight_within_tolerance_many() -> void:
	var g := CaseGenerator.new(4242, GameData.GAME_DATE, VehicleCase.CAREER_REASONS)
	for i in 3000:
		var c := g.generate_case(CaseGenerator.MODE_CLEAN)
		assert_true(RuleChecker.evaluate(c, GameData.GAME_DATE, VehicleCase.CAREER_REASONS)["pass"], "temiz vaka %d" % i)


# ------------------------------------------------------------------ 3. İşaretlenebilirlik

func test_every_violation_is_flaggable_with_day_targets() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var main := _new_main()
		main.career.day_number = n
		main._start_day()
		_start_shift(main)
		_arrive(main)
		if VehicleCase.REASON_HIDDEN in main.day.rules:
			assert_false(main.work_area.inspect._targets.has(RuleChecker.FIELD_XRAY_CONTENT), "gün %d TARA öncesi xray hedefi yok" % n)
			main.work_area.scan()
		main.work_area.open_all_documents()
		var targets: Array = main.work_area.inspect._targets.keys()
		var rules: Array[String] = main.day.rules
		for s in range(0, 40):
			var d: DayState = main.career.start_day(s * 13 + n)
			for c in d.cases:
				var tag := "gün %d tohum %d" % [n, s]
				for r in c.reasons:
					var found := false
					for pair in RuleChecker.PAIRS:
						if pair[2] == r and pair[0] in targets and pair[1] in targets:
							var cmp := RuleChecker.compare(c, pair[0], pair[1], rules, d.today)
							if cmp["comparable"] and cmp["reason"] == r:
								found = true
					assert_true(found, tag + " neden işaretlenemez: " + r)
				if c.reasons.is_empty():
					# temiz vakada hiçbir hedef çifti tutarsız dönmemeli
					for pair in RuleChecker.PAIRS:
						if pair[0] in targets and pair[1] in targets:
							assert_eq(RuleChecker.compare(c, pair[0], pair[1], rules, d.today)["reason"], "", tag + " temiz vaka işaretlendi")
		_free_main(main)


func test_registration_vehicle_type_flag_via_real_click_event() -> void:
	# 7. gün: ruhsat türü farkı scene.vehicle (araç gövdesi) hedefine gerçek tıklama olayıyla işaretlenir
	var main := _new_main()
	main.career.day_number = 7
	main._start_day()
	var found_type_fault := false
	for s in range(0, 40):
		var g := CaseGenerator.new(s, main.career.today_string(), main.career.current_rules().rules)
		var c := g.generate_case(VehicleCase.REASON_REGISTRATION)
		if c.reg_type == c.vehicle_type:
			continue
		found_type_fault = true
		var arr: Array[VehicleCase] = [c]
		main.day.start(-1, arr, main.career.current_rules().rules, main.career.today_string())
		_start_shift(main)
		_arrive(main)
		var wa: WorkArea = main.work_area
		wa.open_all_documents()
		wa.set_inspect(true)
		assert_eq(main.vehicle_hit.mouse_filter, Control.MOUSE_FILTER_STOP, "inceleme açıkken araç tıklanabilir")
		assert_true(main.vehicle_hit.size.x > 0.0 and main.vehicle_hit.size.y > 0.0, "araç hit alanı boyutlu")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = true
		wa.inspect.click_field(RuleChecker.FIELD_REG_TYPE)
		main.vehicle_hit.gui_input.emit(ev)
		assert_true(wa.inspect.has_flags(), "ruhsat türü ↔ araç işaretlendi")
		assert_eq(wa.inspect.marked_reason(), VehicleCase.REASON_REGISTRATION)
		break
	assert_true(found_type_fault, "tür farkı üreten tohum bulundu")
	_free_main(main)


func test_scene_targets_cleaned_on_new_game() -> void:
	var main := _new_main()
	main.career.day_number = 7
	main._start_day()
	assert_true(main.work_area.inspect._targets.has(RuleChecker.FIELD_SCENE_VEHICLE))
	main.career.new_game()
	main._start_day()
	var t: Array = main.work_area.inspect._targets.keys()
	assert_false(RuleChecker.FIELD_SCENE_VEHICLE in t, "1. günde araç hedefi yok")
	assert_false(RuleChecker.FIELD_SCENE_SEAL in t)
	assert_false(RuleChecker.FIELD_SCENE_SCALE in t)
	assert_eq(main.vehicle_hit.mouse_filter, Control.MOUSE_FILTER_IGNORE, "araç mouse_filter eski haline döndü")
	assert_eq(main.seal_label.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_false(main.seal_label.visible)
	_free_main(main)


# ------------------------------------------------------------------ 4. Uyarılar

func test_warning_counter_resets_next_day_and_penalty_from_third() -> void:
	var main := _new_main()
	_seed_day(main, 11)
	_start_shift(main)
	var penalties: Array[int] = []
	for i in GameData.VEHICLES_PER_DAY:
		_arrive(main)
		var c: VehicleCase = main.day.current_case()
		var before_pen: int = main.day.penalty_total
		var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
		main.work_area.pass_button.pressed.emit()  # her şeyi geçir: ihlalliler yanlış
		if not verdict["pass"]:
			penalties.append(main.day.penalty_total - before_pen)
		_leave(main)
	assert_eq(penalties, [0, 0, 5, 5], "ilk iki uyarı ücretsiz, 3. ve 4. -5")
	assert_eq(main.day.warning_count, 4)
	assert_true(main.work_area.is_summary_visible())
	main.work_area.restart_button.pressed.emit()
	assert_eq(main.day.warning_count, 0, "yeni günde uyarı sayacı sıfır")
	assert_eq(main.day.penalty_total, 0)
	assert_true(main.device_strip.money_label.text.contains("U0/2"))
	_start_shift(main)
	_arrive(main)
	var first_wrong := false
	for i in GameData.VEHICLES_PER_DAY:
		if i > 0:
			_arrive(main)
		var c2: VehicleCase = main.day.current_case()
		var v2 := RuleChecker.evaluate(c2, main.day.today, main.day.rules)
		var res: Dictionary = main.day.submit_decision(true)
		main.work_area.clear_cards()
		if not v2["pass"]:
			first_wrong = true
			assert_eq(res["warning_number"], 1)
			assert_eq(res["penalty"], 0, "yeni günün ilk uyarısı cezasız")
			break
	assert_true(first_wrong)
	_free_main(main)


# ------------------------------------------------------------------ 5. İflas

func _idle_day_timeout(main: Control) -> void:
	_start_shift(main)
	main.day.minutes = float(GameData.DAY_END_MINUTES) - 0.5
	main._process(1.0)


func test_bankruptcy_two_consecutive_negative_days() -> void:
	var main := _new_main()
	_idle_day_timeout(main)
	assert_true(main.day.is_finished())
	assert_eq(main.day.finish_cause, DayState.CAUSE_TIME_UP)
	assert_true(main.work_area.is_summary_visible(), "1. gün zaman aşımı özeti")
	assert_eq(main.career.money, -GameData.DAILY_EXPENSE)
	assert_eq(main.career.consecutive_negative_days, 1)
	assert_false(main.career.game_over)
	assert_true(main.work_area.summary_label.text.contains("Mesai bitti (17:00)"))
	main.work_area.restart_button.pressed.emit()
	assert_eq(main.career.day_number, 2)
	assert_true(main.work_area.is_bulletin_visible(), "2. gün bülteni")
	assert_false(main.work_area.is_summary_visible())
	assert_eq(main.day.minutes, float(GameData.DAY_START_MINUTES), "2. gün saat 08:00")
	assert_false(main.vehicle.visible)
	_idle_day_timeout(main)
	assert_true(main.career.game_over)
	assert_true(main.work_area.is_end_visible())
	assert_true(main.work_area.end_title.text.begins_with("İflas"))
	assert_false(main.work_area.is_summary_visible())
	assert_eq(main.career.money, -2 * GameData.DAILY_EXPENSE)
	# Yeni oyun: her şey sıfır
	main.work_area.end_button.pressed.emit()
	assert_eq(main.career.day_number, 1)
	assert_eq(main.career.money, 0)
	assert_eq(main.career.consecutive_negative_days, 0)
	assert_eq(main.career.total_correct, 0)
	assert_eq(main.career.total_wrong, 0)
	assert_false(main.career.game_over)
	assert_false(main.career.completed)
	assert_true(main.work_area.is_bulletin_visible(), "yeni oyun bülteniyle başlar")
	assert_false(main.work_area.is_end_visible())
	assert_eq(main.day.money, 0)
	assert_eq(main.day.wrong_count, 0)
	assert_eq(main.day.minutes, float(GameData.DAY_START_MINUTES))
	assert_false(main._shift_active, "yeni oyunda mesai bülten kapanana kadar başlamaz")
	_free_main(main)


func test_negative_then_positive_resets_counter() -> void:
	var main := _new_main()
	_idle_day_timeout(main)
	assert_eq(main.career.consecutive_negative_days, 1)
	main.work_area.restart_button.pressed.emit()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_seed_day(main, 5)
	_start_shift(main)
	_play_day(main, rng, 0.0)
	assert_eq(main.career.money, -GameData.DAILY_EXPENSE + 80 - GameData.DAILY_EXPENSE)
	assert_eq(main.career.consecutive_negative_days, 0, "pozitif gün sayacı sıfırlar")
	assert_false(main.career.game_over)
	assert_true(main.work_area.is_summary_visible())
	assert_true(main.work_area.career_label.text.contains("Eksi bakiye günü: 0/2"))
	_free_main(main)


func test_negative_stays_negative_still_bankrupt() -> void:
	# -30, sonra +50 net => -30+50=20 (pozitif) ama -30 sonra +20 net => -10: para hâlâ eksi => ikinci eksi gün
	var cs := CareerState.new()
	var d := DayState.new()
	d.start(1, [], VehicleCase.ALL_REASONS)
	d.money = 0
	cs.end_day(d)
	assert_eq(cs.money, -GameData.DAILY_EXPENSE)
	d.money = 20
	var rep := cs.end_day(d)
	assert_eq(rep["money"], -2 * GameData.DAILY_EXPENSE + 20, "ikinci gün eksiden başladı: -gider+20-gider")
	assert_true(rep["game_over"])


# ------------------------------------------------------------------ 6. Bülten ve zaman aşımı

func test_bulletin_does_not_tick_every_day() -> void:
	var main := _new_main()
	for n in range(1, 3):
		assert_true(main.work_area.is_bulletin_visible(), "gün %d bülten" % n)
		var t0: float = main.day.minutes
		main._process(5000.0)
		assert_eq(main.day.minutes, t0, "bülten açıkken saat akmaz (gün %d)" % n)
		assert_false(main.day.is_finished())
		if n == 2:
			break
		_start_shift(main)
		main.day.minutes = float(GameData.DAY_END_MINUTES) - 1.0
		main._process(2.0)
		assert_true(main.work_area.is_summary_visible(), "gün %d zaman aşımı özeti" % n)
		main.work_area.restart_button.pressed.emit()
		assert_eq(main.career.day_number, n + 1)
	_free_main(main)


func test_timeup_while_vehicle_leaving_defers_summary() -> void:
	var main := _new_main()
	_start_shift(main)
	_arrive(main)
	main.work_area.pass_button.pressed.emit()
	assert_true(main._leaving)
	main.day.minutes = float(GameData.DAY_END_MINUTES) - 0.5
	main._process(1.0)
	assert_true(main.day.is_finished())
	assert_false(main.work_area.is_summary_visible(), "araç çıkarken özet ertelenir")
	_leave(main)
	assert_true(main.work_area.is_summary_visible())
	assert_eq(main.career.day_number, 1)
	assert_eq(main.career.money, main.day.money - GameData.DAILY_EXPENSE, "end_day tek kez işlendi")
	main._process(1.0)
	assert_eq(main.career.money, main.day.money - GameData.DAILY_EXPENSE, "tekrar _process end_day'i yinelemez")
	assert_true(main.work_area.pass_button.disabled, "özet açıkken GEÇ kapalı")
	var idx: int = main.day.index
	main._on_decision(true, "")
	assert_eq(main.day.index, idx, "gün bitince karar işlenmez")
	main.work_area.restart_button.pressed.emit()
	assert_eq(main.career.day_number, 2)
	assert_true(main.work_area.is_bulletin_visible())
	assert_eq(main.day.index, 0)
	assert_eq(main.day.correct_count + main.day.wrong_count, 0)
	assert_false(main.day.is_finished())
	_free_main(main)


func test_timeup_with_vehicle_waiting_for_decision() -> void:
	var main := _new_main()
	main.career.day_number = 5
	main._start_day()
	_start_shift(main)
	_arrive(main)
	main.work_area.scan()
	main.work_area.set_inspect(true)
	main.day.minutes = float(GameData.DAY_END_MINUTES) - 0.5
	main._process(1.0)
	assert_true(main.work_area.is_summary_visible())
	assert_false(main.work_area.xray_card.visible, "özette X-Ray kartı kapalı")
	assert_false(main.work_area.inspect.inspect_on, "özette İNCELE kapalı")
	assert_false(main.vehicle.visible)
	main.work_area.restart_button.pressed.emit()
	assert_eq(main.career.day_number, 6)
	assert_true(main.work_area.is_bulletin_visible())
	_start_shift(main)
	_arrive(main)
	assert_false(main.work_area.xray_card.visible, "6. gün yeni araçta X-Ray kapalı")
	assert_false(main.work_area.is_scanned())
	_free_main(main)


func test_space_shortcut_ignored_during_bulletin() -> void:
	var main := _new_main()
	main.work_area.toggle_inspect()
	assert_false(main.work_area.inspect.inspect_on, "bülten açıkken İNCELE açılmaz")
	_free_main(main)


# ------------------------------------------------------------------ Kariyer sonu

func test_day7_completion_with_errors_keeps_numbers_consistent() -> void:
	var main := _new_main()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var expected_total := 0
	for n in range(1, GameData.LAST_DAY + 1):
		_seed_day(main, 900 + n)
		_start_shift(main)
		_play_day(main, rng, 0.5)
		expected_total += main.day.money - GameData.DAILY_EXPENSE
		if n < GameData.LAST_DAY:
			main.work_area.restart_button.pressed.emit()
	assert_true(main.career.completed)
	assert_false(main.career.game_over)
	assert_eq(main.career.money, expected_total)
	assert_eq(main.career.total_correct + main.career.total_wrong, 56)
	assert_true(main.work_area.end_body.text.contains("Toplam para: %d ₺" % expected_total))
	assert_true(main.work_area.end_title.text.begins_with("Oyun tamamlandı"))
	_free_main(main)
