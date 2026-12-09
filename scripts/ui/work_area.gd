class_name WorkArea
extends Panel
## İşlem Alanı: iki belge kartı (Giriş İzni, Konşimento), GEÇ / GEÇME damgaları, İNCELE butonu, bildirimler,
## bilgi satırı, gün sonu özeti. Yerleşim sabittir (sürükleme yok). Oyun mantığını bilmez:
## karar sinyal olarak yukarı gider. İnceleme durumu InspectOverlay'dedir (alan hedefleri, işaretler, çizgi).

signal decision_made(pass_it: bool, marked_reason: String)
signal restart_requested

const COLOR_BG := Color(0.20, 0.22, 0.24)
const COLOR_PASS := Color(0.20, 0.55, 0.28)
const COLOR_REJECT := Color(0.70, 0.20, 0.18)
const COLOR_INSPECT := Color(0.25, 0.42, 0.62)
const HINT_REJECT := "GEÇME için önce İNCELE ile bir tutarsızlık işaretle"

var permit_card: DocumentCard
var bill_card: DocumentCard
var pass_button: Button
var reject_button: Button
var inspect_button: Button
var info_label: Label
var message_panel: Panel
var message_label: Label
var inspect_label: Label
var hint_label: Label
var inspect: InspectOverlay
var summary_overlay: Panel
var summary_label: Label
var restart_button: Button
var mistakes_label: Label

var _stamps_enabled := false


func _init() -> void:
	name = "WorkArea"
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_BG
	add_theme_stylebox_override("panel", sb)

	info_label = _label("", 30, Color(0.9, 0.9, 0.9), Vector2(40, 8), Vector2(1840, 44))
	info_label.name = "InfoLine"

	permit_card = DocumentCard.new()
	permit_card.name = "PermitCard"
	permit_card.position = Vector2(60, 60)
	permit_card.set_title("GİRİŞ İZNİ")
	add_child(permit_card)
	bill_card = DocumentCard.new()
	bill_card.name = "BillCard"
	bill_card.position = Vector2(640, 60)
	bill_card.set_title("KONŞİMENTO")
	add_child(bill_card)

	pass_button = _stamp_button("GEÇ", COLOR_PASS, Vector2(1260, 60))
	pass_button.name = "PassButton"
	pass_button.pressed.connect(_on_stamp.bind(true))
	reject_button = _stamp_button("GEÇME", COLOR_REJECT, Vector2(1580, 60))
	reject_button.name = "RejectButton"
	reject_button.pressed.connect(_on_stamp.bind(false))

	hint_label = _label("", 22, Color(1.0, 0.85, 0.4), Vector2(1260, 268), Vector2(620, 60))
	hint_label.name = "HintLabel"
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	inspect_button = _inspect_button()
	inspect_button.position = Vector2(1260, 332)
	inspect_button.size = Vector2(620, 64)
	add_child(inspect_button)

	inspect_label = _label("", 30, Color(0.85, 0.9, 1.0), Vector2(60, 372), Vector2(1170, 44))
	inspect_label.name = "InspectLabel"

	message_panel = Panel.new()
	message_panel.name = "MessagePanel"
	message_panel.position = Vector2(40, 418)
	message_panel.size = Vector2(1840, 48)
	message_panel.visible = false
	add_child(message_panel)
	message_label = Label.new()
	message_label.name = "MessageLine"
	message_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	message_label.offset_left = 16
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 28)
	message_label.clip_text = true
	message_panel.add_child(message_label)

	inspect = InspectOverlay.new()
	inspect.result_changed.connect(_on_inspect_result)
	inspect.flags_changed.connect(_refresh_stamps)
	add_child(inspect)

	set_stamps_enabled(false)
	_build_summary()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		toggle_inspect()
		get_viewport().set_input_as_handled()


