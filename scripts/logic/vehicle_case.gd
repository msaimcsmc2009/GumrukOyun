class_name VehicleCase
extends RefCounted
## Bir aracın tüm verisi: gerçek değerler, belgelerdeki değerler, beklenen karar ve ret nedenleri.

const REASON_PLATE := "plate_mismatch"
const REASON_WEIGHT := "weight_tolerance"
const REASON_EXPIRED := "expired_permit"
const REASON_BANNED := "banned_cargo"
const REASON_HIDDEN := "hidden_contraband"
const ALL_REASONS: Array[String] = [
	REASON_PLATE, REASON_WEIGHT, REASON_EXPIRED, REASON_BANNED, REASON_HIDDEN,
]

# Gerçek değerler
var vehicle_type: String = "Araba"
var vehicle_color: Color = Color.GRAY
var actual_plate: String = ""
var actual_weight: int = 0  # tartıdaki ağırlık (kg)
var actual_cargo: String = ""  # gerçekte taşınan yük
var hidden_item: String = ""  # X-Ray'de çıkan beyan dışı yasak eşya ("" = yok)

# Belgelerdeki değerler
var driver_name: String = ""
var permit_plate: String = ""  # Giriş İzni
var permit_expiry: String = ""  # ISO tarih
var bill_plate: String = ""  # Konşimento
var declared_cargo: String = ""
var declared_weight: int = 0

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
	return code
