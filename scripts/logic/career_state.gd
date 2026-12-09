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


func new_game() -> void:
	day_number = 1
	money = 0
	consecutive_negative_days = 0
	game_over = false
	completed = false
	total_correct = 0
	total_wrong = 0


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


## Sonraki güne geçer (oyun bittiyse / tamamlandıysa geçmez).
func next_day() -> void:
	if game_over or completed:
		return
	day_number += 1