## Araç durunca belgeleri doldurur; alan değerleri İNCELE hedefi olarak kaydedilir.
func show_case(c: VehicleCase, rules: Array = VehicleCase.ALL_REASONS, today: String = GameData.GAME_DATE) -> void:
	inspect.case_data = c
	inspect.rules = rules
	inspect.today = today
	permit_card.setup("GİRİŞ İZNİ", [
		["Sürücü:", c.driver_name],
		["Plaka:", c.permit_plate, RuleChecker.FIELD_PERMIT_PLATE],
	])
	bill_card.setup("KONŞİMENTO", [["Plaka:", c.bill_plate, RuleChecker.FIELD_BILL_PLATE]])
	for card in [permit_card, bill_card]:
		var fields: Dictionary = card.get_field_controls()
		for field in fields:
			inspect.register_target(field, fields[field])


## Sahne alanları (tartı, mühür etiketi, araç...) İNCELE hedefi olarak buradan kaydedilir (kalıcı).
func register_scene_target(field: String, ctrl: Control) -> void:
	inspect.register_target(field, ctrl, true)


func clear_cards() -> void:
	permit_card.clear()
	bill_card.clear()
	inspect.unregister_transient()
	inspect.reset()
	inspect_button.set_pressed_no_signal(false)
	_update_inspect_button()
	inspect_label.text = ""
	inspect.case_data = null


func set_stamps_enabled(enabled: bool) -> void:
	_stamps_enabled = enabled
	_refresh_stamps()


## GEÇ: araç dururken hep aktif. GEÇME: yalnız en az bir tutarsızlık işaretliyse.
func _refresh_stamps() -> void:
	pass_button.disabled = not _stamps_enabled
	reject_button.disabled = not (_stamps_enabled and inspect.has_flags())
	inspect_button.disabled = not _stamps_enabled
	hint_label.text = HINT_REJECT if (_stamps_enabled and not inspect.has_flags()) else ""


func toggle_inspect() -> void:
	if not _stamps_enabled or summary_overlay.visible:
		return
	set_inspect(not inspect.inspect_on)


func set_inspect(on: bool) -> void:
	inspect.set_inspect_mode(on)
	inspect_button.set_pressed_no_signal(on)
	_update_inspect_button()
	if not on:
		inspect_label.text = inspect_label.text if inspect.has_flags() else ""


func _update_inspect_button() -> void:
	inspect_button.text = "İNCELE: AÇIK  [Space]" if inspect.inspect_on else "İNCELE  [Space]"


func _on_inspect_result(kind: String, text: String) -> void:
	inspect_label.text = text
	match kind:
		"inconsistent":
			inspect_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40))
		"consistent":
			inspect_label.add_theme_color_override("font_color", Color(0.55, 0.90, 0.55))
		_:
			inspect_label.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))


func update_info(day: DayState) -> void:
	info_label.text = "Saat %s    Araç %d/%d    Para %d ₺    Hata %d    Uyarı %d/%d" % [
		day.time_string(), day.vehicle_number(), day.total_vehicles(), day.money, day.wrong_count,
		day.warning_count, GameData.FREE_WARNINGS_PER_DAY]


## Düz mesaj ("" = bildirimi gizle).
func set_message(text: String) -> void:
	_show_notice(text, Color(0.30, 0.30, 0.34), Color(1.0, 0.85, 0.4))


## Karar sonucu bildirimi: doğruysa kısa yeşil "Doğru", yanlışsa belirgin kırmızımsı UYARI.
func show_result(res: Dictionary) -> void:
	if res.get("warning", false):
		_show_notice(res["message"], Color(0.55, 0.12, 0.12), Color(1.0, 0.92, 0.88))
	elif res.get("correct", false):
		_show_notice("Doğru", Color(0.15, 0.40, 0.20), Color(0.9, 1.0, 0.9))
	else:
		set_message(res.get("message", ""))


func _show_notice(text: String, bg: Color, fg: Color) -> void:
	message_label.text = text
	message_panel.visible = text != ""
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(2)
	sb.border_color = bg.lightened(0.25)
	message_panel.add_theme_stylebox_override("panel", sb)
	message_label.add_theme_color_override("font_color", fg)


