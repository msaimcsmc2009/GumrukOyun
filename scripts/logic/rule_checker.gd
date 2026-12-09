class_name RuleChecker
extends RefCounted
## Kuralları bir vakaya uygular. Generator'dan bağımsızdır: yalnızca vakadaki gerçek ve belge değerlerine bakar.


## Vakadaki ihlallerin neden kodlarını döndürür (boşsa araç temizdir).
## rules: aktif kurallar (VehicleCase.REASON_* kodları). Varsayılan: tüm kurallar (eski tam davranış).
## Plaka kuralı: tüm kurallar açıksa üç plaka (araç, izin, konşimento) karşılaştırılır; aksi halde
## (ör. MVP) araç plakası görünmediği için yalnızca izin ↔ konşimento karşılaştırılır.
static func check(c: VehicleCase, today: String = GameData.GAME_DATE, rules: Array[String] = VehicleCase.ALL_REASONS) -> Array[String]:
	var found: Array[String] = []
	if VehicleCase.REASON_PLATE in rules:
		var mismatch := c.permit_plate != c.bill_plate
		if is_full_rule_set(rules):
			mismatch = not (c.actual_plate == c.permit_plate and c.permit_plate == c.bill_plate)
		if mismatch:
			found.append(VehicleCase.REASON_PLATE)
	if VehicleCase.REASON_WEIGHT in rules \
			and float(absi(c.actual_weight - c.declared_weight)) > float(c.declared_weight) * GameData.WEIGHT_TOLERANCE:
		found.append(VehicleCase.REASON_WEIGHT)
	if VehicleCase.REASON_EXPIRED in rules and c.permit_expiry < today:  # ISO tarihler sözlük sırasıyla karşılaştırılabilir
		found.append(VehicleCase.REASON_EXPIRED)
	if VehicleCase.REASON_BANNED in rules and c.declared_cargo in GameData.BANNED_CARGO:
		found.append(VehicleCase.REASON_BANNED)
	if VehicleCase.REASON_HIDDEN in rules and c.hidden_item != "":
		found.append(VehicleCase.REASON_HIDDEN)
	return found


## Tüm kurallar açık mı (eski tam davranış)?
static func is_full_rule_set(rules: Array[String]) -> bool:
	for r in VehicleCase.ALL_REASONS:
		if not (r in rules):
			return false
	return true


## {"pass": bool, "reasons": Array[String]} döndürür. pass == true -> GEÇ doğru karardır.
static func evaluate(c: VehicleCase, today: String = GameData.GAME_DATE, rules: Array[String] = VehicleCase.ALL_REASONS) -> Dictionary:
	var found := check(c, today, rules)
	return {"pass": found.is_empty(), "reasons": found}


## Neden kodlarını okunur Türkçe metne çevirir ("A, B").
static func reasons_to_text(codes: Array) -> String:
	var parts: Array[String] = []
	for code in codes:
		parts.append(VehicleCase.reason_text(code))
	return ", ".join(parts)
