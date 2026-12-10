class_name DayRules
extends Resource
## Bir günün kural seti ve Gümrük Bülteni metni. Veri: res://data/days/day_NN.tres (kod değişmeden ayarlanabilir).

@export var day_number: int = 1
@export var rules: Array[String] = []  ## o gün aktif kurallar (birikimli)
@export var new_rule: String = ""  ## o gün eklenen neden kodu (1. günde plaka)
@export var bulletin_title: String = ""
@export_multiline var bulletin_text: String = ""
@export var stamp_by_type: bool = false  ## Kamyon/Tır'da Giriş İzni yerine Konşimento kaşelenir
@export var stamp_slip: bool = false  ## Tartı Fişi de kaşelenir
@export var seal_required: bool = false  ## GEÇ verilen Kamyon/Tır yük kapısına plomba takılır (GameData.SEAL_FEATURE açıkken)
@export var seal_series: String = ""  ## günün doğru mühür serisi, örn. "GM-47"


## res://data/days/day_NN.tres dosyasını yükler; yoksa null.
static func load_day(n: int) -> DayRules:
	var path := "res://data/days/day_%02d.tres" % n
	if not ResourceLoader.exists(path):
		return null
	return load(path) as DayRules
