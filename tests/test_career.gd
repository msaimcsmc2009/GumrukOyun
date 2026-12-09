extends "res://tests/base_test.gd"
## Faz 3a: mühür/ruhsat alanları, generator'ın gün kuralları, CareerState ve tam kariyer.

var R = RuleChecker  # sabit olamaz (headless)


func _clean_case() -> VehicleCase:
	return CaseGenerator.new(5).generate_case(CaseGenerator.MODE_CLEAN)


func test_new_reason_texts() -> void:
	assert_eq(VehicleCase.reason_text(VehicleCase.REASON_SEAL), "Mühür numarası uyuşmazlığı")
	assert_eq(VehicleCase.reason_text(VehicleCase.REASON_REGISTRATION), "Ruhsat uyuşmazlığı")
	assert_eq(VehicleCase.ALL_REASONS.size(), 5, "eski varsayılan set değişmedi")
	assert_eq(VehicleCase.CAREER_REASONS.size(), 7)


func test_clean_cases_have_consistent_extras() -> void:
	var g := CaseGenerator.new(3, GameData.GAME_DATE, VehicleCase.CAREER_REASONS)
	for i in 50:
		var c := g.generate_case(CaseGenerator.MODE_CLEAN)
		assert_ne(c.seal_number, "")
		assert_true(c.seal_number.begins_with("TR-"))
		assert_eq(c.bill_seal, c.seal_number)
		assert_eq(c.reg_plate, c.permit_plate)
		assert_eq(c.reg_type, c.vehicle_type)
		assert_reasons(R.check(c, GameData.GAME_DATE, VehicleCase.CAREER_REASONS), [])


func test_seal_fault_caught() -> void:
	var g := CaseGenerator.new(8, GameData.GAME_DATE, VehicleCase.CAREER_REASONS)
	for i in 20:
		var c := g.generate_case(VehicleCase.REASON_SEAL)
		assert_ne(c.bill_seal, c.seal_number)
		assert_reasons(R.check(c, GameData.GAME_DATE, VehicleCase.CAREER_REASONS), [VehicleCase.REASON_SEAL])
		assert_eq(R.compare(c, R.FIELD_BILL_SEAL, R.FIELD_SCENE_SEAL, VehicleCase.CAREER_REASONS)["reason"], VehicleCase.REASON_SEAL)
		assert_eq(R.compare(c, R.FIELD_SCENE_SEAL, R.FIELD_BILL_SEAL, VehicleCase.CAREER_REASONS)["reason"], VehicleCase.REASON_SEAL)


func test_registration_fault_caught_plate_and_type() -> void:
	var g := CaseGenerator.new(9, GameData.GAME_DATE, VehicleCase.CAREER_REASONS)
	var plate_n := 0
	var type_n := 0
	for i in 60:
		var c := g.generate_case(VehicleCase.REASON_REGISTRATION)
		var rules := VehicleCase.CAREER_REASONS
		assert_reasons(R.check(c, GameData.GAME_DATE, rules), [VehicleCase.REASON_REGISTRATION])
		var plate_bad := c.reg_plate != c.permit_plate
		var type_bad := c.reg_type != c.vehicle_type
		assert_true(plate_bad != type_bad, "tek çift bozuk")
		var pr: String = R.compare(c, R.FIELD_REG_PLATE, R.FIELD_PERMIT_PLATE, rules)["reason"]
		var tr: String = R.compare(c, R.FIELD_SCENE_VEHICLE, R.FIELD_REG_TYPE, rules)["reason"]
		assert_eq(pr, VehicleCase.REASON_REGISTRATION if plate_bad else "")
		assert_eq(tr, VehicleCase.REASON_REGISTRATION if type_bad else "")
		if plate_bad:
			plate_n += 1
		else:
			type_n += 1
	assert_true(plate_n > 10 and type_n > 10, "plaka ve tür yarı yarıya: %d/%d" % [plate_n, type_n])


func test_compare_inactive_rule_not_comparable() -> void:
	var c := CaseGenerator.new(1, GameData.GAME_DATE, VehicleCase.CAREER_REASONS).generate_case(VehicleCase.REASON_SEAL)
	assert_false(R.compare(c, R.FIELD_BILL_SEAL, R.FIELD_SCENE_SEAL, GameData.MVP_RULES)["comparable"])
	assert_reasons(R.check(c, GameData.GAME_DATE, GameData.MVP_RULES), [])


func test_generator_only_active_rules_each_day() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var dr := DayRules.load_day(n)
		var g := CaseGenerator.new(100 + n, GameData.GAME_DATE, dr.rules)
		for rep in 10:
			for c in g.generate_day(8):
				var found := R.check(c, GameData.GAME_DATE, dr.rules)
				assert_reasons(found, c.reasons, "gün %d" % n)
				for r in c.reasons:
					assert_true(r in dr.rules, "gün %d: aktif olmayan neden %s" % [n, r])
				# Aktif olmayan kuralların alanları temiz kalmalı (7 kuralla bakınca da ek neden çıkmamalı)
				for r in R.check(c, GameData.GAME_DATE, VehicleCase.CAREER_REASONS):
					if not (r in dr.rules):
						assert_true(false, "gün %d: pasif kural ihlali %s" % [n, r])


