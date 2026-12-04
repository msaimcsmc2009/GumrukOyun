extends "res://tests/base_test.gd"

const SEEDS := 500


func _snapshot(c: VehicleCase) -> Array:
	return [c.vehicle_type, c.actual_plate, c.actual_weight, c.actual_cargo, c.hidden_item,
		c.driver_name, c.permit_plate, c.permit_expiry, c.bill_plate, c.declared_cargo,
		c.declared_weight, c.expected_pass, c.reasons]


func test_determinism_same_seed() -> void:
	for s in [0, 1, 42, 12345]:
		var a := CaseGenerator.new(s).generate_day(8)
		var b := CaseGenerator.new(s).generate_day(8)
		assert_eq(a.size(), b.size())
		for i in a.size():
			assert_eq(_snapshot(a[i]), _snapshot(b[i]), "seed %d vaka %d" % [s, i])


func test_different_seeds_differ() -> void:
	var a := CaseGenerator.new(1).generate_day(8)
	var b := CaseGenerator.new(2).generate_day(8)
	var same := true
	for i in a.size():
		if _snapshot(a[i]) != _snapshot(b[i]):
			same = false
	assert_false(same, "farklı seed'ler aynı günü üretmemeli")


func test_generate_day_count_and_clean_half() -> void:
	for s in SEEDS:
		var day := CaseGenerator.new(s).generate_day(8)
		assert_eq(day.size(), 8, "seed %d" % s)
		var clean := 0
		for c in day:
			if RuleChecker.check(c).is_empty():
				clean += 1
		assert_eq(clean, 4, "seed %d: tam 4 temiz olmalı" % s)


func test_generate_day_default_count() -> void:
	assert_eq(CaseGenerator.new(7).generate_day().size(), GameData.VEHICLES_PER_DAY)


func test_generate_day_odd_and_small_counts() -> void:
	assert_eq(CaseGenerator.new(3).generate_day(0).size(), 0)
	assert_eq(CaseGenerator.new(3).generate_day(1).size(), 1)
	assert_eq(CaseGenerator.new(3).generate_day(5).size(), 5)


func test_each_mode_yields_exact_reason() -> void:
	for mode in VehicleCase.ALL_REASONS:
		for s in SEEDS:
			var g := CaseGenerator.new(s)
			var c := g.generate_case(mode)
			assert_reasons(RuleChecker.check(c), [mode], "mod %s seed %d" % [mode, s])
			assert_reasons(c.reasons, [mode])
			assert_false(c.expected_pass)


func test_clean_mode_is_really_clean() -> void:
	for s in SEEDS:
		var c := CaseGenerator.new(s).generate_case(CaseGenerator.MODE_CLEAN)
		assert_eq(RuleChecker.check(c).size(), 0, "seed %d: %s" % [s, str(RuleChecker.check(c))])
		assert_true(c.expected_pass)
		assert_true(c.is_clean())


func test_random_mode_expectation_matches_checker() -> void:
	for s in SEEDS:
		var g := CaseGenerator.new(s)
		for k in 4:
			var c := g.generate_case(CaseGenerator.MODE_RANDOM)
			var found := RuleChecker.check(c)
			assert_reasons(found, c.reasons, "seed %d k %d" % [s, k])
			assert_eq(RuleChecker.evaluate(c)["pass"], c.expected_pass, "seed %d" % s)
			assert_true(found.size() <= 1, "en fazla 1 tutarsızlık")


func test_generate_day_expectation_matches_checker() -> void:
	for s in SEEDS:
		for c in CaseGenerator.new(s).generate_day(8):
			assert_reasons(RuleChecker.check(c), c.reasons, "seed %d" % s)
			assert_eq(c.expected_pass, c.reasons.is_empty())


func test_generated_data_sanity() -> void:
	for s in 100:
		for c in CaseGenerator.new(s).generate_day(8):
			var vt := GameData.vehicle_type_by_name(c.vehicle_type)
			assert_false(vt.is_empty(), "bilinmeyen araç türü " + c.vehicle_type)
			assert_true(c.actual_weight >= int(vt["min_weight"]) and c.actual_weight <= int(vt["max_weight"]))
			assert_true(c.declared_weight >= 1)
			assert_true(c.driver_name.contains(" "))
			assert_true(c.actual_plate != "")


func test_custom_today_respected() -> void:
	for s in 100:
		var g := CaseGenerator.new(s, "2027-03-01")
		for mode in [CaseGenerator.MODE_CLEAN, VehicleCase.REASON_EXPIRED]:
			var c := g.generate_case(mode)
			var found := RuleChecker.check(c, "2027-03-01")
			if mode == CaseGenerator.MODE_CLEAN:
				assert_eq(found.size(), 0)
			else:
				assert_reasons(found, [VehicleCase.REASON_EXPIRED])


func test_plate_fault_covers_both_documents() -> void:
	var permit_diff := false
	var bill_diff := false
	for s in SEEDS:
		var c := CaseGenerator.new(s).generate_case(VehicleCase.REASON_PLATE)
		assert_eq(c.actual_plate != c.permit_plate and c.actual_plate != c.bill_plate, false, "ikisi birden farklı olmamalı")
		if c.permit_plate != c.actual_plate:
			permit_diff = true
		if c.bill_plate != c.actual_plate:
			bill_diff = true
	assert_true(permit_diff, "izin plakası uyuşmazlığı hiç üretilmedi")
	assert_true(bill_diff, "konşimento plakası uyuşmazlığı hiç üretilmedi")
