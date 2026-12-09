extends "res://tests/base_test.gd"


func _case(clean: bool = true) -> VehicleCase:
	var c := VehicleCase.new()
	c.actual_plate = "34 ABC 123"
	c.permit_plate = "34 ABC 123"
	c.bill_plate = "34 ABC 123"
	c.actual_weight = 1000
	c.declared_weight = 1000
	c.declared_cargo = "Meyve"
	c.permit_expiry = "2026-12-31"
	if not clean:
		c.hidden_item = "Silah"
	return c


func _cases(flags: Array) -> Array[VehicleCase]:
	var arr: Array[VehicleCase] = []
	for f in flags:
		arr.append(_case(f))
	return arr


func _start(flags: Array) -> DayState:
	var d := DayState.new()
	d.start(-1, _cases(flags))
	return d


func test_initial_values() -> void:
	var d := DayState.new()
	d.start(1)
	assert_eq(d.time_string(), "08:00")
	assert_eq(d.money, 0)
	assert_eq(d.correct_count, 0)
	assert_eq(d.wrong_count, 0)
	assert_eq(d.mistakes.size(), 0)
	assert_eq(d.total_vehicles(), 8)
	assert_eq(d.vehicle_number(), 1)
	assert_false(d.is_finished())
	assert_eq(d.finish_cause, "")
	assert_true(d.current_case() != null)
	assert_eq(d.date_string(), "15.06.2026")


func test_correct_pass_decision() -> void:
	var d := _start([true, true])
	var r := d.submit_decision(true)
	assert_true(r["correct"])
	assert_true(r["expected_pass"])
	assert_eq(d.money, 10)
	assert_eq(d.correct_count, 1)
	assert_eq(d.wrong_count, 0)
	assert_eq(d.vehicle_number(), 2)


func test_correct_reject_decision() -> void:
	var d := _start([false, true])
	var r := d.submit_decision(false)
	assert_true(r["correct"])
	assert_false(r["expected_pass"])
	assert_eq(d.money, 10)
	assert_eq(r["reasons"], [VehicleCase.REASON_HIDDEN])


func test_wrong_decision_penalty_and_mistake_record() -> void:
	var d := _start([false, true, true])
	var r := d.submit_decision(true)  # kaçak eşyalı araç geçirildi
	assert_false(r["correct"])
	assert_eq(d.money, 0)  # ilk uyarı ücretsiz
	assert_eq(d.wrong_count, 1)
	assert_eq(d.mistakes.size(), 1)
	assert_eq(d.mistakes[0]["plate"], "34 ABC 123")
	assert_eq(d.mistakes[0]["decision_pass"], true)
	assert_eq(d.mistakes[0]["expected_pass"], false)
	assert_true(String(d.mistakes[0]["text"]).contains("X-Ray"))
	assert_true(String(r["message"]) != "")


func test_wrong_reject_of_clean_vehicle() -> void:
	var d := _start([true, true])
	var r := d.submit_decision(false)
	assert_false(r["correct"])
	assert_true(r["expected_pass"])
	assert_eq(d.money, 0)  # ilk uyarı ücretsiz
	assert_eq(d.mistakes.size(), 1)
	assert_eq(d.mistakes[0]["expected_pass"], true)


func test_money_mixed_with_free_warnings() -> void:
	var d := _start([true, false, true, false])
	d.submit_decision(false)  # yanlış: 1. uyarı, ücretsiz
	d.submit_decision(false)  # doğru +10
	d.submit_decision(false)  # yanlış: 2. uyarı, ücretsiz
	d.submit_decision(true)   # yanlış: 3. uyarı, -5
	assert_eq(d.money, 5)
	assert_eq(d.correct_count, 1)
	assert_eq(d.wrong_count, 3)
	assert_eq(d.mistakes.size(), 3)