func test_generator_deterministic_with_new_fields() -> void:
	var a := CaseGenerator.new(77, GameData.GAME_DATE, VehicleCase.CAREER_REASONS).generate_day(8)
	var b := CaseGenerator.new(77, GameData.GAME_DATE, VehicleCase.CAREER_REASONS).generate_day(8)
	for i in 8:
		assert_eq(a[i].seal_number, b[i].seal_number)
		assert_eq(a[i].reg_plate, b[i].reg_plate)
		assert_eq(a[i].bill_seal, b[i].bill_seal)


func _day_with_money(career: CareerState, earned: int) -> DayState:
	var d := career.start_day(1)
	d.money = earned
	return d


func test_career_new_game() -> void:
	var c := CareerState.new()
	c.new_game()
	assert_eq(c.day_number, 1)
	assert_eq(c.money, 0)
	assert_eq(c.consecutive_negative_days, 0)
	assert_false(c.game_over)
	assert_false(c.completed)


func test_career_money_carries_with_expense() -> void:
	var c := CareerState.new()
	c.new_game()
	var r := c.end_day(_day_with_money(c, 80))
	assert_eq(r["earned"], 80)
	assert_eq(r["expense"], GameData.DAILY_EXPENSE)
	assert_eq(r["money"], 80 - GameData.DAILY_EXPENSE)
	assert_eq(r["day_number"], 1)
	c.next_day()
	assert_eq(c.day_number, 2)
	r = c.end_day(_day_with_money(c, 80))
	assert_eq(r["money"], 2 * (80 - GameData.DAILY_EXPENSE))


func test_career_two_negative_days_game_over() -> void:
	var c := CareerState.new()
	c.new_game()
	var r := c.end_day(_day_with_money(c, 0))  # -30
	assert_eq(r["negative_days"], 1)
	assert_false(r["game_over"])
	c.next_day()
	r = c.end_day(_day_with_money(c, 0))  # -60
	assert_eq(r["negative_days"], 2)
	assert_true(r["game_over"])
	assert_true(c.game_over)
	var before := c.day_number
	c.next_day()
	assert_eq(c.day_number, before, "game_over'da gün ilerlemez")


func test_career_negative_then_positive_resets() -> void:
	var c := CareerState.new()
	c.new_game()
	c.end_day(_day_with_money(c, 0))  # -30
	c.next_day()
	var r := c.end_day(_day_with_money(c, 80))  # +20
	assert_eq(r["negative_days"], 0)
	assert_false(r["game_over"])
	assert_eq(c.consecutive_negative_days, 0)


func test_career_dates_advance() -> void:
	var c := CareerState.new()
	c.new_game()
	var prev := ""
	for n in range(1, GameData.LAST_DAY + 1):
		var d := c.start_day(n)
		assert_eq(d.today, GameData.add_days(GameData.GAME_DATE, n - 1))
		assert_eq(d.rules.size(), n)
		assert_true(d.today > prev)
		prev = d.today
		d.money = 80
		c.end_day(d)
		c.next_day()


func test_full_career_perfect_play() -> void:
	var c := CareerState.new()
	c.new_game()
	var last := {}
	for n in range(1, GameData.LAST_DAY + 1):
		var d := c.start_day(n * 11)
		assert_eq(c.day_number, n)
		while not d.is_finished():
			var cs := d.current_case()
			var verdict := R.evaluate(cs, d.today, d.rules)
			d.submit_decision(verdict["pass"])
		assert_eq(d.correct_count, 8)
		assert_eq(d.money, 80)
		last = c.end_day(d)
		c.next_day()
	assert_true(c.completed)
	assert_false(c.game_over)
	assert_true(last["completed"])
	assert_eq(c.money, 7 * 80 - 7 * GameData.DAILY_EXPENSE)
	assert_eq(c.day_number, 7, "tamamlanınca gün ilerlemez")


func test_pairs_consistent_with_check_career_rules() -> void:
	var rules := VehicleCase.CAREER_REASONS
	var g := CaseGenerator.new(21, GameData.GAME_DATE, rules)
	for rep in 20:
		for c in g.generate_day(8):
			var found := R.check(c, GameData.GAME_DATE, rules)
			var hit := {}
			for pair in R.PAIRS:
				var r := R.compare(c, pair[0], pair[1], rules)
				assert_true(r["comparable"])
				if r["reason"] != "":
					hit[r["reason"]] = true
			for reason in found:
				assert_true(hit.has(reason), "check nedeni compare'de çıkmalı: %s" % reason)
			for reason in hit:
				assert_true(reason in found)


func test_career_totals_accumulate() -> void:
	var c := CareerState.new()
	c.new_game()
	var d := c.start_day(1)
	d.correct_count = 6
	d.wrong_count = 2
	var r := c.end_day(d)
	assert_eq(r["total_correct"], 6)
	assert_eq(r["total_wrong"], 2)
	c.next_day()
	d = c.start_day(2)
	d.correct_count = 5
	d.wrong_count = 3
	r = c.end_day(d)
	assert_eq(r["total_correct"], 11)
	assert_eq(r["total_wrong"], 5)
	c.new_game()
	assert_eq(c.total_correct, 0)
	assert_eq(c.total_wrong, 0)
