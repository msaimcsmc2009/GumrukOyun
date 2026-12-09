class_name VehicleCase
extends RefCounted
## Bir aracın tüm verisi: gerçek değerler, belgelerdeki değerler, beklenen karar ve ret nedenleri.

const REASON_PLATE := "plate_mismatch"
const REASON_WEIGHT := "weight_tolerance"
const REASON_EXPIRED := "expired_permit"
const REASON_BANNED := "banned_cargo"
const REASON_HIDDEN := "hidden_contraband"
const REASON_SEAL := "seal_mismatch"  # Faz 3: konşimento mührü ≠ araçtaki mühür
const REASON_REGISTRATION := "registration_mismatch"  # Faz 3: ruhsat plaka/tür ≠ izin plakası/gerçek araç türü
## Eski (Faz 1-2) beş kural: varsayılan kural seti. Yeni nedenler eklenmedi ki eski davranış/testler değişmesin.
const ALL_REASONS: Array[String] = [
	REASON_PLATE, REASON_WEIGHT, REASON_EXPIRED, REASON_BANNED, REASON_HIDDEN,
]
## Kariyerin son gününde (7) aktif olan tüm kurallar.
const CAREER_REASONS: Array[String] = [
	REASON_PLATE, REASON_WEIGHT, REASON_EXPIRED, REASON_BANNED, REASON_HIDDEN, REASON_SEAL, REASON_REGISTRATION,
]

# Gerçek değerler
var vehicle_type: String = "Araba"
var vehicle_color: Color = Color.GRAY
var actual_plate: String = ""
var actual_weight: int = 0  # tartıdaki ağırlık (kg)
var actual_cargo: String = ""  # gerçekte taşınan yük
var hidden_item: String = ""  # X-Ray'de çıkan beyan dışı yasak eşya ("" = yok)
var seal_number: String = ""  # aracın üstündeki gerçek mühür etiketi, örn. "TR-48213"

# Belgelerdeki değerler
var driver_name: String = ""
var permit_plate: String = ""  # Giriş İzni
var permit_expiry: String = ""  # ISO tarih
var bill_plate: String = ""  # Konşimento
var declared_cargo: String = ""
var declared_weight: int = 0
var bill_seal: String = ""  # Konşimentodaki mühür numarası
var reg_plate: String = ""  # Araç ruhsatındaki plaka
var reg_type: String = ""  # Araç ruhsatındaki araç türü

# Beklenen sonuç (generator tarafından atanır; asıl hakem RuleChecker'dır)
var expected_pass: bool = true
var reasons: Array[String] = []


func is_clean() -> bool:
	return reasons.is_empty()


static func reason_text(code: String) -> String:
	match code:
		REASON_PLATE:
			return "Plaka uyuşmazlığı"
		REASON_WEIGHT:
			return "Ağırlık toleransı aşıldı"
		REASON_EXPIRED:
			return "Giriş izninin süresi dolmuş"
		REASON_BANNED:
			return "Yasaklı yük beyanı"
		REASON_HIDDEN:
			return "X-Ray'de beyan dışı yasak eşya"
		REASON_SEAL:
			return "Mühür numarası uyuşmazlığı"
		REASON_REGISTRATION:
			return "Ruhsat uyuşmazlığı"
	return code
