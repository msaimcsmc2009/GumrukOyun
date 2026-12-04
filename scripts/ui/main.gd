extends Control
## Tek ekranlı oyun arayüzü (placeholder görseller). Mantık DayState/RuleChecker'dadır; burada sadece gösterim ve girdi var.
## Görseller sonradan sprite ile değişecek: araç -> _build_vehicle_view, belgeler -> _build_*_doc fonksiyonları.

const FEEDBACK_SECONDS := 1.5
const TAB_NAMES: Array[String] = ["Kurallar", "Giriş İzni", "Konşimento", "X-Ray"]

const COLOR_BG := Color(0.16, 0.18, 0.20)
const COLOR_BAR := Color(0.09, 0.10, 0.12)
const COLOR_PAPER := Color(0.93, 0.90, 0.78)
const COLOR_INK := Color(0.12, 0.10, 0.08)
const COLOR_GOOD := Color(0.20, 0.65, 0.30)
const COLOR_BAD := Color(0.80, 0.20, 0.20)

var day := DayState.new()
var current_tab := 0
var xray_scanned := false
var locked := false
var summary_visible := false

var date_label: Label
var time_label: Label
var money_label: Label
var count_label: Label
var mistake_label: Label
var tab_buttons: Array[Button] = []
var doc_content: Control
var vehicle_root: Control
var feedback_label: Label
var feedback_timer: Timer
var pass_button: Button
var reject_button: Button
var summary_overlay: Control
var summary_label: Label


func _ready() -> void:
	_build_ui()
	_start_day()


func _process(delta: float) -> void:
	if locked or summary_visible or day.is_finished():
		return
	day.tick(delta)
	_update_top_bar()
	if day.is_finished():
		_show_summary()


# ---------------------------------------------------------------- Oyun akışı

func _start_day() -> void:
	day.start(-1)
	locked = false
	summary_visible = false
	summary_overlay.visible = false
	feedback_label.text = ""
	_load_current_case()


func _load_current_case() -> void:
	xray_scanned = false
	current_tab = 0
	_show_tab(0)
	_build_vehicle_view(day.current_case())
	_update_top_bar()
	_set_buttons_enabled(true)


func _on_decision(pass_it: bool) -> void:
	if locked or summary_visible or day.is_finished():
		return
	locked = true
	_set_buttons_enabled(false)
	var result := day.submit_decision(pass_it)
	feedback_label.text = result["message"]
	feedback_label.add_theme_color_override("font_color", COLOR_GOOD if result["correct"] else COLOR_BAD)
	_update_top_bar()
	feedback_timer.start(FEEDBACK_SECONDS)


func _on_feedback_done() -> void:
	locked = false
	feedback_label.text = ""
	if day.is_finished():
		_show_summary()
	else:
		_load_current_case()


func _show_summary() -> void:
	summary_visible = true
	_set_buttons_enabled(false)
	var cause := "Tüm araçlar kontrol edildi." if day.finish_cause == DayState.CAUSE_ALL_DONE else "Mesai bitti (17:00)."
	var t := "GÜN SONU\n%s\n\n" % cause
	t += "Doğru karar: %d\nYanlış karar: %d\n" % [day.correct_count, day.wrong_count]
	t += "Kontrol edilen araç: %d/%d\n" % [day.correct_count + day.wrong_count, day.total_vehicles()]
	t += "Para: %d ₺\n\n" % day.money
	if day.mistakes.is_empty():
		t += "Hiç hata yapmadın!"
	else:
		t += "Hatalar:\n"
		for m in day.mistakes:
			t += "- %s (%s): %s\n" % [m["plate"], m["vehicle_type"], m["text"]]
	summary_label.text = t
	summary_overlay.visible = true


func _set_buttons_enabled(enabled: bool) -> void:
	pass_button.disabled = not enabled
	reject_button.disabled = not enabled


