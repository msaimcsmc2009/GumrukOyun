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
var warning_count: int = 0  # yanlış karar = uyarı (ilk FREE_WARNINGS_PER_DAY cezasız)
var penalty_total: int = 0  # kesilen toplam ceza (₺)
var mistakes: Array[Dictionary] = []  # {plate, vehicle_type, decision_pass, expected_pass, reasons, marked_reason, penalty, reason_text, text}
var finished: bool = false
var finish_cause: String = ""
var _procedure_error_index: int = -1  # usul hatası cezası son uygulandığı araç (araç başına en fazla bir)


## Yeni gün başlatır. seed_value < 0 ise rastgele. cases_override verilirse onları kullanır (test için).
## p_rules: aktif kural listesi (varsayılan tüm kurallar; MVP için GameData.MVP_RULES).
func start(seed_value: int = -1, cases_override: Array[VehicleCase] = [], p_rules: Array[String] = VehicleCase.ALL_REASONS, p_today: String = GameData.GAME_DATE) -> void:
	rules = p_rules
	today = p_today
	if cases_override.is_empty():
		cases = CaseGenerator.new(seed_value, today, rules).generate_day(GameData.VEHICLES_PER_DAY)
	else:
		cases = cases_override.duplicate()
	index = 0
	minutes = GameData.DAY_START_MINUTES
	money = 0
	correct_count = 0
	wrong_count = 0
	warning_count = 0
	penalty_total = 0
	mistakes = []
	finished = false
	finish_cause = ""
	_procedure_error_index = -1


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


## Karar verir (true = GEÇ). marked_reason: GEÇME'de İNCELE ile işaretlenen neden ("" = yok).
## Yanlış karar = uyarı: günde ilk FREE_WARNINGS_PER_DAY uyarı cezasız, sonrası -WARNING_PENALTY ₺.
## Dönüş: {correct, expected_pass, reasons, message, finished, warning, warning_number, penalty, marked_reason}
func submit_decision(pass_it: bool, marked_reason: String = "") -> Dictionary:
	var c := current_case()
	if c == null:
		return {
			"correct": false, "expected_pass": false, "reasons": [], "message": "", "finished": true,
			"warning": false, "warning_number": 0, "penalty": 0, "marked_reason": marked_reason,
		}
	var verdict := RuleChecker.evaluate(c, today, rules)
	var expected: bool = verdict["pass"]
	var reasons: Array = verdict["reasons"]
	var is_correct := pass_it == expected
	var message := ""
	var penalty := 0
	var warning_number := 0
	if is_correct:
		correct_count += 1
		money += GameData.REWARD_CORRECT
		message = "Doğru!"
	else:
		wrong_count += 1
		warning_count += 1
		warning_number = warning_count
		var reason_text := ""
		if expected:
			reason_text = "Araç temizdi, geçmesi gerekiyordu"
			if marked_reason != "":
				reason_text += " (işaretlediğin \"%s\" aslında ihlal değildi)" % VehicleCase.reason_text(marked_reason)
		else:
			reason_text = "Araç geçmemeliydi: %s" % RuleChecker.reasons_to_text(reasons)
		if warning_number > GameData.FREE_WARNINGS_PER_DAY:
			penalty = GameData.WARNING_PENALTY
			money -= penalty
			penalty_total += penalty
			message = "UYARI: %s (−%d ₺)" % [reason_text, penalty]
		else:
			message = "UYARI: %s (%d/%d ücretsiz uyarı)" % [reason_text, warning_number, GameData.FREE_WARNINGS_PER_DAY]
		mistakes.append({
			"plate": c.permit_plate,  # oyuncunun gördüğü plaka (Giriş İzni); araç plakası MVP'de gösterilmez
			"vehicle_type": c.vehicle_type,
			"decision_pass": pass_it,
			"expected_pass": expected,
			"reasons": reasons,
			"marked_reason": marked_reason,
			"penalty": penalty,
			"reason_text": reason_text,
			"text": message,
		})
	index += 1
	if index >= cases.size():
		_finish(CAUSE_ALL_DONE)
	return {
		"correct": is_correct, "expected_pass": expected, "reasons": reasons,
		"message": message, "finished": finished,
		"warning": not is_correct, "warning_number": warning_number, "penalty": penalty,
		"marked_reason": marked_reason,
	}


## Usul hatası (gerekmeyen belgeye kaşe): uyarı sayacına işler, normal uyarı/ceza kuralıyla (ilk
## FREE_WARNINGS_PER_DAY cezasız). Aynı araçta en fazla BİR usul hatası cezalandırılır (kaşe spam'ine karşı);
## sonrakiler {"applied": false}. Karar doğruluğunu ve wrong_count'u etkilemez.
## Dönüş: {applied, warning, message, warning_number, penalty}
func procedure_error(text: String) -> Dictionary:
	var c := current_case()
	if c == null or _procedure_error_index == index:
		return {"applied": false, "warning": false, "message": "", "warning_number": 0, "penalty": 0}
	_procedure_error_index = index
	warning_count += 1
	var penalty := 0
	var message := ""
	if warning_count > GameData.FREE_WARNINGS_PER_DAY:
		penalty = GameData.WARNING_PENALTY
		money -= penalty
		penalty_total += penalty
		message = "%s (−%d ₺)" % [text, penalty]
	else:
		message = "%s (%d/%d ücretsiz uyarı)" % [text, warning_count, GameData.FREE_WARNINGS_PER_DAY]
	mistakes.append({
		"plate": c.permit_plate, "vehicle_type": c.vehicle_type, "decision_pass": false, "expected_pass": false,
		"reasons": [], "marked_reason": "", "penalty": penalty, "reason_text": text, "text": message,
		"procedure": true,
	})
	return {"applied": true, "warning": true, "message": message, "warning_number": warning_count, "penalty": penalty}


func _finish(cause: String) -> void:
	if finished:
		return
	finished = true
	finish_cause = cause
