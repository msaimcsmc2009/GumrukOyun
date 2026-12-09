class_name WorkArea
extends Panel
## İşlem Alanı: iki belge kartı (Giriş İzni, Konşimento), GEÇ / GEÇME damgaları, bilgi satırı, gün sonu özeti.
## Yerleşim sabittir (sürükleme yok). Oyun mantığını bilmez: karar sinyal olarak yukarı gider.

signal decision_made(pass_it: bool)
signal restart_requested

const COLOR_BG := Color(0.20, 0.22, 0.24)
const COLOR_PASS := Color(0.20, 0.55, 0.28)
const COLOR_REJECT := Color(0.70, 0.20, 0.18)

var permit_card: DocumentCard
var bill_card: DocumentCard
var pass_button: Button
var reject_button: Button
var info_label: Label
var message_label: Label
var summary_overlay: Panel
var summary_label: Label
var mistakes_label: Label


func _init() -> void:
	name = "WorkArea"
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_BG
	add_theme_stylebox_override("panel", sb)

	info_label = _label("", 30, Color(0.9, 0.9, 0.9), Vector2(40, 12), Vector2(1100, 44))
	info_label.name = "InfoLine"
	message_label = _label("", 30, Color(1.0, 0.85, 0.4), Vector2(1100, 12), Vector2(780, 44))
	message_label.name = "MessageLine"
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	permit_card = DocumentCard.new()
	permit_card.name = "PermitCard"
	permit_card.position = Vector2(60, 80)
	permit_card.set_title("GİRİŞ İZNİ")
	add_child(permit_card)
	bill_card = DocumentCard.new()
	bill_card.name = "BillCard"
	bill_card.position = Vector2(640, 80)
	bill_card.set_title("KONŞİMENTO")
	add_child(bill_card)

	pass_button = _stamp_button("GEÇ", COLOR_PASS, Vector2(1260, 110))
	pass_button.name = "PassButton"
	pass_button.pressed.connect(_on_stamp.bind(true))
	reject_button = _stamp_button("GEÇME", COLOR_REJECT, Vector2(1580, 110))
	reject_button.name = "RejectButton"
	reject_button.pressed.connect(_on_stamp.bind(false))
	set_stamps_enabled(false)

	_build_summary()


## Araç durunca belgeleri doldurur.
func show_case(c: VehicleCase) -> void:
	permit_card.setup("GİRİŞ İZNİ", [["Sürücü:", c.driver_name], ["Plaka:", c.permit_plate]])
	bill_card.setup("KONŞİMENTO", [["Plaka:", c.bill_plate]])


func clear_cards() -> void:
	permit_card.clear()
	bill_card.clear()


func set_stamps_enabled(enabled: bool) -> void:
	pass_button.disabled = not enabled
	reject_button.disabled = not enabled


func update_info(day: DayState) -> void:
	info_label.text = "Saat %s    Araç %d/%d    Para %d ₺    Hata %d" % [
		day.time_string(), day.vehicle_number(), day.total_vehicles(), day.money, day.wrong_count]


func set_message(text: String) -> void:
	message_label.text = text


## Gün sonu özetini İşlem Alanı'nın üstüne açar.
func show_summary(day: DayState) -> void:
	set_stamps_enabled(false)
	var cause := "Tüm araçlar kontrol edildi." if day.finish_cause == DayState.CAUSE_ALL_DONE else "Mesai bitti (17:00)."
	var t := "GÜN SONU - %s\n%s\n\n" % [day.date_string(), cause]
	t += "Doğru karar: %d    Yanlış karar: %d\n" % [day.correct_count, day.wrong_count]
	t += "Kontrol edilen araç: %d/%d\n" % [day.correct_count + day.wrong_count, day.total_vehicles()]
	t += "Para: %d ₺" % day.money
	summary_label.text = t
	# Hatalar ayrı sütunda (8 hataya kadar taşmadan sığar)
	var m_text := ""
	if day.mistakes.is_empty():
		m_text = "Hiç hata yapmadın!"
	else:
		m_text = "Hatalar:\n"
		for m in day.mistakes:
			m_text += "- %s (%s): %s\n" % [m["plate"], m["vehicle_type"], String(m["text"]).trim_prefix("Hata: ")]
	mistakes_label.text = m_text
	summary_overlay.visible = true


func hide_summary() -> void:
	summary_overlay.visible = false


func is_summary_visible() -> bool:
	return summary_overlay.visible


func _on_stamp(pass_it: bool) -> void:
	decision_made.emit(pass_it)


func _build_summary() -> void:
	summary_overlay = Panel.new()
	summary_overlay.name = "SummaryOverlay"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.11, 1.0)
	summary_overlay.add_theme_stylebox_override("panel", sb)
	summary_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	summary_overlay.visible = false
	add_child(summary_overlay)

	summary_label = Label.new()
	summary_label.name = "SummaryLabel"
	summary_label.add_theme_font_size_override("font_size", 24)
	summary_label.position = Vector2(60, 16)
	summary_label.size = Vector2(560, 440)
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.clip_text = true
	summary_overlay.add_child(summary_label)

	mistakes_label = Label.new()
	mistakes_label.name = "MistakesLabel"
	mistakes_label.add_theme_font_size_override("font_size", 22)
	mistakes_label.position = Vector2(640, 16)
	mistakes_label.size = Vector2(720, 440)
	mistakes_label.clip_text = true
	summary_overlay.add_child(mistakes_label)

	var restart := Button.new()
	restart.name = "RestartButton"
	restart.text = "Yeniden başla"
	restart.add_theme_font_size_override("font_size", 40)
	restart.position = Vector2(1400, 160)
	restart.size = Vector2(420, 120)
	for state in ["normal", "hover", "pressed", "focus"]:
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.25, 0.42, 0.62) if state != "hover" else Color(0.30, 0.50, 0.72)
		rsb.set_corner_radius_all(8)
		restart.add_theme_stylebox_override(state, rsb)
	restart.pressed.connect(func() -> void: restart_requested.emit())
	summary_overlay.add_child(restart)


func _label(text: String, font_size: int, color: Color, pos: Vector2, sz: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _stamp_button(text: String, color: Color, pos: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	add_child(b)
	b.position = pos
	b.size = Vector2(300, 220)
	b.add_theme_font_size_override("font_size", 56)
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = color.lightened(0.15)
	b.add_theme_stylebox_override("hover", hover)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = color.darkened(0.2)
	b.add_theme_stylebox_override("pressed", pressed)
	var dis := sb.duplicate() as StyleBoxFlat
	dis.bg_color = color.darkened(0.55)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	return b
