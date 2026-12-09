class_name WorkArea
extends Panel
## İşlem Alanı: belge kartları (Giriş İzni, Konşimento + o günün kurallarına göre Kurallar, Ruhsat, X-Ray),
## sağ sütunda GEÇ / GEÇME / İNCELE / TARA butonları, bildirimler, bilgi satırı, Gümrük Bülteni, gün sonu özeti
## ve oyun sonu ekranı. Yerleşim sabittir (sürükleme yok). Oyun mantığını bilmez: karar sinyal olarak yukarı
## gider. İnceleme durumu InspectOverlay'dedir (alan hedefleri, işaretler, çizgi).
##
## Yerleşim (1920 x ~476): sol/orta kartlar (HBoxContainer, aktif kart sayısına göre genişlik/yazı boyutu),
## sağda 260 px'lik düğme sütunu, altta İNCELE sonuç satırı + bildirim şeridi.

signal decision_made(pass_it: bool, marked_reason: String)
signal restart_requested
signal shift_started  # Gümrük Bülteni'ndeki "Mesaiye başla"

const COLOR_BG := Color(0.20, 0.22, 0.24)
const COLOR_PASS := Color(0.20, 0.55, 0.28)
const COLOR_REJECT := Color(0.70, 0.20, 0.18)
const COLOR_INSPECT := Color(0.25, 0.42, 0.62)
const COLOR_SCAN := Color(0.40, 0.32, 0.60)
const HINT_REJECT := "GEÇME için önce İNCELE ile bir tutarsızlık işaretle"
const BUTTON_X := 1640.0
const BUTTON_W := 260.0

var permit_card: DocumentCard
var bill_card: DocumentCard
var rules_card: DocumentCard
var reg_card: DocumentCard
var xray_card: DocumentCard
var cards_box: HBoxContainer
var pass_button: Button
var reject_button: Button
var inspect_button: Button
var scan_button: Button
var info_label: Label
var message_panel: Panel
var message_label: Label
var inspect_label: Label
var hint_label: Label
var inspect: InspectOverlay
var summary_overlay: Panel
var summary_label: Label
var career_label: Label
var restart_button: Button
var mistakes_label: Label
var bulletin_overlay: Panel
var bulletin_title: Label
var bulletin_body: Label
var bulletin_info: Label
var bulletin_button: Button
var end_overlay: Panel
var end_title: Label
var end_body: Label
var end_button: Button

var _stamps_enabled := false
var _rules: Array = []
var _day_number := 1
var _scan_done := false
var _case: VehicleCase
var _opts: Dictionary = {}        # permit / bill / reg / xray kartı satır seçenekleri
var _rules_opts: Dictionary = {}  # Kurallar kartı (etiket üstte, değer altta)


func _init() -> void:
	name = "WorkArea"
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_BG
	add_theme_stylebox_override("panel", sb)

	info_label = _label("", 30, Color(0.9, 0.9, 0.9), Vector2(40, 8), Vector2(1840, 44))
	info_label.name = "InfoLine"

	cards_box = HBoxContainer.new()
	cards_box.name = "Cards"
	cards_box.position = Vector2(60, 60)
	cards_box.size = Vector2(1560, 316)
	add_child(cards_box)
	permit_card = _card("PermitCard", "GİRİŞ İZNİ")
	bill_card = _card("BillCard", "KONŞİMENTO")
	rules_card = _card("RulesCard", "KURALLAR")
	reg_card = _card("RegCard", "RUHSAT")
	xray_card = _card("XrayCard", "X-RAY")
	rules_card.visible = false
	reg_card.visible = false
	xray_card.visible = false

	pass_button = _action_button("GEÇ", COLOR_PASS, Vector2(BUTTON_X, 52), Vector2(BUTTON_W, 90), 48)
	pass_button.name = "PassButton"
	pass_button.pressed.connect(_on_stamp.bind(true))
	reject_button = _action_button("GEÇME", COLOR_REJECT, Vector2(BUTTON_X, 150), Vector2(BUTTON_W, 90), 48)
	reject_button.name = "RejectButton"
	reject_button.pressed.connect(_on_stamp.bind(false))

	inspect_button = _inspect_button()
	inspect_button.position = Vector2(BUTTON_X, 248)
	inspect_button.size = Vector2(BUTTON_W, 56)
	add_child(inspect_button)

	scan_button = _action_button("TARA", COLOR_SCAN, Vector2(BUTTON_X, 312), Vector2(BUTTON_W, 56), 30)
	scan_button.name = "ScanButton"
	scan_button.visible = false
	scan_button.pressed.connect(scan)

	inspect_label = _label("", 28, Color(0.85, 0.9, 1.0), Vector2(60, 374), Vector2(960, 40))
	inspect_label.name = "InspectLabel"
	inspect_label.clip_text = true

	hint_label = _label("", 22, Color(1.0, 0.85, 0.4), Vector2(1030, 378), Vector2(870, 34))
	hint_label.name = "HintLabel"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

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
	configure_day(GameData.MVP_RULES, 1)
	_build_summary()
	_build_bulletin()
	_build_end()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		toggle_inspect()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Günün yerleşimi

