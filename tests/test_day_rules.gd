extends "res://tests/base_test.gd"
## DayRules Resource: 7 gün dosyası, birikimli kurallar, bülten metinleri.

const EXPECTED_NEW: Array[String] = [
	VehicleCase.REASON_PLATE, VehicleCase.REASON_EXPIRED, VehicleCase.REASON_BANNED, VehicleCase.REASON_WEIGHT,
	VehicleCase.REASON_HIDDEN, VehicleCase.REASON_SEAL, VehicleCase.REASON_REGISTRATION,
]


func test_seven_days_load() -> void:
	assert_eq(GameData.LAST_DAY, 7)
	for n in range(1, GameData.LAST_DAY + 1):
		var d := DayRules.load_day(n)
		assert_true(d != null, "gün %d yüklenmeli" % n)
		if d != null:
			assert_eq(d.day_number, n)
	assert_true(DayRules.load_day(8) == null)


func test_rules_cumulative_and_new_rule() -> void:
	var prev: Array = []
	for n in range(1, GameData.LAST_DAY + 1):
		var d := DayRules.load_day(n)
		assert_eq(d.new_rule, EXPECTED_NEW[n - 1])
		assert_eq(d.rules.size(), n)
		assert_true(d.new_rule in d.rules)
		assert_false(d.new_rule in prev, "yeni kural bir önceki günde olmamalı")
		for r in prev:
			assert_true(r in d.rules, "kurallar birikimli")
		prev = d.rules.duplicate()
	assert_reasons(DayRules.load_day(1).rules, GameData.MVP_RULES)
	assert_reasons(DayRules.load_day(7).rules, VehicleCase.CAREER_REASONS)


func test_bulletins_not_empty() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var d := DayRules.load_day(n)
		assert_ne(d.bulletin_title.strip_edges(), "")
		assert_ne(d.bulletin_text.strip_edges(), "")
