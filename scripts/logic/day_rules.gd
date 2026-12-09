class_name DayRules
extends Resource
## Bir günün kural seti ve Gümrük Bülteni metni. Veri: res://data/days/day_NN.tres (kod değişmeden ayarlanabilir).

@export var day_number: int = 1
@export var rules: Array[String] = []  ## o gün aktif kurallar (birikimli)
@export var new_rule: String = ""  ## o gün eklenen neden kodu (1. günde plaka)
@export var bulletin_title: String = ""
@export_multiline var bulletin_text: String = ""


## res://data/days/day_NN.tres dosyasını yükler; yoksa null.
static func load_day(n: int) -> DayRules:
	var path := "res://data/days/day_%02d.tres" % n
	if not ResourceLoader.exists(path):
		return null
	return load(path) as DayRules
