class_name RuleChecker
extends RefCounted
## Kuralları bir vakaya uygular. Generator'dan bağımsızdır: yalnızca vakadaki gerçek ve belge değerlerine bakar.


## Vakadaki ihlallerin neden kodlarını döndürür (boşsa araç temizdir).
static func check(c: VehicleCase, today: String = GameData.GAME_DATE) -> Array[String]:
	var found: Array[String] = []
	if not (c.actual_plate == c.permit_plate and c.permit_plate == c.bill_plate):
		found.append(VehicleCase.REASON_PLATE)
	if float(absi(c.actual_weight - c.declared_weight)) > float(c.declared_weight) * GameData.WEIGHT_TOLERANCE:
		found.append(VehicleCase.REASON_WEIGHT)
	if c.permit_expiry < today:  # ISO tarihler sözlük sırasıyla karşılaştırılabilir
		found.append(VehicleCase.REASON_EXPIRED)
	if c.declared_cargo in GameData.BANNED_CARGO:
		found.append(VehicleCase.REASON_BANNED)
	if c.hidden_item != "":
		found.append(VehicleCase.REASON_HIDDEN)
	return found


## {"pass": bool, "reasons": Array[String]} döndürür. pass == true -> GEÇ doğru karardır.
static func evaluate(c: VehicleCase, today: String = GameData.GAME_DATE) -> Dictionary:
	var found := check(c, today)
	return {"pass": found.is_empty(), "reasons": found}


## Neden kodlarını okunur Türkçe metne çevirir ("A, B").
static func reasons_to_text(codes: Array) -> String:
	var parts: Array[String] = []
	for code in codes:
		parts.append(VehicleCase.reason_text(code))
	return ", ".join(parts)
