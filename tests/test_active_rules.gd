extends "res://tests/base_test.gd"
## Aktif kural mekanizması: MVP listesi (yalnız plaka, izin ↔ konşimento) ve tam gün akışı.

const MVP: Array[String] = GameData.MVP_RULES


func _case() -> VehicleCase:
	var c := VehicleCase.new()
	c.actual_plate = "34 ABC 123"
	c.permit_plate = "34 ABC 123"
	c.bill_plate = "34 ABC 123"
	c.actual_weight = 1000
	c.declared_weight = 1000
	c.declared_cargo = "Meyve"
	c.permit_expiry = "2026-12-31"
	return c


func test_mvp_rules_only_plate() -> void:
	assert_eq(GameData.MVP_RULES.size(), 1)
	assert_eq(GameData.MVP_RULES[0], VehicleCase.REASON_PLATE)


func test_checker_mvp_ignores_actual_plate() -> void:
	var c := _case()
	c.actual_plate = "06 XYZ 999"
	assert_reasons(RuleChecker.check(c, GameData.GAME_DATE, MVP), [])
	assert_reasons(RuleChecker.check(c), [VehicleCase.REASON_PLATE], "varsayılan tüm kurallar: araç plakası da bakılır")


func test_checker_mvp_permit_vs_bill() -> void:
	var c := _case()
	c.bill_plate = "06 XYZ 999"
	assert_reasons(RuleChecker.check(c, GameData.GAME_DATE, MVP), [VehicleCase.REASON_PLATE])
	var c2 := _case()
	c2.permit_plate = "06 XYZ 999"
	assert_false(RuleChecker.evaluate(c2, GameData.GAME_DATE, MVP)["pass"])


func test_checker_mvp_ignores_other_rules() -> void:
	var c := _case()
	c.declared_weight = 5000
	c.permit_expiry = "2020-01-01"
	c.declared_cargo = "Silah"
	c.hidden_item = "Silah"
	assert_true(RuleChecker.evaluate(c, GameData.GAME_DATE, MVP)["pass"])
	assert_eq(RuleChecker.check(c).size(), 4, "tüm kurallar açıkken hâlâ 4 ihlal")


func test_generator_mvp_only_plate_faults() -> void:
	for s in 20:
		for c in CaseGenerator.new(s, GameData.GAME_DATE, MVP).generate_day(8):
			assert_true(c.reasons.is_empty() or c.reasons == [VehicleCase.REASON_PLATE])
			assert_eq(c.is_clean(), c.permit_plate == c.bill_plate, "tutarsızlık yalnız izin ↔ konşimento")
			assert_eq(RuleChecker.evaluate(c, GameData.GAME_DATE, MVP)["pass"], c.expected_pass)
			# Diğer alanlar temiz kalır
			assert_true(c.hidden_item == "" and c.permit_expiry >= GameData.GAME_DATE)


func test_generator_mvp_half_clean() -> void:
	var cases := CaseGenerator.new(3, GameData.GAME_DATE, MVP).generate_day(8)
	var clean := 0
	for c in cases:
		if c.is_clean():
			clean += 1
	assert_eq(clean, 4)


func test_generator_default_unchanged_by_rules_param() -> void:
	var a := CaseGenerator.new(42).generate_day(8)
	var b := CaseGenerator.new(42, GameData.GAME_DATE, VehicleCase.ALL_REASONS).generate_day(8)
	for i in a.size():
		assert_eq(a[i].actual_plate, b[i].actual_plate)
		assert_reasons(a[i].reasons, b[i].reasons)


func test_full_day_with_mvp_rules() -> void:
	var d := DayState.new()
	d.start(11, [], GameData.MVP_RULES)
	assert_eq(d.total_vehicles(), 8)
	var expected_correct := 0
	# 8 araç: son ikisini yanlış karar ver
	for i in 8:
		var c := d.current_case()
		assert_ne(c, null)
		var want := c.permit_plate == c.bill_plate
		var res := d.submit_decision(want if i < 6 else not want)
		if i < 6:
			expected_correct += 1
			assert_true(res["correct"])
		else:
			assert_false(res["correct"])
	assert_true(d.is_finished())
	assert_eq(d.finish_cause, DayState.CAUSE_ALL_DONE)
	assert_eq(d.correct_count, 6)
	assert_eq(d.wrong_count, 2)
	assert_eq(d.money, 6 * GameData.REWARD_CORRECT - 2 * GameData.PENALTY_WRONG)
	assert_eq(d.mistakes.size(), 2)
	assert_eq(d.current_case(), null)
