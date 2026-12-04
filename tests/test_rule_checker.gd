extends "res://tests/base_test.gd"

const TODAY := "2026-06-15"


func _clean() -> VehicleCase:
	var c := VehicleCase.new()
	c.actual_plate = "34 ABC 123"
	c.permit_plate = "34 ABC 123"
	c.bill_plate = "34 ABC 123"
	c.actual_weight = 1000
	c.declared_weight = 1000
	c.declared_cargo = "Meyve"
	c.actual_cargo = "Meyve"
	c.permit_expiry = "2026-12-31"
	c.hidden_item = ""
	return c


func _check(c: VehicleCase) -> Array[String]:
	return RuleChecker.check(c, TODAY)


func test_clean_case_has_no_reasons() -> void:
	assert_eq(_check(_clean()).size(), 0)
	assert_true(RuleChecker.evaluate(_clean(), TODAY)["pass"])


func test_plate_permit_mismatch() -> void:
	var c := _clean()
	c.permit_plate = "06 XYZ 999"
	assert_reasons(_check(c), [VehicleCase.REASON_PLATE])


func test_plate_bill_mismatch() -> void:
	var c := _clean()
	c.bill_plate = "06 XYZ 999"
	assert_reasons(_check(c), [VehicleCase.REASON_PLATE])


func test_plate_permit_and_bill_match_each_other_but_not_vehicle() -> void:
	var c := _clean()
	c.permit_plate = "06 XYZ 999"
	c.bill_plate = "06 XYZ 999"
	assert_reasons(_check(c), [VehicleCase.REASON_PLATE])


func test_plate_both_differ_reports_once() -> void:
	var c := _clean()
	c.permit_plate = "06 XYZ 999"
	c.bill_plate = "35 DEF 111"
	var r := _check(c)
	assert_eq(r.count(VehicleCase.REASON_PLATE), 1)


func test_weight_exactly_at_tolerance_passes() -> void:
	var c := _clean()
	c.declared_weight = 1000
	c.actual_weight = 1050  # tam %5 -> sınır, ihlal değil
	assert_eq(_check(c).size(), 0, "tam %5 sapma ihlal sayılmamalı")
	c.actual_weight = 950
	assert_eq(_check(c).size(), 0, "tam -%5 sapma ihlal sayılmamalı")


func test_weight_just_above_tolerance_fails() -> void:
	var c := _clean()
	c.declared_weight = 1000
	c.actual_weight = 1051
	assert_reasons(_check(c), [VehicleCase.REASON_WEIGHT])
	c.actual_weight = 949
	assert_reasons(_check(c), [VehicleCase.REASON_WEIGHT])


func test_weight_just_below_tolerance_passes() -> void:
	var c := _clean()
	c.declared_weight = 1000
	c.actual_weight = 1049
	assert_eq(_check(c).size(), 0)
	c.actual_weight = 951
	assert_eq(_check(c).size(), 0)


func test_weight_large_values_boundary() -> void:
	var c := _clean()
	c.declared_weight = 20000
	c.actual_weight = 21000  # tam %5
	assert_eq(_check(c).size(), 0)
	c.actual_weight = 21001
	assert_reasons(_check(c), [VehicleCase.REASON_WEIGHT])


func test_expiry_today_is_valid() -> void:
	var c := _clean()
	c.permit_expiry = TODAY
	assert_eq(_check(c).size(), 0, "bugün biten izin hâlâ geçerli olmalı")


func test_expiry_yesterday_is_expired() -> void:
	var c := _clean()
	c.permit_expiry = "2026-06-14"
	assert_reasons(_check(c), [VehicleCase.REASON_EXPIRED])


func test_expiry_tomorrow_is_valid() -> void:
	var c := _clean()
	c.permit_expiry = "2026-06-16"
	assert_eq(_check(c).size(), 0)


func test_expiry_month_year_boundary() -> void:
	var c := _clean()
	c.permit_expiry = "2025-12-31"
	assert_reasons(_check(c), [VehicleCase.REASON_EXPIRED])
	c.permit_expiry = "2027-01-01"
	assert_eq(_check(c).size(), 0)


func test_expiry_custom_today_parameter() -> void:
	var c := _clean()
	c.permit_expiry = "2026-07-01"
	assert_eq(RuleChecker.check(c, "2026-07-01").size(), 0)
	assert_reasons(RuleChecker.check(c, "2026-07-02"), [VehicleCase.REASON_EXPIRED])


func test_banned_cargo_each() -> void:
	for b in GameData.BANNED_CARGO:
		var c := _clean()
		c.declared_cargo = b
		assert_reasons(_check(c), [VehicleCase.REASON_BANNED], b)


func test_allowed_cargo_each_is_clean() -> void:
	for a in GameData.ALLOWED_CARGO:
		var c := _clean()
		c.declared_cargo = a
		assert_eq(_check(c).size(), 0, a)


func test_hidden_contraband_each() -> void:
	for h in GameData.CONTRABAND_ITEMS:
		var c := _clean()
		c.hidden_item = h
		assert_reasons(_check(c), [VehicleCase.REASON_HIDDEN], h)


func test_multiple_faults_at_once() -> void:
	var c := _clean()
	c.permit_plate = "06 XYZ 999"
	c.actual_weight = 2000
	c.permit_expiry = "2026-01-01"
	c.declared_cargo = "Silah"
	c.hidden_item = "Uyuşturucu"
	assert_reasons(_check(c), VehicleCase.ALL_REASONS)
	assert_false(RuleChecker.evaluate(c, TODAY)["pass"])


func test_two_faults() -> void:
	var c := _clean()
	c.bill_plate = "06 XYZ 999"
	c.permit_expiry = "2026-06-01"
	assert_reasons(_check(c), [VehicleCase.REASON_PLATE, VehicleCase.REASON_EXPIRED])


func test_default_today_is_game_date() -> void:
	var c := _clean()
	c.permit_expiry = GameData.add_days(GameData.GAME_DATE, -1)
	assert_reasons(RuleChecker.check(c), [VehicleCase.REASON_EXPIRED])
	c.permit_expiry = GameData.GAME_DATE
	assert_eq(RuleChecker.check(c).size(), 0)


func test_reasons_to_text() -> void:
	assert_eq(RuleChecker.reasons_to_text([]), "")
	assert_eq(RuleChecker.reasons_to_text([VehicleCase.REASON_PLATE]), "Plaka uyuşmazlığı")
	assert_eq(RuleChecker.reasons_to_text([VehicleCase.REASON_PLATE, VehicleCase.REASON_HIDDEN]),
		"Plaka uyuşmazlığı, X-Ray'de beyan dışı yasak eşya")


func test_vehicle_case_is_clean() -> void:
	var c := VehicleCase.new()
	assert_true(c.is_clean())
	c.reasons = [VehicleCase.REASON_PLATE]
	assert_false(c.is_clean())
