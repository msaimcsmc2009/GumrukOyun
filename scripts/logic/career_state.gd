class_name CareerState
extends RefCounted
## Çoklu gün durumu: gün no, para (günler arası taşınır), art arda eksi gün sayacı, oyun sonu.

var day_number: int = 1
var money: int = 0
var consecutive_negative_days: int = 0
var game_over: bool = false
var completed: bool = false
var total_correct: int = 0  # tüm günlerin toplam doğru kararı
var total_wrong: int = 0
var inspect_unlocked: bool = false  # İNCELE satın alındı mı (kariyer boyunca açık kalır)
var inspect_bought_day: int = 0  # satın alındığı gün (0 = alınmadı)


func new_game() -> void:
	day_number = 1
	money = 0
	consecutive_negative_days = 0
	game_over = false
	completed = false
	total_correct = 0
	total_wrong = 0
	inspect_unlocked = false
	inspect_bought_day = 0


## Kayıt için düz sözlük (SaveSystem yazar). Alan eklersen from_dict'e de ekle.
func to_dict() -> Dictionary:
	return {
		"day_number": day_number, "money": money, "consecutive_negative_days": consecutive_negative_days,
		"game_over": game_over, "completed": completed, "total_correct": total_correct,
		"total_wrong": total_wrong, "inspect_unlocked": inspect_unlocked, "inspect_bought_day": inspect_bought_day,
	}


## Sözlükten kurar; eksik/yanlış tipli alan varsayılan değerinde kalır, gün no 1..LAST_DAY'e sıkıştırılır.
static func from_dict(d: Dictionary) -> CareerState:
	var c := CareerState.new()
	c.day_number = clampi(_int(d, "day_number", 1), 1, GameData.LAST_DAY)
	c.money = _int(d, "money", 0)
	c.consecutive_negative_days = maxi(0, _int(d, "consecutive_negative_days", 0))
	c.game_over = _bool(d, "game_over")
	c.completed = _bool(d, "completed")
	c.total_correct = maxi(0, _int(d, "total_correct", 0))
	c.total_wrong = maxi(0, _int(d, "total_wrong", 0))
	c.inspect_unlocked = _bool(d, "inspect_unlocked")
	c.inspect_bought_day = maxi(0, _int(d, "inspect_bought_day", 0))
	return c


static func _int(d: Dictionary, key: String, fallback: int) -> int:
	var v = d.get(key, fallback)
	return int(v) if (v is int or v is float) else fallback


static func _bool(d: Dictionary, key: String) -> bool:
	var v = d.get(key, false)
	return v if v is bool else false


## O günün tarihi: GAME_DATE + (gün - 1).
func today_string() -> String:
	return GameData.add_days(GameData.GAME_DATE, day_number - 1)


func current_rules() -> DayRules:
	return DayRules.load_day(day_number)


## O günün kuralları ve tarihiyle yeni bir DayState başlatır.
func start_day(seed_value: int = -1) -> DayState:
	var dr := current_rules()
	var rules: Array[String] = []
	if dr != null:
		rules = dr.rules.duplicate()
	else:
		rules = GameData.MVP_RULES.duplicate()
	var d := DayState.new()
	d.start(seed_value, [], rules, today_string())
	return d


## Günü kariyere işler: kazanç eklenir, günlük gider düşülür, iflas/tamamlanma belirlenir.
## Sonra gün ilerletilmek isteniyorsa next_day() çağrılır.
func end_day(day: DayState) -> Dictionary:
	var ended_day := day_number
	var earned := day.money
	total_correct += day.correct_count
	total_wrong += day.wrong_count
	money += earned - GameData.DAILY_EXPENSE
	if money < 0:
		consecutive_negative_days += 1
	else:
		consecutive_negative_days = 0
	if consecutive_negative_days >= GameData.BANKRUPT_DAYS:
		game_over = true
	if ended_day >= GameData.LAST_DAY and not game_over:
		completed = true
	return {
		"day_number": ended_day, "earned": earned, "expense": GameData.DAILY_EXPENSE, "money": money,
		"negative_days": consecutive_negative_days, "game_over": game_over, "completed": completed,
		"total_correct": total_correct, "total_wrong": total_wrong,
	}


## İNCELE satın alınabilir mi: henüz alınmadı, oyun sürüyor ve para yetiyor.
func can_buy_inspect() -> bool:
	return not inspect_unlocked and not game_over and not completed and money >= GameData.INSPECT_PRICE


## İNCELE'yi satın alır (gün sonu özetinde, end_day'den sonra). Başarılıysa true.
func buy_inspect() -> bool:
	if not can_buy_inspect():
		return false
	money -= GameData.INSPECT_PRICE
	inspect_unlocked = true
	inspect_bought_day = day_number
	return true


## Sonraki güne geçer (oyun bittiyse / tamamlandıysa geçmez).
func next_day() -> void:
	if game_over or completed:
		return
	day_number += 1
