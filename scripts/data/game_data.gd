class_name GameData
extends RefCounted
## Oyunun sabit verileri: araç türleri, yük türleri, yasaklı listeler, isimler, plaka/tarih yardımcıları.

const GAME_TITLE := "GümrükOyun"  # geçici ad; ana menü, krediler ve pencere başlığı buradan okur
const GAME_SUBTITLE := "Sınır Kapısı Gümrük Memuru"
const AUTHOR := "Muhammed Saim Çeşmeci"
const GAME_DATE := "2026-06-15"  # Oyun içi "bugün" (YYYY-MM-DD)
const WEIGHT_TOLERANCE := 0.05  # Ağırlık toleransı (%5)
const PIXEL_SCALE := 4  # sprite çözünürlüğü: mantıksal piksel -> ekran pikseli (1920x1080 üstünde)
const VEHICLES_PER_DAY := 8
const DAY_START_MINUTES := 480  # 08:00
const DAY_END_MINUTES := 1020  # 17:00
const REWARD_CORRECT := 10
const PENALTY_WRONG := 5
const FREE_WARNINGS_PER_DAY := 2  # günde ilk 2 yanlış karar cezasız uyarıdır
const WARNING_PENALTY := 5  # 3. ve sonraki uyarıların cezası (₺)

## MVP'de aktif kurallar: yalnızca plaka (izin ↔ konşimento). Diğerleri kodda durur, kapalı (Faz 3'te açılır).
const MVP_RULES: Array[String] = [VehicleCase.REASON_PLATE]

## Kariyer (Faz 3): gün sayısı, günlük gider, iflas eşiği
const LAST_DAY := 7
const INSPECT_PRICE := 60  # İNCELE cihazının fiyatı (₺); geçici, sonra ayarlanacak
const DAILY_EXPENSE := 40  # her gün sonunda düşülen gider (₺)
const BANKRUPT_DAYS := 2  # üst üste bu kadar gün sonu parası < 0 ise oyun biter

## Araç türleri: ad, yük ağırlık aralığı (kg), placeholder rengi
const VEHICLE_TYPES := [
	{"name": "Araba", "min_weight": 150, "max_weight": 600, "color": Color(0.30, 0.50, 0.80)},
	{"name": "Kamyon", "min_weight": 2000, "max_weight": 8000, "color": Color(0.80, 0.55, 0.20)},
	{"name": "Tır", "min_weight": 10000, "max_weight": 25000, "color": Color(0.55, 0.30, 0.60)},
]

## Araç türü -> sprite kimliği (Art.tex; assets/generated/<kimlik>.png). Tek eşleme tablosu.
const VEHICLE_SPRITES := {
	"Araba": "vehicle/car",
	"Kamyon": "vehicle/truck",
	"Tır": "vehicle/trailer_truck",
}

## Kuşbakışı (üst şerit, gümrük sahası) araç sprite'ları: aynı tür adları, sağa bakar.
const VEHICLE_TD_SPRITES := {
	"Araba": "vehicle_td/car",
	"Kamyon": "vehicle_td/truck",
	"Tır": "vehicle_td/trailer_truck",
}

## Normal (serbest) yük türleri
const ALLOWED_CARGO: Array[String] = [
	"Meyve", "Sebze", "Tekstil", "Mobilya", "Elektronik", "Makine Parçası", "Un", "Kağıt",
]

## Yasaklı yük türleri (konşimentoda beyan edilirse ret)
const BANNED_CARGO: Array[String] = ["Silah", "Uyuşturucu", "Kaçak Sigara", "Tehlikeli Atık"]

## X-Ray'de beyan dışı bulunabilecek yasak eşyalar
const CONTRABAND_ITEMS: Array[String] = ["Silah", "Uyuşturucu", "Kaçak Sigara", "Tarihi Eser"]

const FIRST_NAMES: Array[String] = [
	"Ahmet", "Mehmet", "Mustafa", "Ali", "Hüseyin", "İbrahim", "Ömer", "Yusuf", "Emre", "Burak",
	"Ayşe", "Fatma", "Zeynep", "Elif", "Hatice", "Şeyma", "Gül", "Ceren", "Cemal", "Kemal",
]
const LAST_NAMES: Array[String] = [
	"Yılmaz", "Kaya", "Demir", "Çelik", "Şahin", "Yıldız", "Öztürk", "Aydın", "Arslan", "Doğan",
	"Kılıç", "Aslan", "Çetin", "Koç", "Kurt", "Özdemir", "Güneş", "Işık", "Ünal", "Çakır",
]

const PLATE_LETTERS := "ABCDEFGHJKLMNPRSTUVYZ"


static func vehicle_type_by_name(type_name: String) -> Dictionary:
	for t in VEHICLE_TYPES:
		if t["name"] == type_name:
			return t
	return {}


static func random_driver_name(rng: RandomNumberGenerator) -> String:
	var f: String = FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)]
	var l: String = LAST_NAMES[rng.randi_range(0, LAST_NAMES.size() - 1)]
	return "%s %s" % [f, l]


## Örn. "34 ABC 123"
static func random_plate(rng: RandomNumberGenerator) -> String:
	var letters := ""
	var n_letters := rng.randi_range(2, 3)
	for i in n_letters:
		letters += PLATE_LETTERS[rng.randi_range(0, PLATE_LETTERS.length() - 1)]
	return "%02d %s %03d" % [rng.randi_range(1, 81), letters, rng.randi_range(0, 999)]


## Konteyner mühür numarası, örn. "TR-48213"
static func random_seal(rng: RandomNumberGenerator) -> String:
	return "TR-%05d" % rng.randi_range(10000, 99999)


## Verilen mühür numarasından farklı bir numara üretir.
static func different_seal(rng: RandomNumberGenerator, original: String) -> String:
	var s := random_seal(rng)
	while s == original:
		s = random_seal(rng)
	return s


## Verilen plakadan farklı bir plaka üretir.
static func different_plate(rng: RandomNumberGenerator, original: String) -> String:
	var p := random_plate(rng)
	while p == original:
		p = random_plate(rng)
	return p


## ISO tarihe (YYYY-MM-DD) gün ekler/çıkarır.
static func add_days(iso_date: String, days: int) -> String:
	var parts := iso_date.split("-")
	var unix := Time.get_unix_time_from_datetime_dict({
		"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]),
		"hour": 12, "minute": 0, "second": 0,
	})
	var d := Time.get_datetime_dict_from_unix_time(unix + days * 86400)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


## "2026-06-15" -> "15.06.2026"
static func format_date(iso_date: String) -> String:
	var parts := iso_date.split("-")
	if parts.size() != 3:
		return iso_date
	return "%s.%s.%s" % [parts[2], parts[1], parts[0]]


## 12450 -> "12.450 kg"
static func format_kg(kg: int) -> String:
	var s := str(absi(kg))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return "%s kg" % out
