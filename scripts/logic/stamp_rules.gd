class_name StampRules
extends RefCounted
## Kaşe kuralı: karar için hangi belgelere kaşe basılır. Sahneden bağımsız saf mantık.
## Günlük ayar DayRules (data/days/day_NN.tres) içindedir: `stamp_by_type` (Kamyon/Tır'da Konşimento) ve
## `stamp_slip` (Tartı Fişi de kaşelenir). Gün verisi yoksa gün eşikleri (2. gün / 4. gün) kullanılır.
## Ruhsat, Kurallar ve X-Ray hiçbir zaman kaşelenmez.

const PERMIT := "permit"
const BILL := "bill"
const SLIP := "slip"
const DOC_NAMES := {PERMIT: "Giriş İzni", BILL: "Konşimento", SLIP: "Tartı Fişi"}
const BILL_TYPES := ["Kamyon", "Tır"]


## Günün kaşe bayrakları: {"by_type": bool, "slip": bool}.
static func day_flags(day_number: int) -> Dictionary:
	var dr := DayRules.load_day(day_number)
	if dr != null:
		return {"by_type": dr.stamp_by_type, "slip": dr.stamp_slip}
	return {"by_type": day_number >= 2, "slip": day_number >= 4}


## Karar için kaşelenmesi gereken belge kimlikleri. has_slip: o gün Tartı Fişi masaya geliyor mu.
static func required_docs(day_number: int, vehicle_type: String, has_slip: bool) -> Array[String]:
	var flags := day_flags(day_number)
	var out: Array[String] = []
	if flags["by_type"] and vehicle_type in BILL_TYPES:
		out.append(BILL)
	else:
		out.append(PERMIT)
	if has_slip and flags["slip"]:
		out.append(SLIP)
	return out


## ["permit", "slip"] -> "Giriş İzni ve Tartı Fişi".
static func describe(docs: Array) -> String:
	var names: Array[String] = []
	for d in docs:
		names.append(DOC_NAMES.get(d, String(d)))
	return " ve ".join(names)


## Usul hatası bildirimi: "Usul hatası: bu araçta Konşimento kaşelenir".
static func procedure_error_text(docs: Array) -> String:
	return "Usul hatası: bu araçta %s kaşelenir" % describe(docs)


## Kurallar kitapçığındaki kaşe satırları (kısa; kart genişliğini aşmaz).
static func booklet_lines(day_number: int) -> Array[String]:
	var flags := day_flags(day_number)
	var lines: Array[String] = []
	if flags["by_type"]:
		lines.append("Kaşe (Araba): Giriş İzni")
		lines.append("Kaşe (Kamyon, Tır): Konşimento")
	else:
		lines.append("Kaşe: Giriş İzni")
	if flags["slip"]:
		lines.append("Tartı Fişi de kaşelenir")
	return lines