## Gün sonu özetini İşlem Alanı'nın üstüne açar.
func show_summary(day: DayState) -> void:
	set_stamps_enabled(false)
	inspect.reset()
	var cause := "Tüm araçlar kontrol edildi." if day.finish_cause == DayState.CAUSE_ALL_DONE else "Mesai bitti (17:00)."
	var t := "GÜN SONU - %s\n%s\n\n" % [day.date_string(), cause]
	t += "Doğru karar: %d    Yanlış karar: %d\n" % [day.correct_count, day.wrong_count]
	t += "Kontrol edilen araç: %d/%d\n" % [day.correct_count + day.wrong_count, day.total_vehicles()]
	t += "Uyarı: %d (ilk %d ücretsiz)\n" % [day.warning_count, GameData.FREE_WARNINGS_PER_DAY]
	t += "Kesilen ceza: %d ₺\n" % day.penalty_total
	t += "Para: %d ₺" % day.money
	summary_label.text = t
	# Hatalar ayrı sütunda (8 hataya kadar taşmadan sığar)
	var m_text := ""
	if day.mistakes.is_empty():
		m_text = "Hiç hata yapmadın!"
	else:
		m_text = "Hatalar:\n"
		for m in day.mistakes:
			var pen := " [−%d ₺]" % m["penalty"] if m["penalty"] > 0 else ""
			m_text += "- %s (%s): %s%s\n" % [m["plate"], m["vehicle_type"], m["reason_text"], pen]
	mistakes_label.text = m_text
	summary_overlay.visible = true


## Kariyer bilgisini özetin altına ekler ve butonu duruma göre adlandırır (Faz 3b'de genişletilecek).
## report: CareerState.end_day() sonucu.
func set_career_summary(report: Dictionary) -> void:
	var t := summary_label.text
	t += "
Gün %d  |  Gün kazancı: %d ₺, gider: -%d ₺
Toplam para: %d ₺" % [
		report["day_number"], report["earned"], report["expense"], report["money"]]
	if report["negative_days"] > 0:
		t += "  (eksi bakiye: %d/%d gün)" % [report["negative_days"], GameData.BANKRUPT_DAYS]
	if report["game_over"]:
		t += "

OYUN BİTTİ: iflas ettin."
		restart_button.text = "Yeni oyun"
	elif report["completed"]:
		t += "

OYUN TAMAMLANDI! %d günü bitirdin." % GameData.LAST_DAY
		restart_button.text = "Yeni oyun"
	else:
		restart_button.text = "Sonraki gün"
	summary_label.text = t


func hide_summary() -> void:
	summary_overlay.visible = false


func is_summary_visible() -> bool:
	return summary_overlay.visible


func _on_stamp(pass_it: bool) -> void:
	decision_made.emit(pass_it, "" if pass_it else inspect.marked_reason())


func _inspect_button() -> Button:
	var b := Button.new()
	b.name = "InspectButton"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = "İNCELE  [Space]"
	b.add_theme_font_size_override("font_size", 32)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = COLOR_INSPECT
		if state in ["hover", "hover_pressed"]:
			sb.bg_color = COLOR_INSPECT.lightened(0.15)
		elif state == "pressed":
			sb.bg_color = Color(0.85, 0.65, 0.15)
		elif state == "disabled":
			sb.bg_color = COLOR_INSPECT.darkened(0.55)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_pressed_color", Color(0.1, 0.1, 0.1))
	b.add_theme_color_override("font_hover_pressed_color", Color(0.1, 0.1, 0.1))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.toggled.connect(func(on: bool) -> void: set_inspect(on))
	return b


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
	restart_button = restart
	restart.name = "RestartButton"
	restart.text = "Yeniden başla"
	restart.focus_mode = Control.FOCUS_NONE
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
	b.size = Vector2(300, 200)
	b.focus_mode = Control.FOCUS_NONE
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
