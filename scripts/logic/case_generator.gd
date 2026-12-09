class_name CaseGenerator
extends RefCounted
## Tohumlu (seed) araç vakası üreticisi. Her vakada en fazla 1 tutarsızlık bulunur; ~%50'si temizdir.

const MODE_RANDOM := "random"  # %50 temiz, aksi halde rastgele 1 tutarsızlık
const MODE_CLEAN := "clean"  # temiz araç
# Diğer modlar: VehicleCase.REASON_* kodlarından biri (o tutarsızlığı zorlar)

var rng := RandomNumberGenerator.new()
## Faz 3 alanları (mühür, ruhsat) için ayrı rng: ana rng dizisi (eski vakalar/testler) değişmesin diye.
var _extra_rng := RandomNumberGenerator.new()
var today: String = GameData.GAME_DATE
var rules: Array[String] = VehicleCase.ALL_REASONS  # aktif kurallar: tutarsızlık yalnızca bunlardan üretilir


## seed_value < 0 ise rastgele tohum; >= 0 ise deterministik.
## p_rules: aktif kural listesi (varsayılan tüm kurallar; MVP için GameData.MVP_RULES).
func _init(seed_value: int = -1, p_today: String = GameData.GAME_DATE, p_rules: Array[String] = VehicleCase.ALL_REASONS) -> void:
	rules = p_rules
	today = p_today
	if seed_value < 0:
		rng.randomize()
		_extra_rng.randomize()
	else:
		rng.seed = seed_value
		_extra_rng.seed = seed_value * 7919 + 13


## Bir günlük vaka listesi: yarısı temiz (tek sayıda aşağı yuvarlanır), kalanı tutarsız; sırası karışık.
func generate_day(count: int = GameData.VEHICLES_PER_DAY) -> Array[VehicleCase]:
	var modes: Array[String] = []
	var clean_count := count / 2
	for i in count:
		if i < clean_count:
			modes.append(MODE_CLEAN)
		else:
			modes.append(rules[rng.randi_range(0, rules.size() - 1)])
	# Fisher-Yates (kendi rng'miz ile, deterministik)
	for i in range(modes.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := modes[i]
		modes[i] = modes[j]
		modes[j] = tmp
	var result: Array[VehicleCase] = []
	for m in modes:
		result.append(generate_case(m))
	return result


func generate_case(mode: String = MODE_RANDOM) -> VehicleCase:
	var c := VehicleCase.new()
	var vt: Dictionary = GameData.VEHICLE_TYPES[rng.randi_range(0, GameData.VEHICLE_TYPES.size() - 1)]
	c.vehicle_type = vt["name"]
	c.vehicle_color = vt["color"]
	c.driver_name = GameData.random_driver_name(rng)
	c.actual_plate = GameData.random_plate(rng)
	c.permit_plate = c.actual_plate
	c.bill_plate = c.actual_plate
	c.actual_weight = rng.randi_range(int(vt["min_weight"]), int(vt["max_weight"]))
	# Temiz durumda belge ağırlığı gerçekten en fazla %3 sapar (tolerans %5)
	c.declared_weight = maxi(1, roundi(c.actual_weight * rng.randf_range(0.97, 1.03)))
	c.declared_cargo = GameData.ALLOWED_CARGO[rng.randi_range(0, GameData.ALLOWED_CARGO.size() - 1)]
	c.actual_cargo = c.declared_cargo
	c.permit_expiry = GameData.add_days(today, rng.randi_range(5, 400))

	var fault := mode
	if mode == MODE_RANDOM:
		if rng.randf() < 0.5:
			fault = MODE_CLEAN
		else:
			fault = rules[rng.randi_range(0, rules.size() - 1)]
	_apply_fault(c, fault)
	_fill_extras(c, fault)

	if fault == MODE_CLEAN:
		c.reasons = []
		c.expected_pass = true
	else:
		c.reasons = [fault]
		c.expected_pass = false
	return c


## Mühür ve ruhsat alanlarını doldurur (temiz); fault seal/registration ise ilgili tutarsızlığı uygular.
## _apply_fault'tan SONRA çağrılır: ruhsat plakası, (plaka hatasıyla değişmiş olabilecek) izin plakasını izler.
func _fill_extras(c: VehicleCase, fault: String) -> void:
	c.seal_number = GameData.random_seal(_extra_rng)
	c.bill_seal = c.seal_number
	c.reg_plate = c.permit_plate
	c.reg_type = c.vehicle_type
	if fault == VehicleCase.REASON_SEAL:
		c.bill_seal = GameData.different_seal(_extra_rng, c.seal_number)
	elif fault == VehicleCase.REASON_REGISTRATION:
		if _extra_rng.randf() < 0.5:
			c.reg_plate = GameData.different_plate(_extra_rng, c.permit_plate)
		else:
			var others: Array[String] = []
			for t in GameData.VEHICLE_TYPES:
				if t["name"] != c.vehicle_type:
					others.append(t["name"])
			c.reg_type = others[_extra_rng.randi_range(0, others.size() - 1)]


func _apply_fault(c: VehicleCase, fault: String) -> void:
	match fault:
		VehicleCase.REASON_PLATE:
			# Araç plakası doğru; izin ya da konşimentodan biri farklı
			if rng.randf() < 0.5:
				c.permit_plate = GameData.different_plate(rng, c.actual_plate)
			else:
				c.bill_plate = GameData.different_plate(rng, c.actual_plate)
		VehicleCase.REASON_WEIGHT:
			var pct := rng.randf_range(0.12, 0.35)
			if rng.randf() < 0.5:
				pct = -pct
			c.declared_weight = maxi(1, roundi(c.actual_weight * (1.0 + pct)))
		VehicleCase.REASON_EXPIRED:
			c.permit_expiry = GameData.add_days(today, -rng.randi_range(1, 300))
		VehicleCase.REASON_BANNED:
			var banned: String = GameData.BANNED_CARGO[rng.randi_range(0, GameData.BANNED_CARGO.size() - 1)]
			c.declared_cargo = banned
			c.actual_cargo = banned
		VehicleCase.REASON_HIDDEN:
			c.hidden_item = GameData.CONTRABAND_ITEMS[rng.randi_range(0, GameData.CONTRABAND_ITEMS.size() - 1)]
