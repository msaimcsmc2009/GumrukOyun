extends "res://tests/base_test.gd"
## Uyarı sistemi: yanlış karar = uyarı; ilk 2 ücretsiz, sonrası -5 ₺; GEÇME'de işaretlenen neden kaydı.


func _case(faulty: bool) -> VehicleCase:
	var c := VehicleCase.new()
	c.actual_plate = "34 ABC 123"
	c.permit_plate = "34 ABC 123"
	c.bill_plate = "34 ABC 123" if not faulty else "06 XYZ 999"
	c.actual_weight = 1000
	c.declared_weight = 1000
	c.declared_cargo = "Meyve"
	c.permit_expiry = "2026-12-31"
	return c


func _day(n: int, faulty: bool) -> DayState:
	var arr: Array[VehicleCase] = []
	for i in n:
		arr.append(_case(faulty))
	var d := DayState.new()
	d.start(-1, arr, GameData.MVP_RULES)
	return d


func test_constants() -> void:
	assert_eq(GameData.FREE_WARNINGS_PER_DAY, 2)
	assert_eq(GameData.WARNING_PENALTY, 5)


func test_first_two_warnings_free_third_penalized() -> void:
	var d := _day(5, true)
	var r1 := d.submit_decision(true)  # ihlalli araç geçirildi
	assert_true(r1["warning"])
	assert_eq(r1["warning_number"], 1)
	assert_eq(r1["penalty"], 0)
	assert_eq(d.money, 0)
	assert_true(String(r1["message"]).begins_with("UYARI: "))
	assert_true(String(r1["message"]).contains("1/2 ücretsiz uyarı"))
	assert_true(String(r1["message"]).contains("Plaka uyuşmazlığı"))
	var r2 := d.submit_decision(true)
	assert_eq(r2["warning_number"], 2)
	assert_eq(d.money, 0)
	assert_true(String(r2["message"]).contains("2/2 ücretsiz uyarı"))
	var r3 := d.submit_decision(true)
	assert_eq(r3["warning_number"], 3)
	assert_eq(r3["penalty"], 5)
	assert_eq(d.money, -5)
	assert_true(String(r3["message"]).contains("(−5 ₺)"))
	d.submit_decision(true)
	assert_eq(d.money, -10)
	assert_eq(d.warning_count, 4)
	assert_eq(d.penalty_total, 10)
	assert_eq(d.wrong_count, 4)


func test_correct_decisions_do_not_count_as_warnings() -> void:
	var d := _day(3, true)
	var r := d.submit_decision(false)
	assert_false(r["warning"])
	assert_eq(r["warning_number"], 0)
	assert_eq(r["message"], "Doğru!")
	assert_eq(d.money, 10)
	assert_eq(d.warning_count, 0)


func test_wrong_reject_clean_vehicle_message_and_marked_reason() -> void:
	var d := _day(2, false)
	var r := d.submit_decision(false, VehicleCase.REASON_PLATE)
	assert_true(r["warning"])
	assert_eq(r["marked_reason"], VehicleCase.REASON_PLATE)
	assert_true(String(r["message"]).contains("Araç temizdi"))
	assert_true(String(r["message"]).contains("Plaka uyuşmazlığı"))  # işaretlenen nedenin neden yanlış olduğu
	assert_eq(d.mistakes[0]["marked_reason"], VehicleCase.REASON_PLATE)
	assert_eq(d.mistakes[0]["penalty"], 0)


func test_marked_reason_recorded_on_correct_reject() -> void:
	var d := _day(1, true)
	var r := d.submit_decision(false, VehicleCase.REASON_PLATE)
	assert_true(r["correct"])
	assert_eq(r["marked_reason"], VehicleCase.REASON_PLATE)
	assert_eq(d.mistakes.size(), 0)


func test_mistake_records_penalty_and_reason_text() -> void:
	var d := _day(3, true)
	for i in 3:
		d.submit_decision(true)
	assert_eq(d.mistakes.size(), 3)
	assert_eq(d.mistakes[2]["penalty"], 5)
	assert_eq(d.mistakes[0]["marked_reason"], "")
	assert_true(String(d.mistakes[2]["reason_text"]).contains("Plaka uyuşmazlığı"))


func test_restart_resets_warnings() -> void:
	var d := _day(3, true)
	for i in 3:
		d.submit_decision(true)
	d.start(-1, [_case(true)], GameData.MVP_RULES)
	assert_eq(d.warning_count, 0)
	assert_eq(d.penalty_total, 0)
	var r := d.submit_decision(true)
	assert_eq(r["warning_number"], 1)
	assert_eq(d.money, 0)