func _has_rule(r: String) -> bool:
	return r in _rules


func _has_info_card() -> bool:
	return _has_rule(VehicleCase.REASON_EXPIRED) or _has_rule(VehicleCase.REASON_BANNED) or _has_rule(VehicleCase.REASON_WEIGHT)


## Günün kurallarına göre hangi kartların/düğmelerin görüneceğini ve kart boyutlarını ayarlar.
## Gün başında (araç gelmeden) çağrılır.
func configure_day(rules: Array, day_number: int) -> void:
	_rules = rules
	_day_number = day_number
	var n := 2
	if _has_info_card():
		n += 1
	if _has_rule(VehicleCase.REASON_REGISTRATION):
		n += 1
	if _has_rule(VehicleCase.REASON_HIDDEN):
		n += 1
	rules_card.visible = _has_info_card()
	reg_card.visible = _has_rule(VehicleCase.REASON_REGISTRATION)
	scan_button.visible = _has_rule(VehicleCase.REASON_HIDDEN)
	xray_card.visible = false
	var cards: Array[DocumentCard] = [permit_card, bill_card, rules_card, reg_card, xray_card]
	if n <= 2:
		# 1. gün: MVP yerleşimi (iri yazı, iki geniş kart)
		_opts = {}
		_rules_opts = {}
		cards_box.position = Vector2(60, 60)
		cards_box.add_theme_constant_override("separation", 60)
		for card in cards:
			card.custom_minimum_size = Vector2(520, 280)
			card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			card.set_margin(18)
	else:
		var value_size := 34 if n == 3 else (30 if n == 4 else 28)
		var caption_size := 20 if n < 5 else 18
		var title_size := 28 if n < 5 else 26
		_opts = {"inline": true, "value_size": value_size, "caption_size": caption_size, "title_size": title_size}
		_rules_opts = {"inline": false, "value_size": 22, "caption_size": caption_size, "title_size": title_size}
		cards_box.position = Vector2(40, 52)
		cards_box.add_theme_constant_override("separation", 10)
		var ratios := {permit_card: 1.0, bill_card: 1.0, rules_card: 1.35, reg_card: 0.85, xray_card: 0.95}
		for card in cards:
			card.custom_minimum_size = Vector2(0, 0)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			card.size_flags_stretch_ratio = ratios[card]
			card.set_margin(12)
	cards_box.size = Vector2(1560 if n <= 2 else 1580, 316)
	for card in cards:
		card.setup(card.get_title(), [], _opts)
	_refresh_stamps()


