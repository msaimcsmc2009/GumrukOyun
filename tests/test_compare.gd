extends "res://tests/base_test.gd"
## RuleChecker.compare: alan çifti karşılaştırma.

var R = RuleChecker  # sabit olamaz (headless)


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
	return c


func test_plate_pair() -> void:
	var c := _clean()
	var r := R.compare(c, R.FIELD_PERMIT_PLATE, R.FIELD_BILL_PLATE)
	assert_true(r["comparable"])
	assert_eq(r["reason"], "")
	c.bill_plate = "06 XYZ 999"
	r = R.compare(c, R.FIELD_PERMIT_PLATE, R.FIELD_BILL_PLATE)
	assert_true(r["comparable"])
	assert_eq(r["reason"], VehicleCase.REASON_PLATE)


func test_expiry_pair() -> void:
	var c := _clean()
	assert_eq(R.compare(c, R.FIELD_PERMIT_EXPIRY, R.FIELD_RULES_DATE)["reason"], "")
	c.permit_expiry = "2026-06-14"
	var r := R.compare(c, R.FIELD_PERMIT_EXPIRY, R.FIELD_RULES_DATE)
	assert_true(r["comparable"])
	assert_eq(r["reason"], VehicleCase.REASON_EXPIRED)


func test_banned_pair() -> void:
	var c := _clean()
	assert_eq(R.compare(c, R.FIELD_BILL_CARGO, R.FIELD_RULES_BANNED)["reason"], "")
	c.declared_cargo = "Silah"
	assert_eq(R.compare(c, R.FIELD_BILL_CARGO, R.FIELD_RULES_BANNED)["reason"], VehicleCase.REASON_BANNED)


func test_weight_pair_with_tolerance() -> void:
	var c := _clean()
	c.declared_weight = 1040  # ~%3.8 sapma: tolerans içinde
	var r := R.compare(c, R.FIELD_BILL_WEIGHT, R.FIELD_SCENE_SCALE)
	assert_true(r["comparable"])
	assert_eq(r["reason"], "")
	c.declared_weight = 1300
	assert_eq(R.compare(c, R.FIELD_BILL_WEIGHT, R.FIELD_SCENE_SCALE)["reason"], VehicleCase.REASON_WEIGHT)


func test_hidden_pair() -> void:
	var c := _clean()
	assert_eq(R.compare(c, R.FIELD_XRAY_CONTENT, R.FIELD_BILL_CARGO)["reason"], "")
	c.hidden_item = "Uyuşturucu"
	var r := R.compare(c, R.FIELD_XRAY_CONTENT, R.FIELD_BILL_CARGO)
	assert_true(r["comparable"])
	assert_eq(r["reason"], VehicleCase.REASON_HIDDEN)


func test_symmetry() -> void:
	var c := _clean()
	c.bill_plate = "06 XYZ 999"
	c.permit_expiry = "2020-01-01"
	c.declared_cargo = "Silah"
	c.declared_weight = 2000
	c.hidden_item = "Silah"
	for pair in R.PAIRS:
		if not (pair[2] in VehicleCase.ALL_REASONS):
			continue  # Faz 3 çiftleri CAREER_REASONS ile test_career.gd içinde
		var ab := R.compare(c, pair[0], pair[1])
		var ba := R.compare(c, pair[1], pair[0])
		assert_eq(ab["comparable"], ba["comparable"])
		assert_eq(ab["reason"], ba["reason"])
		assert_eq(ab["reason"], pair[2], "ihlalli vakada her çift kendi nedenini vermeli")


func test_nonsensical_pairs_not_comparable() -> void:
	var c := _clean()
	assert_false(R.compare(c, R.FIELD_PERMIT_PLATE, R.FIELD_RULES_DATE)["comparable"])
	assert_false(R.compare(c, R.FIELD_BILL_PLATE, R.FIELD_BILL_WEIGHT)["comparable"])
	assert_false(R.compare(c, R.FIELD_PERMIT_PLATE, R.FIELD_PERMIT_PLATE)["comparable"])
	assert_false(R.compare(c, "bilinmeyen", R.FIELD_BILL_PLATE)["comparable"])
	assert_false(R.compare(c, "", "")["comparable"])
	assert_eq(R.compare(c, R.FIELD_PERMIT_PLATE, R.FIELD_RULES_DATE)["reason"], "")


func test_inactive_rule_not_comparable() -> void:
	var c := _clean()
	c.bill_plate = "06 XYZ 999"
	c.permit_expiry = "2020-01-01"
	var mvp: Array = GameData.MVP_RULES
	assert_true(R.compare(c, R.FIELD_PERMIT_PLATE, R.FIELD_BILL_PLATE, mvp)["comparable"])
	var r := R.compare(c, R.FIELD_PERMIT_EXPIRY, R.FIELD_RULES_DATE, mvp)
	assert_false(r["comparable"])
	assert_eq(r["reason"], "")
	assert_false(R.compare(c, R.FIELD_BILL_WEIGHT, R.FIELD_SCENE_SCALE, mvp)["comparable"])


func test_custom_today() -> void:
	var c := _clean()
	c.permit_expiry = "2026-12-31"
	assert_eq(R.compare(c, R.FIELD_PERMIT_EXPIRY, R.FIELD_RULES_DATE, VehicleCase.ALL_REASONS, "2027-01-01")["reason"], VehicleCase.REASON_EXPIRED)


func test_is_known_field() -> void:
	assert_true(R.is_known_field(R.FIELD_SCENE_SCALE))
	assert_false(R.is_known_field("driver.name"))


## check() ile tutarlılık: check'in bulduğu her neden, ilgili çiftin compare'inde de çıkar; tutarlı çift neden vermez.
func test_consistent_with_check_on_generated_days() -> void:
	for seed_value in 30:
		for c in CaseGenerator.new(seed_value).generate_day(8):
			var found := R.check(c)
			for pair in R.PAIRS:
				if not (pair[2] in VehicleCase.ALL_REASONS):
					continue
				var r := R.compare(c, pair[0], pair[1])
				assert_true(r["comparable"])
				assert_eq(r["reason"] != "", pair[2] in found, "seed %d çift %s" % [seed_value, pair[2]])
				if r["reason"] != "":
					assert_true(r["reason"] in found)
			for reason in found:
				var hit := false
				for pair in R.PAIRS:
					if not (pair[2] in VehicleCase.ALL_REASONS):
						continue
					if pair[2] == reason and R.compare(c, pair[0], pair[1])["reason"] == reason:
						hit = true
				assert_true(hit, "check nedeni compare'de çıkmalı: %s" % reason)