func test_finishes_after_all_decisions() -> void:
	var d := DayState.new()
	d.start(5)
	for i in 8:
		assert_false(d.is_finished(), "karar %d öncesi bitmemeli" % i)
		var c := d.current_case()
		var exp: bool = RuleChecker.evaluate(c)["pass"]
		var r := d.submit_decision(exp)
		assert_true(r["correct"])
	assert_true(d.is_finished())
	assert_eq(d.finish_cause, DayState.CAUSE_ALL_DONE)
	assert_eq(d.money, 80)
	assert_eq(d.correct_count, 8)
	assert_true(d.current_case() == null)
	assert_eq(d.vehicle_number(), 8)


func test_tick_progress_and_time_string() -> void:
	var d := _start([true])
	d.tick(60)
	assert_eq(d.time_string(), "09:00")
	d.tick(90)
	assert_eq(d.time_string(), "10:30")
	assert_false(d.is_finished())


func test_tick_ends_day_at_17() -> void:
	var d := _start([true, true])
	d.tick(539)  # 16:59
	assert_eq(d.time_string(), "16:59")
	assert_false(d.is_finished())
	d.tick(1)
	assert_true(d.is_finished())
	assert_eq(d.finish_cause, DayState.CAUSE_TIME_UP)
	assert_eq(d.time_string(), "17:00")


func test_tick_overshoot_clamped() -> void:
	var d := _start([true])
	d.tick(100000)
	assert_true(d.is_finished())
	assert_eq(d.time_string(), "17:00")
	assert_eq(d.finish_cause, DayState.CAUSE_TIME_UP)


func test_tick_after_finish_does_nothing() -> void:
	var d := _start([true])
	d.tick(1000)
	var m := d.minutes
	d.tick(50)
	assert_eq(d.minutes, m)
	assert_eq(d.finish_cause, DayState.CAUSE_TIME_UP)


func test_decision_after_time_up_is_ignored() -> void:
	var d := _start([true, true])
	d.tick(1000)
	var r := d.submit_decision(true)
	assert_true(r["finished"])
	assert_false(r["correct"])
	assert_eq(d.money, 0)
	assert_eq(d.correct_count, 0)
	assert_eq(d.wrong_count, 0)
	assert_eq(d.mistakes.size(), 0)


func test_decision_after_all_done_is_ignored() -> void:
	var d := _start([true])
	d.submit_decision(true)
	assert_true(d.is_finished())
	var money := d.money
	var r := d.submit_decision(true)
	assert_true(r["finished"])
	assert_eq(d.money, money)
	assert_eq(d.correct_count, 1)
	assert_eq(d.finish_cause, DayState.CAUSE_ALL_DONE)


func test_finish_cause_not_overwritten() -> void:
	var d := _start([true])
	d.submit_decision(true)
	d.tick(100000)
	assert_eq(d.finish_cause, DayState.CAUSE_ALL_DONE)


func test_cases_override_deterministic() -> void:
	var d1 := _start([true, false, true])
	var d2 := _start([true, false, true])
	assert_eq(d1.total_vehicles(), 3)
	for i in 3:
		assert_eq(d1.submit_decision(true)["correct"], d2.submit_decision(true)["correct"])
	assert_eq(d1.money, d2.money)
	assert_eq(d1.money, 10 + 10)  # tek yanlış = ücretsiz uyarı
	assert_true(d1.is_finished())


func test_same_seed_same_day() -> void:
	var a := DayState.new()
	a.start(99)
	var b := DayState.new()
	b.start(99)
	for i in 8:
		assert_eq(a.cases[i].actual_plate, b.cases[i].actual_plate)
		assert_eq(a.cases[i].reasons, b.cases[i].reasons)


func test_restart_resets_state() -> void:
	var d := _start([true, false])
	d.submit_decision(false)
	d.tick(30)
	d.start(-1, _cases([true]))
	assert_eq(d.money, 0)
	assert_eq(d.wrong_count, 0)
	assert_eq(d.mistakes.size(), 0)
	assert_eq(d.time_string(), "08:00")
	assert_false(d.is_finished())
	assert_eq(d.total_vehicles(), 1)


func test_override_not_aliased() -> void:
	var arr := _cases([true, true])
	var d := DayState.new()
	d.start(-1, arr)
	arr.clear()
	assert_eq(d.total_vehicles(), 2)