## Araç durunca belgeleri doldurur; alan değerleri İNCELE hedefi olarak kaydedilir.
func show_case(c: VehicleCase, rules: Array = VehicleCase.ALL_REASONS, today: String = GameData.GAME_DATE) -> void:
	_case = c
	if _rules != rules:
		configure_day(rules, _day_number)
	inspect.case_data = c
	inspect.rules = rules
	inspect.today = today
	_scan_done = false
	var permit_rows := [
		["Sürücü:", c.driver_name],
		["Plaka:", c.permit_plate, RuleChecker.FIELD_PERMIT_PLATE],
	]
	if _has_rule(VehicleCase.REASON_EXPIRED):
		permit_rows.append(["Son geçerlilik:", GameData.format_date(c.permit_expiry), RuleChecker.FIELD_PERMIT_EXPIRY])
	permit_card.setup("GİRİŞ İZNİ", permit_rows, _opts)

	var bill_rows := [["Plaka:", c.bill_plate, RuleChecker.FIELD_BILL_PLATE]]
	if _has_rule(VehicleCase.REASON_BANNED):
		bill_rows.append(["Yük:", c.declared_cargo, RuleChecker.FIELD_BILL_CARGO])
	if _has_rule(VehicleCase.REASON_WEIGHT):
		bill_rows.append(["Ağırlık:", GameData.format_kg(c.declared_weight), RuleChecker.FIELD_BILL_WEIGHT])
	if _has_rule(VehicleCase.REASON_SEAL):
		bill_rows.append(["Mühür:", c.bill_seal, RuleChecker.FIELD_BILL_SEAL])
	bill_card.setup("KONŞİMENTO", bill_rows, _opts)

	if _has_info_card():
		var rule_rows := []
		if _has_rule(VehicleCase.REASON_EXPIRED):
			rule_rows.append(["Bugünün tarihi:", GameData.format_date(today), RuleChecker.FIELD_RULES_DATE])
		if _has_rule(VehicleCase.REASON_BANNED):
			rule_rows.append(["Yasaklı yükler:", _banned_text(), RuleChecker.FIELD_RULES_BANNED])
		if _has_rule(VehicleCase.REASON_WEIGHT):
			rule_rows.append(["Ağırlık toleransı: %%%d" % roundi(GameData.WEIGHT_TOLERANCE * 100.0), ""])
		rules_card.setup("KURALLAR", rule_rows, _rules_opts)

	if _has_rule(VehicleCase.REASON_REGISTRATION):
		reg_card.setup("RUHSAT", [
			["Plaka:", c.reg_plate, RuleChecker.FIELD_REG_PLATE],
			["Araç türü:", c.reg_type, RuleChecker.FIELD_REG_TYPE],
		], _opts)

	# X-Ray kartı TARA'ya basılana kadar gizli; içeriği şimdiden hazırlanır
	if _has_rule(VehicleCase.REASON_HIDDEN):
		xray_card.setup("X-RAY", [
			["Gerçek yük:", c.actual_cargo],
			["Beyan dışı eşya:", c.hidden_item if c.hidden_item != "" else "Yok", RuleChecker.FIELD_XRAY_CONTENT],
		], _opts)
		xray_card.visible = false

	for card in [permit_card, bill_card, rules_card, reg_card]:
		var fields: Dictionary = card.get_field_controls()
		for field in fields:
			inspect.register_target(field, fields[field])


## X-Ray taraması: kartı açar ve içeriğini İNCELE hedefi yapar. Araç başına bir kez; araç değişince kart kapanır.
func scan() -> void:
	if not _stamps_enabled or _scan_done or not _has_rule(VehicleCase.REASON_HIDDEN) or _case == null:
		return
	_scan_done = true
	xray_card.visible = true
	var fields: Dictionary = xray_card.get_field_controls()
	for field in fields:
		inspect.register_target(field, fields[field])
	_refresh_stamps()


func is_scanned() -> bool:
	return _scan_done


## Sahne alanları (tartı, mühür etiketi, araç...) İNCELE hedefi olarak buradan kaydedilir (kalıcı).
func register_scene_target(field: String, ctrl: Control) -> void:
	inspect.register_target(field, ctrl, true)


func unregister_scene_target(field: String) -> void:
	inspect.unregister_target(field)


func clear_cards() -> void:
	_scan_done = false
	_case = null
	for card in [permit_card, bill_card, rules_card, reg_card, xray_card]:
		card.clear()
	xray_card.visible = false
	inspect.unregister_transient()
	inspect.reset()
	inspect_button.set_pressed_no_signal(false)
	_update_inspect_button()
	inspect_label.text = ""
	inspect.case_data = null
	_refresh_stamps()


func set_stamps_enabled(enabled: bool) -> void:
	_stamps_enabled = enabled
	_refresh_stamps()


## GEÇ: araç dururken hep aktif. GEÇME: yalnız en az bir tutarsızlık işaretliyse.
func _refresh_stamps() -> void:
	pass_button.disabled = not _stamps_enabled
	reject_button.disabled = not (_stamps_enabled and inspect.has_flags())
	inspect_button.disabled = not _stamps_enabled
	scan_button.disabled = not _stamps_enabled or _scan_done
	scan_button.text = "TARANDI" if _scan_done else "TARA"
	hint_label.text = HINT_REJECT if (_stamps_enabled and not inspect.has_flags()) else ""


func toggle_inspect() -> void:
	if not _stamps_enabled or _overlay_open():
		return
	set_inspect(not inspect.inspect_on)


func _overlay_open() -> bool:
	return summary_overlay.visible or bulletin_overlay.visible or end_overlay.visible


func set_inspect(on: bool) -> void:
	inspect.set_inspect_mode(on)
	inspect_button.set_pressed_no_signal(on)
	_update_inspect_button()
	if not on:
		inspect_label.text = inspect_label.text if inspect.has_flags() else ""


