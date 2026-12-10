class_name RuleChecker
extends RefCounted
## Kuralları bir vakaya uygular. Generator'dan bağımsızdır: yalnızca vakadaki gerçek ve belge değerlerine bakar.

## Alan kimlikleri (İNCELE modunda karşılaştırılabilen alanlar). Faz 3'te yeni alanlar (bill.seal, scene.seal,
## reg.plate, reg.type, scene.vehicle) buraya eklenir ve PAIRS tablosuna bağlanır.
const FIELD_PERMIT_PLATE := "permit.plate"
const FIELD_BILL_PLATE := "bill.plate"
const FIELD_PERMIT_EXPIRY := "permit.expiry"
const FIELD_RULES_DATE := "rules.date"
const FIELD_BILL_CARGO := "bill.cargo"
const FIELD_RULES_BANNED := "rules.banned"
const FIELD_BILL_WEIGHT := "bill.weight"
const FIELD_SCENE_SCALE := "scene.scale"  # tartının ölçtüğü ağırlık; arayüzde Tartı Fişi'ndeki ağırlık alanıdır
const FIELD_SLIP_WEIGHT := FIELD_SCENE_SCALE  # okunaklı takma ad (Tartı Fişi ağırlığı <-> Konşimento ağırlığı)
const FIELD_XRAY_CONTENT := "xray.content"
const FIELD_BILL_SEAL := "bill.seal"
const FIELD_SCENE_SEAL := "scene.seal"
const FIELD_REG_PLATE := "reg.plate"
const FIELD_REG_TYPE := "reg.type"
const FIELD_SCENE_VEHICLE := "scene.vehicle"  # sahnedeki gerçek araç türü (vehicle_type)

## Anlamlı alan çiftleri: [alan_a, alan_b, ilgili neden]. Sıra önemsizdir.
const PAIRS := [
	[FIELD_PERMIT_PLATE, FIELD_BILL_PLATE, VehicleCase.REASON_PLATE],
	[FIELD_PERMIT_EXPIRY, FIELD_RULES_DATE, VehicleCase.REASON_EXPIRED],
	[FIELD_BILL_CARGO, FIELD_RULES_BANNED, VehicleCase.REASON_BANNED],
	[FIELD_BILL_WEIGHT, FIELD_SCENE_SCALE, VehicleCase.REASON_WEIGHT],
	[FIELD_XRAY_CONTENT, FIELD_BILL_CARGO, VehicleCase.REASON_HIDDEN],
	[FIELD_BILL_SEAL, FIELD_SCENE_SEAL, VehicleCase.REASON_SEAL],
	[FIELD_REG_PLATE, FIELD_PERMIT_PLATE, VehicleCase.REASON_REGISTRATION],
	[FIELD_REG_TYPE, FIELD_SCENE_VEHICLE, VehicleCase.REASON_REGISTRATION],
]


## İki alanı karşılaştırır (sıra önemsiz). Dönüş: {"comparable": bool, "reason": String}.
## comparable=false: çift anlamsız ya da ilgili kural aktif değil. reason "" ise tutarlı.
## check() ile tutarlıdır: check()'in bulduğu her neden, ilgili çiftin compare()'inde de çıkar
## (tek istisna: tam-kural setinde yalnızca araç plakasının farklı olduğu durum; araç plakası alanı Faz 3'te).
static func compare(c: VehicleCase, a: String, b: String, rules: Array = VehicleCase.ALL_REASONS, today: String = GameData.GAME_DATE) -> Dictionary:
	for pair in PAIRS:
		if (a == pair[0] and b == pair[1]) or (a == pair[1] and b == pair[0]):
			var reason: String = pair[2]
			if not (reason in rules):
				return {"comparable": false, "reason": ""}
			var bad := _violates(c, reason, today)
			if reason == VehicleCase.REASON_REGISTRATION:
				# Ruhsat iki ayrı çifte sahip: yalnızca karşılaştırılan çiftin kendi uyuşmazlığına bakılır
				if a == FIELD_REG_TYPE or b == FIELD_REG_TYPE:
					bad = c.reg_type != c.vehicle_type
				else:
					bad = c.reg_plate != c.permit_plate
			return {"comparable": true, "reason": reason if bad else ""}
	return {"comparable": false, "reason": ""}


## Bu alan herhangi bir anlamlı çiftte yer alıyor mu?
static func is_known_field(field: String) -> bool:
	for pair in PAIRS:
		if field == pair[0] or field == pair[1]:
			return true
	return false


static func _violates(c: VehicleCase, reason: String, today: String) -> bool:
	match reason:
		VehicleCase.REASON_PLATE:
			return c.permit_plate != c.bill_plate
		VehicleCase.REASON_WEIGHT:
			return float(absi(c.actual_weight - c.declared_weight)) > float(c.declared_weight) * GameData.WEIGHT_TOLERANCE
		VehicleCase.REASON_EXPIRED:
			return c.permit_expiry < today  # ISO tarihler sözlük sırasıyla karşılaştırılabilir
		VehicleCase.REASON_BANNED:
			return c.declared_cargo in GameData.BANNED_CARGO
		VehicleCase.REASON_HIDDEN:
			return c.hidden_item != ""
		VehicleCase.REASON_SEAL:
			return c.bill_seal != c.seal_number
		VehicleCase.REASON_REGISTRATION:
			return c.reg_plate != c.permit_plate or c.reg_type != c.vehicle_type
	return false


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
	for reason in [VehicleCase.REASON_WEIGHT, VehicleCase.REASON_EXPIRED, VehicleCase.REASON_BANNED, VehicleCase.REASON_HIDDEN, VehicleCase.REASON_SEAL, VehicleCase.REASON_REGISTRATION]:
		if reason in rules and _violates(c, reason, today):
			found.append(reason)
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