func _update_top_bar() -> void:
	date_label.text = "Tarih: %s" % day.date_string()
	time_label.text = "Saat: %s" % day.time_string()
	money_label.text = "Para: %d ₺" % day.money
	count_label.text = "Araç: %d/%d" % [day.vehicle_number(), day.total_vehicles()]
	mistake_label.text = "Hata: %d" % day.wrong_count


# ---------------------------------------------------------------- UI kurulumu

func _build_ui() -> void:
	var bg := _rect(self, Vector2.ZERO, Vector2(1920, 1080), COLOR_BG)
	bg.name = "Background"

	# Üst bilgi çubuğu
	var bar := _rect(self, Vector2.ZERO, Vector2(1920, 90), COLOR_BAR)
	bar.name = "TopBar"
	date_label = _label(bar, "", 38, Color.WHITE, Vector2(40, 18), Vector2(430, 54))
	time_label = _label(bar, "", 38, Color.WHITE, Vector2(500, 18), Vector2(300, 54))
	money_label = _label(bar, "", 38, Color(1.0, 0.85, 0.3), Vector2(830, 18), Vector2(330, 54))
	count_label = _label(bar, "", 38, Color.WHITE, Vector2(1190, 18), Vector2(330, 54))
	mistake_label = _label(bar, "", 38, Color(1.0, 0.5, 0.5), Vector2(1550, 18), Vector2(330, 54))

	# Sol: belge paneli
	var doc_panel := _rect(self, Vector2(30, 110), Vector2(1010, 780), Color(0.22, 0.25, 0.28))
	doc_panel.name = "DocumentPanel"
	for i in TAB_NAMES.size():
		var b := _button(doc_panel, TAB_NAMES[i], Vector2(10 + i * 250, 10), Vector2(240, 64), 30, Color(0.35, 0.40, 0.46))
		b.pressed.connect(_show_tab.bind(i))
		tab_buttons.append(b)
	doc_content = Control.new()
	doc_content.name = "DocumentContent"
	doc_content.position = Vector2(10, 90)
	doc_content.size = Vector2(990, 680)
	doc_panel.add_child(doc_content)

	# Sağ: tartı ve araç
	var scale_panel := _rect(self, Vector2(1070, 110), Vector2(820, 780), Color(0.25, 0.28, 0.25))
	scale_panel.name = "ScalePanel"
	vehicle_root = Control.new()
	vehicle_root.name = "VehicleView"
	scale_panel.add_child(vehicle_root)

	# Geri bildirim
	feedback_label = _label(self, "", 40, Color.WHITE, Vector2(0, 892), Vector2(1920, 52))
	feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	feedback_timer = Timer.new()
	feedback_timer.one_shot = true
	feedback_timer.timeout.connect(_on_feedback_done)
	add_child(feedback_timer)

	# Alt: damga butonları
	pass_button = _button(self, "GEÇ", Vector2(200, 948), Vector2(700, 112), 64, Color(0.15, 0.55, 0.25))
	pass_button.pressed.connect(_on_decision.bind(true))
	reject_button = _button(self, "GEÇME", Vector2(1020, 948), Vector2(700, 112), 64, Color(0.70, 0.15, 0.15))
	reject_button.pressed.connect(_on_decision.bind(false))

	# Gün sonu özeti
	summary_overlay = _rect(self, Vector2.ZERO, Vector2(1920, 1080), Color(0, 0, 0, 0.88))
	summary_overlay.name = "SummaryOverlay"
	summary_overlay.visible = false
	summary_label = _label(summary_overlay, "", 38, Color.WHITE, Vector2(360, 60), Vector2(1200, 800))
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var restart := _button(summary_overlay, "Yeniden Başla", Vector2(700, 900), Vector2(520, 110), 48, Color(0.25, 0.45, 0.75))
	restart.pressed.connect(_start_day)


# ---------------------------------------------------------------- Belgeler (sekmeler)