func _update_inspect_button() -> void:
	inspect_button.text = "İNCELE: AÇIK" if inspect.inspect_on else "İNCELE [Space]"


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
	info_label.text = "Gün %d/%d    Saat %s    Araç %d/%d    Para %d ₺    Hata %d    Uyarı %d/%d" % [
		_day_number, GameData.LAST_DAY, day.time_string(), day.vehicle_number(), day.total_vehicles(), day.money,
		day.wrong_count, day.warning_count, GameData.FREE_WARNINGS_PER_DAY]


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


# ---------------------------------------------------------------- Bülten / özet / oyun sonu

## Gün başı Gümrük Bülteni. Gün boyunca saat ve araçlar "Mesaiye başla"ya basılana kadar durur.
func show_bulletin(dr: DayRules, day_number: int, money: int) -> void:
	set_stamps_enabled(false)
	clear_cards()
	set_message("")
	hide_summary()
	end_overlay.visible = false
	if dr != null:
		bulletin_title.text = dr.bulletin_title
		bulletin_body.text = dr.bulletin_text
	else:
		bulletin_title.text = "Gümrük Bülteni"
		bulletin_body.text = "Bugünün kuralı: izin ve konşimentodaki plakalar uyuşmalı."
	bulletin_info.text = "Gün %d/%d        Para: %d ₺        Günlük gider: %d ₺" % [
		day_number, GameData.LAST_DAY, money, GameData.DAILY_EXPENSE]
	bulletin_overlay.visible = true


func hide_bulletin() -> void:
	bulletin_overlay.visible = false


func is_bulletin_visible() -> bool:
	return bulletin_overlay.visible


## Gün sonu özetini İşlem Alanı'nın üstüne açar. report: CareerState.end_day() sonucu.
func show_summary(day: DayState, report: Dictionary) -> void:
	set_stamps_enabled(false)
	inspect.reset()
	var cause := "Tüm araçlar kontrol edildi." if day.finish_cause == DayState.CAUSE_ALL_DONE else "Mesai bitti (17:00)."
	var t := "GÜN SONU - %s\n%s\n\n" % [day.date_string(), cause]
	t += "Doğru karar: %d\nYanlış karar: %d\n" % [day.correct_count, day.wrong_count]
	t += "Kontrol edilen araç: %d/%d\n" % [day.correct_count + day.wrong_count, day.total_vehicles()]
	t += "Uyarı: %d (ilk %d ücretsiz)\n" % [day.warning_count, GameData.FREE_WARNINGS_PER_DAY]
	t += "Kesilen ceza: %d ₺" % day.penalty_total
	summary_label.text = t
	var c := "GÜN %d / %d\n\n" % [report["day_number"], GameData.LAST_DAY]
	c += "Gün kazancı: %d ₺\nGünlük gider: -%d ₺\n" % [report["earned"], report["expense"]]
	c += "Net: %d ₺\n\n" % (report["earned"] - report["expense"])
	c += "Toplam para: %d ₺\n" % report["money"]
	c += "Eksi bakiye günü: %d/%d" % [report["negative_days"], GameData.BANKRUPT_DAYS]
	career_label.text = c
	var m_text := ""
	if day.mistakes.is_empty():
		m_text = "Hiç hata yapmadın!"
	else:
		m_text = "Hatalar:\n"
		for m in day.mistakes:
			var pen := " [−%d ₺]" % m["penalty"] if m["penalty"] > 0 else ""
			m_text += "- %s (%s): %s%s\n" % [m["plate"], m["vehicle_type"], m["reason_text"], pen]
	mistakes_label.text = m_text
	restart_button.text = "Sonraki gün"
	summary_overlay.visible = true


## Oyun sonu ekranı: iflas ya da 7. gün bitti ("Oyun tamamlandı"). report: CareerState.end_day() sonucu.
func show_end(report: Dictionary) -> void:
	set_stamps_enabled(false)
	inspect.reset()
	summary_overlay.visible = false
	bulletin_overlay.visible = false
	if report["game_over"]:
		end_title.text = "İflas: iki gün üst üste borçta kaldın"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40))
	else:
		end_title.text = "Oyun tamamlandı"
		end_title.add_theme_color_override("font_color", Color(0.55, 0.90, 0.55))
	var t := "Gün %d/%d" % [report["day_number"], GameData.LAST_DAY]
	t += "    Son gün kazancı: %d ₺ (gider -%d ₺)\n\n" % [report["earned"], report["expense"]]
	t += "Toplam para: %d ₺\n" % report["money"]
	t += "Toplam doğru karar: %d\n" % report["total_correct"]
	t += "Toplam yanlış karar: %d" % report["total_wrong"]
	end_body.text = t
	end_button.text = "Yeni oyun"
	end_overlay.visible = true


