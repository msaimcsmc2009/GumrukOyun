class_name DayState
extends RefCounted
## Bir günün durumu: saat, para, sayaçlar, hatalar, karar işleme, gün bitişi. Sahneden bağımsızdır.

const CAUSE_ALL_DONE := "all_done"
const CAUSE_TIME_UP := "time_up"

var today: String = GameData.GAME_DATE
var rules: Array[String] = VehicleCase.ALL_REASONS  # aktif kurallar: tutarsızlık yalnızca bunlardan üretilir
var cases: Array[VehicleCase] = []
var index: int = 0  # sıradaki (henüz karar verilmemiş) aracın indeksi
var minutes: float = GameData.DAY_START_MINUTES
var money: int = 0
var correct_count: int = 0
var wrong_count: int = 0
var mistakes: Array[Dictionary] = []  # {plate, vehicle_type, decision_pass, expected_pass, reasons, text}
var finished: bool = false
var finish_cause: String = ""


## Yeni gün başlatır. seed_value < 0 ise rastgele. cases_override verilirse onları kullanır (test için).
## p_rules: aktif kural listesi (varsayılan tüm kurallar; MVP için GameData.MVP_RULES).
func start(seed_value: int = -1, cases_override: Array[VehicleCase] = [], p_rules: Array[String] = VehicleCase.ALL_REASONS) -> void:
	rules = p_rules
	today = GameData.GAME_DATE
	if cases_override.is_empty():
		cases = CaseGenerator.new(seed_value, today, rules).generate_day(GameData.VEHICLES_PER_DAY)
	else:
		cases = cases_override.duplicate()
	index = 0
	minutes = GameData.DAY_START_MINUTES
	money = 0
	correct_count = 0
	wrong_count = 0
	mistakes = []
	finished = false
	finish_cause = ""


func total_vehicles() -> int:
	return cases.size()


func current_case() -> VehicleCase:
	if finished or index >= cases.size():
		return null
	return cases[index]


func is_finished() -> bool:
	return finished


## "x/8" için x: şu an incelenen aracın sırası (gün bitince toplam).
func vehicle_number() -> int:
	return mini(index + 1, cases.size())


## Oyun saatini ilerletir: 1 gerçek saniye = 1 oyun dakikası. 17:00'de gün biter.
func tick(real_seconds: float) -> void:
	if finished:
		return
	minutes += real_seconds
	if minutes >= GameData.DAY_END_MINUTES:
		minutes = GameData.DAY_END_MINUTES
		_finish(CAUSE_TIME_UP)


func time_string() -> String:
	var m := int(minutes)
	return "%02d:%02d" % [m / 60, m % 60]


func date_string() -> String:
	return GameData.format_date(today)


## Karar verir (true = GEÇ). Dönüş: {correct, expected_pass, reasons, message, finished}
func submit_decision(pass_it: bool) -> Dictionary:
	var c := current_case()
	if c == null:
		return {"correct": false, "expected_pass": false, "reasons": [], "message": "", "finished": true}
	var verdict := RuleChecker.evaluate(c, today, rules)
	var expected: bool = verdict["pass"]
	var reasons: Array = verdict["reasons"]
	var is_correct := pass_it == expected
	var message := ""
	if is_correct:
		correct_count += 1
		money += GameData.REWARD_CORRECT
		message = "Doğru!"
	else:
		wrong_count += 1
		money -= GameData.PENALTY_WRONG
		if expected:
			message = "Hata: Araç temizdi, geçmesi gerekiyordu"
		else:
			message = "Hata: %s" % RuleChecker.reasons_to_text(reasons)
		mistakes.append({
			"plate": c.permit_plate,  # oyuncunun gördüğü plaka (Giriş İzni); araç plakası MVP'de gösterilmez
			"vehicle_type": c.vehicle_type,
			"decision_pass": pass_it,
			"expected_pass": expected,
			"reasons": reasons,
			"text": message,
		})
	index += 1
	if index >= cases.size():
		_finish(CAUSE_ALL_DONE)
	return {
		"correct": is_correct, "expected_pass": expected, "reasons": reasons,
		"message": message, "finished": finished,
	}


func _finish(cause: String) -> void:
	if finished:
		return
	finished = true
	finish_cause = cause