func _show_tab(i: int) -> void:
	current_tab = i
	for k in tab_buttons.size():
		tab_buttons[k].modulate = Color.WHITE if k == i else Color(0.7, 0.7, 0.7)
	for child in doc_content.get_children():
		doc_content.remove_child(child)
		child.queue_free()
	var c := day.current_case()
	if c == null:
		return
	match i:
		0: _build_rules_doc(doc_content)
		1: _build_permit_doc(doc_content, c)
		2: _build_bill_doc(doc_content, c)
		3: _build_xray_doc(doc_content, c)


func _paper(parent: Control, title: String) -> Control:
	var paper := _rect(parent, Vector2.ZERO, Vector2(990, 680), COLOR_PAPER)
	_label(paper, title, 44, COLOR_INK, Vector2(30, 20), Vector2(930, 60))
	_rect(paper, Vector2(30, 85), Vector2(930, 4), COLOR_INK)
	return paper


func _doc_line(paper: Control, text: String, y: float, color: Color = COLOR_INK) -> Label:
	return _label(paper, text, 36, color, Vector2(40, y), Vector2(910, 60))


func _build_rules_doc(parent: Control) -> void:
	var p := _paper(parent, "KURALLAR")
	_doc_line(p, "Bugünün tarihi: %s" % GameData.format_date(day.today), 105)
	_doc_line(p, "Ağırlık toleransı: %%%d" % int(GameData.WEIGHT_TOLERANCE * 100), 165)
	var banned := _label(p, "Yasaklı yükler: %s" % ", ".join(GameData.BANNED_CARGO), 34, COLOR_INK, Vector2(40, 225), Vector2(910, 100))
	banned.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rules := _label(p,
		"GEÇME şartları:\n- Plaka (araç, izin, konşimento) uyuşmuyorsa\n- Ağırlık farkı toleransı aşıyorsa\n- İznin son geçerlilik tarihi geçmişse\n- Yasaklı yük beyan edilmişse\n- X-Ray'de beyan dışı yasak eşya varsa\nAksi halde GEÇ.",
		32, COLOR_INK, Vector2(40, 340), Vector2(910, 320))
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _build_permit_doc(parent: Control, c: VehicleCase) -> void:
	var p := _paper(parent, "GİRİŞ İZNİ")
	_rect(p, Vector2(700, 120), Vector2(240, 280), Color(0.6, 0.6, 0.6))  # fotoğraf placeholder
	_label(p, "FOTOĞRAF", 28, COLOR_INK, Vector2(700, 240), Vector2(240, 40)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_doc_line(p, "Sürücü:", 120)
	_doc_line(p, c.driver_name, 170)
	_doc_line(p, "Plaka:", 260)
	_doc_line(p, c.permit_plate, 310)
	_doc_line(p, "Son geçerlilik tarihi:", 420)
	_doc_line(p, GameData.format_date(c.permit_expiry), 470)


func _build_bill_doc(parent: Control, c: VehicleCase) -> void:
	var p := _paper(parent, "KONŞİMENTO")
	_doc_line(p, "Plaka:", 120)
	_doc_line(p, c.bill_plate, 170)
	_doc_line(p, "Beyan edilen yük türü:", 270)
	_doc_line(p, c.declared_cargo, 320)
	_doc_line(p, "Beyan edilen ağırlık:", 420)
	_doc_line(p, GameData.format_kg(c.declared_weight), 470)


func _build_xray_doc(parent: Control, c: VehicleCase) -> void:
	var p := _paper(parent, "X-RAY")
	var scan := _button(p, "Tara", Vector2(30, 110), Vector2(300, 80), 44, Color(0.25, 0.45, 0.75))
	scan.disabled = xray_scanned
	scan.pressed.connect(_on_scan)
	var screen := _rect(p, Vector2(30, 220), Vector2(930, 440), Color(0.05, 0.12, 0.08))
	if not xray_scanned:
		_label(screen, "Taramak için \"Tara\" butonuna bas.", 34, Color(0.4, 0.8, 0.5), Vector2(30, 180), Vector2(870, 60))
		return
	_label(screen, "Taranan yük: %s" % c.actual_cargo, 38, Color(0.5, 1.0, 0.6), Vector2(30, 40), Vector2(870, 60))
	# Yük görseli placeholder
	_rect(screen, Vector2(30, 120), Vector2(870, 130), Color(0.15, 0.35, 0.20))
	if c.hidden_item != "":
		_rect(screen, Vector2(380, 150), Vector2(160, 70), Color(0.9, 0.2, 0.2))
		_label(screen, "UYARI: Yasak eşya bulundu!\n%s" % c.hidden_item, 40, Color(1.0, 0.35, 0.35), Vector2(30, 280), Vector2(870, 130))
	else:
		_label(screen, "Yasak eşya bulunamadı.", 40, Color(0.5, 1.0, 0.6), Vector2(30, 300), Vector2(870, 60))


func _on_scan() -> void:
	xray_scanned = true
	_show_tab(3)


# ---------------------------------------------------------------- Araç görünümü

func _build_vehicle_view(c: VehicleCase) -> void:
	for child in vehicle_root.get_children():
		vehicle_root.remove_child(child)
		child.queue_free()
	if c == null:
		return
	# Tartı platformu
	_rect(vehicle_root, Vector2(40, 560), Vector2(740, 40), Color(0.15, 0.15, 0.17))
	# Araç gövdesi (türe göre boyut)
	var size := Vector2(540, 260)
	match c.vehicle_type:
		"Araba": size = Vector2(380, 190)
		"Kamyon": size = Vector2(500, 250)
		"Tır": size = Vector2(700, 300)
	var pos := Vector2(40 + (740 - size.x) / 2.0, 560 - size.y)
	var body := _rect(vehicle_root, pos, size, c.vehicle_color)
	body.name = "VehicleBody"
	for wx in [0.15, 0.7]:
		_rect(body, Vector2(size.x * wx, size.y - 30), Vector2(60, 60), Color(0.05, 0.05, 0.05))
	_label(body, c.vehicle_type.to_upper(), 52, Color.WHITE, Vector2(0, 30), Vector2(size.x, 70)).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Plaka
	var plate := _rect(body, Vector2((size.x - 260) / 2.0, size.y - 90), Vector2(260, 60), Color(0.97, 0.97, 0.97))
	var pl := _label(plate, c.actual_plate, 38, Color(0.05, 0.05, 0.3), Vector2.ZERO, Vector2(260, 60))
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# Tartı göstergesi
	var display := _rect(vehicle_root, Vector2(40, 650), Vector2(740, 110), Color(0.03, 0.05, 0.03))
	_label(display, "TARTI", 28, Color(0.4, 0.7, 0.4), Vector2(20, 6), Vector2(200, 36))
	var wl := _label(display, GameData.format_kg(c.actual_weight), 56, Color(0.4, 1.0, 0.4), Vector2(0, 28), Vector2(740, 78))
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


# ---------------------------------------------------------------- Yardımcılar

func _rect(parent: Node, pos: Vector2, sz: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = sz
	r.color = color
	parent.add_child(r)
	return r


func _label(parent: Node, text: String, font_size: int, color: Color, pos: Vector2, sz: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, pos: Vector2, sz: Vector2, font_size: int, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.add_theme_font_size_override("font_size", font_size)
	var variants := {
		"normal": color,
		"hover": color.lightened(0.15),
		"pressed": color.darkened(0.2),
		"disabled": color.darkened(0.5),
	}
	for state in variants:
		var sb := StyleBoxFlat.new()
		sb.bg_color = variants[state]
		b.add_theme_stylebox_override(state, sb)
	parent.add_child(b)
	return b