func hide_summary() -> void:
	summary_overlay.visible = false


func is_summary_visible() -> bool:
	return summary_overlay.visible


func is_end_visible() -> bool:
	return end_overlay.visible


func _on_stamp(pass_it: bool) -> void:
	decision_made.emit(pass_it, "" if pass_it else inspect.marked_reason())


# ---------------------------------------------------------------- Kurulum yardımcıları

func _card(node_name: String, title: String) -> DocumentCard:
	var card := DocumentCard.new()
	card.name = node_name
	card.set_title(title)
	cards_box.add_child(card)
	return card


func _inspect_button() -> Button:
	var b := Button.new()
	b.name = "InspectButton"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = "İNCELE [Space]"
	b.add_theme_font_size_override("font_size", 28)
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


## Tam ekran (İşlem Alanı boyunca) koyu panel.
func _overlay_panel(node_name: String) -> Panel:
	var p := Panel.new()
	p.name = node_name
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.11, 1.0)
	p.add_theme_stylebox_override("panel", sb)
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.visible = false
	add_child(p)
	return p


func _plain_label(parent: Node, node_name: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


## Ortalanmış dikey kutu (bülten / oyun sonu).
func _center_box(parent: Panel) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "Box"
	box.position = Vector2(260, 20)
	box.size = Vector2(1400, 436)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	parent.add_child(box)
	return box


func _build_bulletin() -> void:
	bulletin_overlay = _overlay_panel("BulletinOverlay")
	var box := _center_box(bulletin_overlay)
	bulletin_title = _plain_label(box, "BulletinTitle", 44, Color(1.0, 0.85, 0.4))
	bulletin_body = _plain_label(box, "BulletinText", 30, Color(0.92, 0.92, 0.92))
	bulletin_info = _plain_label(box, "BulletinInfo", 26, Color(0.70, 0.80, 0.95))
	bulletin_button = _big_button("Mesaiye başla", 40, Vector2(460, 90))
	bulletin_button.name = "BulletinButton"
	bulletin_button.pressed.connect(func() -> void: shift_started.emit())
	box.add_child(bulletin_button)


func _build_end() -> void:
	end_overlay = _overlay_panel("EndOverlay")
	var box := _center_box(end_overlay)
	end_title = _plain_label(box, "EndTitle", 52, Color(1.0, 0.85, 0.4))
	end_body = _plain_label(box, "EndBody", 30, Color(0.92, 0.92, 0.92))
	end_button = _big_button("Yeni oyun", 40, Vector2(460, 90))
	end_button.name = "EndButton"
	end_button.pressed.connect(func() -> void: restart_requested.emit())
	box.add_child(end_button)


## Gün sonu özeti: üç sütun (gün sayıları | kariyer | hatalar) + sağda "Sonraki gün".
func _build_summary() -> void:
	summary_overlay = _overlay_panel("SummaryOverlay")

	summary_label = _column_label("SummaryLabel", Vector2(40, 16), Vector2(420, 440), 24)
	summary_overlay.add_child(summary_label)
	career_label = _column_label("CareerLabel", Vector2(480, 16), Vector2(340, 440), 24)
	career_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	summary_overlay.add_child(career_label)
	mistakes_label = _column_label("MistakesLabel", Vector2(850, 16), Vector2(760, 440), 20)
	summary_overlay.add_child(mistakes_label)

	restart_button = _big_button("Sonraki gün", 34, Vector2(260, 110))
	restart_button.name = "RestartButton"
	restart_button.position = Vector2(1630, 160)
	restart_button.size = Vector2(260, 110)
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	summary_overlay.add_child(restart_button)


func _column_label(node_name: String, pos: Vector2, sz: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.name = node_name
	l.add_theme_font_size_override("font_size", font_size)
	l.position = pos
	l.size = sz
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	return l


func _big_button(text: String, font_size: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "focus"]:
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.25, 0.42, 0.62) if state != "hover" else Color(0.30, 0.50, 0.72)
		rsb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(state, rsb)
	return b


func _label(text: String, font_size: int, color: Color, pos: Vector2, sz: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _action_button(text: String, color: Color, pos: Vector2, sz: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	add_child(b)
	b.position = pos
	b.size = sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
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


## Yasaklı yük listesi iki satırda (Kurallar kartı yüksekliği için).
func _banned_text() -> String:
	var items := GameData.BANNED_CARGO
	var half := (items.size() + 1) / 2
	return ", ".join(items.slice(0, half)) + ",\n" + ", ".join(items.slice(half))
