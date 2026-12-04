extends "res://tests/base_test.gd"


func test_add_days_basic() -> void:
	assert_eq(GameData.add_days("2026-06-15", 0), "2026-06-15")
	assert_eq(GameData.add_days("2026-06-15", 1), "2026-06-16")
	assert_eq(GameData.add_days("2026-06-15", -1), "2026-06-14")


func test_add_days_month_boundary() -> void:
	assert_eq(GameData.add_days("2026-06-30", 1), "2026-07-01")
	assert_eq(GameData.add_days("2026-07-01", -1), "2026-06-30")
	assert_eq(GameData.add_days("2026-01-31", 1), "2026-02-01")
	assert_eq(GameData.add_days("2026-03-01", -1), "2026-02-28")


func test_add_days_year_boundary() -> void:
	assert_eq(GameData.add_days("2026-12-31", 1), "2027-01-01")
	assert_eq(GameData.add_days("2027-01-01", -1), "2026-12-31")
	assert_eq(GameData.add_days("2026-06-15", 365), "2027-06-15")


func test_add_days_february() -> void:
	assert_eq(GameData.add_days("2026-02-28", 1), "2026-03-01")  # 2026 artık yıl değil
	assert_eq(GameData.add_days("2028-02-28", 1), "2028-02-29")  # 2028 artık yıl
	assert_eq(GameData.add_days("2028-02-29", 1), "2028-03-01")
	assert_eq(GameData.add_days("2028-03-01", -1), "2028-02-29")
	assert_eq(GameData.add_days("2100-02-28", 1), "2100-03-01")  # 2100 artık yıl değil


func test_add_days_large() -> void:
	assert_eq(GameData.add_days("2026-06-15", 400), "2027-07-20")
	assert_eq(GameData.add_days("2026-06-15", -300), "2025-08-19")


func test_format_date() -> void:
	assert_eq(GameData.format_date("2026-06-15"), "15.06.2026")
	assert_eq(GameData.format_date("2027-01-02"), "02.01.2027")
	assert_eq(GameData.format_date("bozuk"), "bozuk")


func test_format_kg() -> void:
	assert_eq(GameData.format_kg(0), "0 kg")
	assert_eq(GameData.format_kg(5), "5 kg")
	assert_eq(GameData.format_kg(999), "999 kg")
	assert_eq(GameData.format_kg(1000), "1.000 kg")
	assert_eq(GameData.format_kg(12450), "12.450 kg")
	assert_eq(GameData.format_kg(123456), "123.456 kg")
	assert_eq(GameData.format_kg(1234567), "1.234.567 kg")


func test_random_plate_format() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var re := RegEx.new()
	re.compile("^(0[1-9]|[1-7][0-9]|8[01]) [A-Z]{2,3} [0-9]{3}$")
	for i in 1000:
		var p := GameData.random_plate(rng)
		assert_true(re.search(p) != null, "geçersiz plaka: '%s'" % p)
		for ch in p.substr(3).split(" ")[0]:
			assert_true(GameData.PLATE_LETTERS.contains(ch), "yasak harf " + ch)


func test_random_plate_deterministic() -> void:
	var a := RandomNumberGenerator.new()
	a.seed = 77
	var b := RandomNumberGenerator.new()
	b.seed = 77
	for i in 50:
		assert_eq(GameData.random_plate(a), GameData.random_plate(b))


func test_different_plate_is_different() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 2000:
		var orig := GameData.random_plate(rng)
		assert_ne(GameData.different_plate(rng, orig), orig)


func test_vehicle_type_lookup() -> void:
	assert_eq(GameData.vehicle_type_by_name("Tır")["name"], "Tır")
	assert_true(GameData.vehicle_type_by_name("Uçak").is_empty())


func test_random_driver_name_format() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 100:
		var parts := GameData.random_driver_name(rng).split(" ")
		assert_eq(parts.size(), 2)
		assert_true(parts[0] in GameData.FIRST_NAMES)
		assert_true(parts[1] in GameData.LAST_NAMES)


func test_constants_match_spec() -> void:
	assert_eq(GameData.VEHICLES_PER_DAY, 8)
	assert_eq(GameData.DAY_START_MINUTES, 8 * 60)
	assert_eq(GameData.DAY_END_MINUTES, 17 * 60)
	assert_eq(GameData.REWARD_CORRECT, 10)
	assert_eq(GameData.PENALTY_WRONG, 5)
	assert_eq(GameData.WEIGHT_TOLERANCE, 0.05)
