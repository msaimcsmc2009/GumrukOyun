class_name SealRules
extends RefCounted
## Plomba (gümrük mührü) kuralı. Sahneden bağımsız saf mantık. Tek anahtar: GameData.SEAL_FEATURE (false -> hiçbir
## araçta plomba istenmez, bülten/kitapçık satırı yoktur). Günlük ayar DayRules.seal_required / seal_series.
## Yalnız GEÇ verilen Kamyon/Tır'a plomba takılır.

const TYPES := ["Kamyon", "Tır"]
const CHOICE_COUNT := 4
const LETTERS := "ABCDEFGHJKLMNPRSTUVYZ"
const HINT := "Plombayı yük kapısına tak"


static func needs_seal(day_rules: DayRules, vehicle_type: String, pass_it: bool) -> bool:
	if not GameData.SEAL_FEATURE or day_rules == null:
		return false
	return day_rules.seal_required and day_rules.seal_series != "" and pass_it and vehicle_type in TYPES


## Gün numarasından (res://data/days) bakar.
static func needs_seal_for_day(day_number: int, vehicle_type: String, pass_it: bool) -> bool:
	return needs_seal(DayRules.load_day(day_number), vehicle_type, pass_it)


static func series_for_day(day_number: int) -> String:
	var dr := DayRules.load_day(day_number)
	return dr.seal_series if dr != null else ""


## 4 plomba serisi: 1 doğru + 3 benzer sahte (rakam yer değiştirmiş, harf değişmiş, yakın rakam...). Sıra seed'e bağlı
## deterministik karışıktır; seri benzersizdir.
static func make_choices(series: String, seed_value: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pool: Array[String] = []
	for cand in _decoy_candidates(series):
		if cand != series and cand not in pool:
			pool.append(cand)
	# deterministik karıştır (Fisher-Yates, seed'li)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var out: Array[String] = [series]
	for cand in pool:
		if out.size() >= CHOICE_COUNT:
			break
		out.append(cand)
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := out[i]
		out[i] = out[j]
		out[j] = t
	return out


## "GM-47" -> yer değiştirmiş rakam GM-74, harf GN-47 / HM-47, yakın rakamlar GM-41 / GM-48 / GM-17...
static func _decoy_candidates(series: String) -> Array[String]:
	var out: Array[String] = []
	var parts := series.split("-")
	if parts.size() != 2 or parts[0].length() != 2 or parts[1].length() != 2:
		for i in 6:
			out.append("%s-%d" % [series, i])
		return out
	var l: String = parts[0]
	var d: String = parts[1]
	out.append("%s-%s%s" % [l, d[1], d[0]])
	out.append("%s%s-%s" % [l[0], _next_letter(l[1]), d])
	out.append("%s%s-%s" % [_next_letter(l[0]), l[1], d])
	out.append("%s-%s%d" % [l, d[0], (int(d[1]) + 4) % 10])
	out.append("%s-%s%d" % [l, d[0], (int(d[1]) + 1) % 10])
	out.append("%s-%d%s" % [l, (int(d[0]) + 3) % 10, d[1]])
	out.append("%s-%d%s" % [l, (int(d[0]) + 1) % 10, d[1]])
	out.append("%s-%s%d" % [l, d[0], (int(d[1]) + 9) % 10])
	return out


static func _next_letter(ch: String) -> String:
	var i := LETTERS.find(ch)
	return LETTERS[(i + 1) % LETTERS.length()] if i >= 0 else "A"


## Bülten satırı ("" = yok: anahtar kapalı ya da o gün plomba yok). Gün 1 açıklayıcı, sonrası kısa.
static func bulletin_line(day_rules: DayRules, day_number: int) -> String:
	if not GameData.SEAL_FEATURE or day_rules == null or not day_rules.seal_required or day_rules.seal_series == "":
		return ""
	if day_number <= 1:
		return "Geçişine izin verdiğiniz kamyon ve tırların yük kapısına bugünün serisindeki gümrük mührünü (plomba) takın. Bugünün serisi: %s." % day_rules.seal_series
	return "Bugünün mühür serisi: %s." % day_rules.seal_series


## Kurallar kitapçığı satırı ("" = yok).
static func booklet_line(day_rules: DayRules) -> String:
	if not GameData.SEAL_FEATURE or day_rules == null or not day_rules.seal_required or day_rules.seal_series == "":
		return ""
	return "Mühür serisi: %s" % day_rules.seal_series


static func wrong_seal_text(series: String) -> String:
	return "Usul hatası: yanlış mühür serisi (bugün %s)" % series
