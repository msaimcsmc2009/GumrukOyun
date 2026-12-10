class_name WorkArea
extends Panel
## Alt satır: sol altta **belge tepsisi**, sağ altta **İşlem Alanı**. Araç durunca belgeler (Giriş İzni, Konşimento +
## o günün kurallarına göre Kurallar, Ruhsat, Tartı Fişi, X-Ray) tepsiye kayarak gelir; oyuncu belgeleri fareyle
## sürükleyip İşlem Alanı'nda açar (DocumentDesk). İNCELE yalnızca İşlem Alanı'ndaki (açık) belgelerin alanlarıyla
## çalışır. Karar KAŞEYLE verilir: masanın sağ kenarında iki kaşe nesnesi (GEÇ / GEÇME, StampTool) durur; oyuncu
## kaşeyi sürükleyip açık bir belgenin üstüne bırakır. Hangi belgelere kaşe basılacağı StampRules'tadır; ilk kaşe
## kararı belirler, gereken tüm belgeler kaşelenince `decision_made` gider. İNCELE / TARA düğmeleri de sağ
## kenardadır. Bildirimler, Gümrük Bülteni,
## gün sonu özeti ve oyun sonu ekranı da burada. Oyun mantığını bilmez: karar sinyal olarak yukarı gider.
## İnceleme durumu InspectOverlay'dedir (alan hedefleri, işaretler, çizgi).
##
## Yerleşim (1920 x 760, ekranda y 320'den başlar; WorkArea yerel koordinatı): sol altta TEZGÂH (x 0..608, y 520..760:
## kapalı belgeler yuvadan buraya kayar; en altta cihaz şeridi main.gd'de), sağda büyük MASA = İşlem Alanı
## (x 608..1920, y 0..760: belge bölgesi 630..1660, düğme sütunu 1676..1904, altta İNCELE sonuç satırı + bildirim şeridi).
## Sol üstteki pencere (y 0..440) ve ledge main.gd'dedir; WorkArea o bölgede fareyi geçirir.

signal decision_made(pass_it: bool, marked_reason: String)
signal restart_requested
signal shift_started  # Gümrük Bülteni'ndeki "Mesaiye başla"
signal buy_inspect_requested  # gün sonu özetindeki "İNCELE satın al"
signal procedure_error(doc_kind: String)  # gerekmeyen belgeye kaşe basıldı (usul hatası; ceza main/DayState'te)
signal seal_attached(series: String)  # doğru plomba yük kapısına takıldı (karar hemen ardından gelir)
signal seal_wrong(series: String, expected: String)  # yanlış seri takıldı (usul hatası; ceza main/DayState'te)

const COLOR_BG := Color(0.20, 0.22, 0.24)
const COLOR_TRAY := Color(0.76, 0.58, 0.38)
const COLOR_DESK := Color(0.84, 0.68, 0.46)
const COLOR_PASS := Color(0.20, 0.55, 0.28)
const COLOR_REJECT := Color(0.70, 0.20, 0.18)
const COLOR_INSPECT := Color(0.25, 0.42, 0.62)
const COLOR_SCAN := Color(0.40, 0.32, 0.60)
const HINT_REJECT := "GEÇME için önce İNCELE ile bir tutarsızlık işaretle"
const AREA_SIZE := Vector2(1920, 760)
const DESK_RECT := Rect2(608, 0, 1312, 760)     # büyük masa (İşlem Alanı)
const COUNTER_RECT := Rect2(0, 520, 608, 240)   # tezgâh: kapalı belgelerin geldiği yer (ekranda y 840..1080)
const BUTTON_X := 1676.0
const BUTTON_W := 228.0
const STAMP_POS_PASS := Vector2(1690, 30)       # kaşe nesnelerinin masadaki yerleri (altlarında GEÇ / GEÇME etiketi)
const STAMP_POS_REJECT := Vector2(1810, 30)
const SEAL_BOX_POS := Vector2(1676, 480)         # mühür kutusu (düğme sütununun altı; kutu 228 x 208, y 480..688)
const DOC_OPTS := {"inline": true, "value_size": 30, "caption_size": 20, "title_size": 26}
const RULES_OPTS := {"inline": false, "value_size": 22, "caption_size": 20, "title_size": 26}

var permit_card: DocumentCard
var bill_card: DocumentCard
var rules_card: DocumentCard
var reg_card: DocumentCard
var slip_card: DocumentCard   # Tartı Fişi: tartının ölçtüğü ağırlık (ağırlık kuralı olan günlerde)
var xray_card: DocumentCard
var desk: DocumentDesk
var tray_panel: Panel
var desk_panel: Panel
var tray_hint: Label
var pass_stamp: StampTool       # masadaki yeşil GEÇ kaşesi
var reject_stamp: StampTool     # masadaki kırmızı GEÇME kaşesi
var seal_box: SealBox           # plomba kutusu (SEAL_FEATURE; yalnız plomba beklenirken görünür)
var seal_door: Panel            # sürüklerken yük kapısı vurgusu
var seal_drop_rect := Rect2()   # penceredeki aracın yük kapısı (WorkArea yerel; main her araçta verir)
var inspect_button: Button
var scan_button: Button
var message_panel: Panel
var message_label: Label
var inspect_label: Label
var hint_label: Label
var inspect: InspectOverlay
var summary_overlay: Panel
var summary_label: Label
var career_label: Label
var restart_button: Button
var buy_button: Button
var buy_label: Label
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
var inspect_unlocked := true  # İNCELE satın alındı mı (main her günde CareerState'ten verir)
var _case: VehicleCase
var _decision_set := false         # ilk kaşe basıldı mı (karar kilitlendi)
var _decision_pass := false
var _marked_reason := ""           # GEÇME kararı kilitlenirken işaretli neden
var _stamped: Dictionary = {}      # kaşelenen gerekli belge kimlikleri
var _decision_done := false        # karar tamamlandı, decision_made gönderildi
var _required: Array[String] = []  # bu araçta kaşelenecek belgeler (StampRules)
var _awaiting_seal := false        # GEÇ kaşeleri tamam, plomba bekleniyor
var _seal_series := ""             # bugünün doğru serisi


func _init() -> void:
	name = "WorkArea"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var table: Control = Art.tiled("ui/table", "Table", COUNTER_RECT.size)
	if table == null:
		var tr := ColorRect.new()
		tr.name = "Table"
		tr.size = COUNTER_RECT.size
		tr.color = COLOR_TRAY
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		table = tr
	table.position = COUNTER_RECT.position
	add_child(table)

	# Sol alt: belge tepsisi; sağ alt: İşlem Alanı
	tray_panel = Panel.new()  # tezgâh bölgesi (yalnız ad/konum; görünür zemin Table)
	tray_panel.name = "TrayPanel"
	tray_panel.position = COUNTER_RECT.position
	tray_panel.size = COUNTER_RECT.size
	tray_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(tray_panel)
	tray_hint = _label_on(tray_panel, "TrayHint", "belge bekleniyor", 22, Color(0.45, 0.32, 0.20, 0.55), Vector2(0, 40))
	tray_hint.size = Vector2(COUNTER_RECT.size.x, 40)
	tray_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var desk_ground: Control = Art.tiled("ui/desk", "DeskGround", DESK_RECT.size)
	if desk_ground != null:
		desk_ground.position = DESK_RECT.position
		add_child(desk_ground)
	desk_panel = _zone_panel("DeskPanel", DESK_RECT.position, DESK_RECT.size, COLOR_DESK, "ui/desk_edge", desk_ground == null)

	inspect_button = _inspect_button()
	inspect_button.position = Vector2(BUTTON_X, 264)
	inspect_button.size = Vector2(BUTTON_W, 60)
	add_child(inspect_button)

	scan_button = _action_button("TARA", COLOR_SCAN, Vector2(BUTTON_X, 334), Vector2(BUTTON_W, 56), 28)
	scan_button.name = "ScanButton"
	scan_button.visible = false
	scan_button.pressed.connect(scan)

	hint_label = _label("", 20, Color(1.0, 0.85, 0.4), Vector2(BUTTON_X, 400), Vector2(BUTTON_W, 110))
	hint_label.name = "HintLabel"
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	inspect_label = _label("", 24, Color(0.85, 0.9, 1.0), Vector2(640, 640), Vector2(1020, 34))
	inspect_label.name = "InspectLabel"
	inspect_label.clip_text = true
	Art.use_value_font(inspect_label, 24)

	message_panel = Panel.new()
	message_panel.name = "MessagePanel"
	message_panel.position = Vector2(640, 690)
	message_panel.size = Vector2(1264, 56)
	message_panel.visible = false
	add_child(message_panel)
	message_label = Label.new()
	message_label.name = "MessageLine"
	message_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	message_label.offset_left = 16
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Art.use_value_font(message_label, 28)
	message_label.clip_text = true
	message_panel.add_child(message_label)

	# Belgeler: tepsi <-> İşlem Alanı sürükle-bırak katmanı (düğmelerin ve panellerin üstünde)
	desk = DocumentDesk.new()
	desk.size = AREA_SIZE
	add_child(desk)
	permit_card = _card("PermitCard", "GİRİŞ İZNİ", "permit", 540.0)
	bill_card = _card("BillCard", "KONŞİMENTO", "bill", 480.0)
	rules_card = _card("RulesCard", "KURALLAR", "rules", 540.0)
	reg_card = _card("RegCard", "RUHSAT", "reg", 500.0)
	slip_card = _card("SlipCard", "TARTI FİŞİ", "slip", 400.0)
	xray_card = _card("XrayCard", "X-RAY", "xray", 480.0)
	desk.card_opened.connect(_on_card_opened)
	desk.card_closed.connect(_on_card_closed)

	inspect = InspectOverlay.new()
	inspect.result_changed.connect(_on_inspect_result)
	inspect.flags_changed.connect(_refresh_stamps)
	add_child(inspect)

	# Kaşe nesneleri: belgelerin (desk) üstünde; sürüklenirken en öne gelir
	pass_stamp = StampTool.new(true)
	reject_stamp = StampTool.new(false)
	for tool in [pass_stamp, reject_stamp]:
		add_child(tool)
		tool.released.connect(_on_stamp_released)
	pass_stamp.place_at(STAMP_POS_PASS)
	reject_stamp.place_at(STAMP_POS_REJECT)

	# Plomba (SEAL_FEATURE): kapı vurgusu + mühür kutusu; yalnız plomba beklenirken görünür
	seal_door = Panel.new()
	seal_door.name = "SealDoorHighlight"
	seal_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_door.visible = false
	var door_sb := StyleBoxFlat.new()
	door_sb.bg_color = Color(1.0, 0.85, 0.2, 0.16)
	door_sb.set_border_width_all(4)
	door_sb.border_color = Color(1.0, 0.85, 0.2, 0.85)
	door_sb.set_corner_radius_all(6)
	seal_door.add_theme_stylebox_override("panel", door_sb)
	add_child(seal_door)
	seal_box = SealBox.new()
	seal_box.position = SEAL_BOX_POS
	seal_box.tag_dropped.connect(_on_seal_dropped)
	seal_box.drag_changed.connect(_on_seal_drag_changed)
	add_child(seal_box)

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


## Günün kurallarına göre hangi düğmelerin görüneceğini ayarlar. Belgeler araç durunca (show_case) gelir.
## Gün başında (araç gelmeden) çağrılır.
func configure_day(rules: Array, day_number: int) -> void:
	_rules = rules
	_day_number = day_number
	scan_button.visible = _has_rule(VehicleCase.REASON_HIDDEN)
	_refresh_stamps()


## Araç durunca belgeleri hazırlar ve tepsiye getirir. Belgeler tepsiden İşlem Alanı'na sürüklenince alan
## değerleri İNCELE hedefi olarak kaydedilir. time_text: Tartı Fişi'ne basılan saat.
func show_case(c: VehicleCase, rules: Array = VehicleCase.ALL_REASONS, today: String = GameData.GAME_DATE, time_text: String = "") -> void:
	_case = c
	if _rules != rules:
		configure_day(rules, _day_number)
	inspect.case_data = c
	inspect.rules = rules
	inspect.today = today
	_scan_done = false
	_reset_stamp_session()
	_required = StampRules.required_docs(_day_number, c.vehicle_type, _has_rule(VehicleCase.REASON_WEIGHT))
	var present: Array = []

	var permit_rows := [
		["Sürücü:", c.driver_name],
		["Plaka:", c.permit_plate, RuleChecker.FIELD_PERMIT_PLATE],
	]
	if _has_rule(VehicleCase.REASON_EXPIRED):
		permit_rows.append(["Son geçerlilik:", GameData.format_date(c.permit_expiry), RuleChecker.FIELD_PERMIT_EXPIRY])
	permit_card.setup("GİRİŞ İZNİ", permit_rows, DOC_OPTS)
	permit_card.set_vehicle_type(c.vehicle_type)
	permit_card.set_footer("SERİ NO %06d" % (c.permit_plate.hash() % 1000000))
	present.append(permit_card)

	var bill_rows := [["Plaka:", c.bill_plate, RuleChecker.FIELD_BILL_PLATE]]
	if _has_rule(VehicleCase.REASON_BANNED):
		bill_rows.append(["Yük:", c.declared_cargo, RuleChecker.FIELD_BILL_CARGO])
	if _has_rule(VehicleCase.REASON_WEIGHT):
		bill_rows.append(["Ağırlık:", GameData.format_kg(c.declared_weight), RuleChecker.FIELD_BILL_WEIGHT])
	if _has_rule(VehicleCase.REASON_SEAL):
		bill_rows.append(["Mühür:", c.bill_seal, RuleChecker.FIELD_BILL_SEAL])
	bill_card.setup("KONŞİMENTO", bill_rows, DOC_OPTS)
	bill_card.set_footer("BELGE NO %06d" % (c.bill_plate.hash() % 1000000))
	present.append(bill_card)

	if _has_info_card():
		var rule_rows := []
		if _has_rule(VehicleCase.REASON_EXPIRED):
			rule_rows.append(["Bugünün tarihi:", GameData.format_date(today), RuleChecker.FIELD_RULES_DATE])
		if _has_rule(VehicleCase.REASON_BANNED):
			rule_rows.append(["Yasaklı yükler:", _banned_text(), RuleChecker.FIELD_RULES_BANNED])
		if _has_rule(VehicleCase.REASON_WEIGHT):
			rule_rows.append(["Ağırlık toleransı: %%%d" % roundi(GameData.WEIGHT_TOLERANCE * 100.0), ""])
		for line in StampRules.booklet_lines(_day_number):
			rule_rows.append([line, ""])
		var seal_line := SealRules.booklet_line(DayRules.load_day(_day_number))
		if seal_line != "":
			rule_rows.append([seal_line, ""])
		rules_card.setup("KURALLAR", rule_rows, RULES_OPTS)
		present.append(rules_card)

	if _has_rule(VehicleCase.REASON_REGISTRATION):
		reg_card.setup("RUHSAT", [
			["Plaka:", c.reg_plate, RuleChecker.FIELD_REG_PLATE],
			["Araç türü:", c.reg_type, RuleChecker.FIELD_REG_TYPE],
		], DOC_OPTS)
		present.append(reg_card)

	# Tartı Fişi: tartının ölçtüğü gerçek ağırlık (Konşimento'daki beyan ağırlığıyla karşılaştırılır)
	if _has_rule(VehicleCase.REASON_WEIGHT):
		var slip_rows := [
			["Plaka:", c.actual_plate],
			["Ağırlık:", GameData.format_kg(c.actual_weight), RuleChecker.FIELD_SLIP_WEIGHT],
			["Tarih:", GameData.format_date(today)],
		]
		if time_text != "":
			slip_rows.append(["Saat:", time_text])
		slip_card.setup("TARTI FİŞİ", slip_rows, DOC_OPTS)
		present.append(slip_card)

	# X-Ray kartı TARA'ya basılana kadar gelmez; içeriği şimdiden hazırlanır
	if _has_rule(VehicleCase.REASON_HIDDEN):
		xray_card.setup("X-RAY", [
			["Gerçek yük:", c.actual_cargo],
			["Beyan dışı eşya:", c.hidden_item if c.hidden_item != "" else "Yok", RuleChecker.FIELD_XRAY_CONTENT],
		], DOC_OPTS)

	desk.present(present)
	_update_tray_hint()
	_refresh_stamps()


## X-Ray taraması: kart tepsiye gelir; İşlem Alanı'na açılınca içeriği İNCELE hedefi olur.
## Araç başına bir kez; araç değişince kart kapanır.
func scan() -> void:
	if not _stamps_enabled or _scan_done or not _has_rule(VehicleCase.REASON_HIDDEN) or _case == null:
		return
	_scan_done = true
	Sfx.play("scan")
	desk.present([xray_card])
	_update_tray_hint()
	_refresh_stamps()


func is_scanned() -> bool:
	return _scan_done


## Tepsideki tüm belgeleri İşlem Alanı'nda açar (sürüklemeye eşdeğer kısayol; testler kullanır).
func open_all_documents() -> void:
	desk.open_all()


## Pencere öğeleri (mühür etiketi, araç...) İNCELE hedefi olarak buradan kaydedilir (kalıcı).
func register_scene_target(field: String, ctrl: Control) -> void:
	inspect.register_target(field, ctrl, true)


func unregister_scene_target(field: String) -> void:
	inspect.unregister_target(field)


func clear_cards() -> void:
	_scan_done = false
	_reset_stamp_session()
	_required = []
	_case = null
	desk.dismiss_all()
	for card in desk.cards:
		card.clear()
	inspect.unregister_transient()
	inspect.reset()
	inspect_button.set_pressed_no_signal(false)
	_update_inspect_button()
	inspect_label.text = ""
	inspect.case_data = null
	_update_tray_hint()
	_refresh_stamps()


func _update_tray_hint() -> void:
	tray_hint.visible = desk.present_count() == 0


## Belge İşlem Alanı'na açıldı: alanları İNCELE hedefi olur.
func _on_card_opened(card: DocumentCard) -> void:
	var fields: Dictionary = card.get_field_controls()
	for field in fields:
		inspect.register_target(field, fields[field])


## Belge tepsiye döndü: alanları hedef olmaktan çıkar, ona bağlı işaretler silinir.
func _on_card_closed(card: DocumentCard) -> void:
	var fields: Dictionary = card.get_field_controls()
	for field in fields:
		inspect.drop_field(field)


func set_stamps_enabled(enabled: bool) -> void:
	_stamps_enabled = enabled
	_refresh_stamps()


## Kaşelerin ve düğmelerin durumu. GEÇ kaşesi: araç dururken aktif. GEÇME kaşesi: İNCELE açıksa en az bir işaretli
## tutarsızlık ister (kilitliyken doğrudan). İlk kaşeden sonra zıt renk söner.
func _refresh_stamps() -> void:
	pass_stamp.enabled = can_stamp(true)
	reject_stamp.enabled = can_stamp(false)
	inspect_button.disabled = not (_stamps_enabled and inspect_unlocked)
	scan_button.disabled = not _stamps_enabled or _scan_done
	scan_button.text = "TARANDI" if _scan_done else "TARA"
	hint_label.text = HINT_REJECT if (_stamps_enabled and inspect_unlocked and not inspect.has_flags()) else ""
	if _awaiting_seal:
		hint_label.text = SealRules.HINT
	seal_box.set_tags_enabled(_awaiting_seal and _stamps_enabled)


## İNCELE cihazı satın alındı mı (main gün başında / satın almada çağırır). Kilitliyken mod kapanır.
func set_inspect_unlocked(unlocked: bool) -> void:
	inspect_unlocked = unlocked
	if not unlocked and inspect.inspect_on:
		set_inspect(false)
	_update_inspect_button()
	_refresh_stamps()


func toggle_inspect() -> void:
	if not _stamps_enabled or not inspect_unlocked or _overlay_open():
		return
	set_inspect(not inspect.inspect_on)


func _overlay_open() -> bool:
	return summary_overlay.visible or bulletin_overlay.visible or end_overlay.visible


func set_inspect(on: bool) -> void:
	if on and not inspect_unlocked:
		inspect_button.set_pressed_no_signal(false)
		return
	inspect.set_inspect_mode(on)
	inspect_button.set_pressed_no_signal(on)
	_update_inspect_button()
	if not on:
		inspect_label.text = inspect_label.text if inspect.has_flags() else ""


func _update_inspect_button() -> void:
	if not inspect_unlocked:
		inspect_button.text = "İNCELE (kilitli)"
	else:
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
## extra: bültene eklenen kısa not (İNCELE duyurusu vb.), "" = yok.
func show_bulletin(dr: DayRules, day_number: int, money: int, extra: String = "") -> void:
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
	var seal_text := SealRules.bulletin_line(dr, day_number)
	if seal_text != "":
		bulletin_body.text += "\n\n" + seal_text
	if extra != "":
		bulletin_body.text += "\n\n" + extra
	bulletin_info.text = "Gün %d/%d       Para: %d ₺        Günlük gider: %d ₺" % [
		day_number, GameData.LAST_DAY, money, GameData.DAILY_EXPENSE]
	bulletin_overlay.visible = true


func hide_bulletin() -> void:
	bulletin_overlay.visible = false


func is_bulletin_visible() -> bool:
	return bulletin_overlay.visible


## Gün sonu özetini alt satırın üstüne açar. report: CareerState.end_day() sonucu.
## unlocked: İNCELE alınmışsa satın alma düğmesi "İNCELE alındı" olur.
func show_summary(day: DayState, report: Dictionary, unlocked: bool = true) -> void:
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
	_update_buy_button(unlocked, report["money"])
	summary_overlay.visible = true


## İNCELE satın alma düğmesi: alındıysa "İNCELE alındı", para yetmiyorsa devre dışı + eksik tutar.
func _update_buy_button(unlocked: bool, money: int) -> void:
	var price := GameData.INSPECT_PRICE
	if unlocked:
		buy_button.text = "İNCELE alındı"
		buy_button.disabled = true
		buy_label.text = "Space ile açıp kapatabilirsin."
	elif money >= price:
		buy_button.text = "İNCELE satın al\n(%d ₺)" % price
		buy_button.disabled = false
		buy_label.text = "Kalıcı: kariyer boyunca açık kalır."
	else:
		buy_button.text = "İNCELE satın al\n(%d ₺)" % price
		buy_button.disabled = true
		buy_label.text = "Para yetmiyor: %d ₺ eksik." % (price - money)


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


# ---------------------------------------------------------------- Kaşe (karar)

func _reset_stamp_session() -> void:
	_end_seal_wait()
	_decision_set = false
	_decision_done = false
	_decision_pass = false
	_marked_reason = ""
	_stamped = {}


## Bu araçta kaşelenmesi gereken belge kimlikleri ("permit" / "bill" / "slip"); araç yokken boş.
func required_docs() -> Array[String]:
	return _required


## Bu renkte kaşe şu an basılabilir mi? (araç dururken, bülten/özet kapalıyken; karar kilitliyse yalnız aynı renk;
## GEÇME: İNCELE açıkken ilk kaşe için işaretli tutarsızlık gerekir.)
func can_stamp(pass_it: bool) -> bool:
	if not _stamps_enabled:
		return false
	if _awaiting_seal:
		return false  # karar verildi, plomba bekleniyor
	if _decision_set:
		return _decision_pass == pass_it
	return pass_it or not inspect_unlocked or inspect.has_flags()


## Karar verildi mi (ilk kaşe basıldı) ve hangi yönde.
func is_decision_locked() -> bool:
	return _decision_set


func locked_decision_pass() -> bool:
	return _decision_pass


## Masada herhangi bir belgede kaşe izi var mı (main: karar sonrası belgeleri kısa süre masada tutmak için).
func has_any_stamp() -> bool:
	for c in desk.cards:
		if c.has_stamp():
			return true
	return false


## Oyuncunun kaşeyi bıraktığı noktaya (WorkArea yerel koordinatı) en üstteki AÇIK belgeye kaşe basar.
## Boş masa / kapalı belge / pencere: hiçbir şey olmaz (false).
func stamp_at(point: Vector2, pass_it: bool) -> bool:
	var kids := desk.get_children()
	for i in range(kids.size() - 1, -1, -1):
		var card := kids[i] as DocumentCard
		if card != null and card.visible and card.is_open and Rect2(card.position, card.size).has_point(point):
			return stamp_card(card, pass_it, point)
	return false


## Kartı kaşeler (sürükle-bırakla aynı yol). pos: WorkArea yerel koordinatında basma noktası (null = varsayılan nokta).
## Basıldıysa true. Reddedilir: kaşe pasif, kart kapalı/görünmez, kartta zaten kaşe var, zıt karar kilitli.
func stamp_card(card: DocumentCard, pass_it: bool, pos: Variant = null) -> bool:
	if card == null or not card.visible or not card.is_open or card.has_stamp() or not can_stamp(pass_it):
		return false
	var local: Variant = null if pos == null else (pos as Vector2) - card.position
	if not card.show_stamp(pass_it, local):
		return false
	Sfx.play("stamp_pass" if pass_it else "stamp_reject")
	if not _decision_set:
		_decision_set = true
		_decision_pass = pass_it
		_marked_reason = "" if pass_it else inspect.marked_reason()
	var kind := _doc_id(card)
	if kind in _required:
		_stamped[kind] = true
	else:
		procedure_error.emit(kind)
	_refresh_stamps()
	if not _decision_done and not _awaiting_seal and _required.size() > 0 and _stamped.size() >= _required.size():
		if _case != null and SealRules.needs_seal_for_day(_day_number, _case.vehicle_type, _decision_pass):
			_begin_seal_wait()
		else:
			_finish_decision()
	return true


## Kararı gönderir (gereken kaşeler + varsa plomba tamam).
func _finish_decision() -> void:
	_decision_done = true
	var reason := _marked_reason
	if not _decision_pass and inspect.marked_reason() != "":
		reason = inspect.marked_reason()
	decision_made.emit(_decision_pass, "" if _decision_pass else reason)


## Kolaylık (testler/kısayol): gerekli belgeleri masaya açıp hepsini aynı kararla kaşeler. Karar tamamlandıysa true.
func decide_by_stamps(pass_it: bool) -> bool:
	if _required.is_empty():
		return false
	for card in required_cards():
		if card.visible and not card.is_open:
			desk.move_to_desk(card)
	for card in required_cards():
		stamp_card(card, pass_it)
	if _awaiting_seal:
		attach_seal(_seal_series)  # testler/kısayol: doğru plomba da takılır
	return _decision_set and _stamped.size() >= _required.size()


## Gerekli belgelerin kartları.
func required_cards() -> Array[DocumentCard]:
	var out: Array[DocumentCard] = []
	for id in _required:
		out.append(card_for(id))
	return out


func card_for(doc_id: String) -> DocumentCard:
	match doc_id:
		StampRules.PERMIT: return permit_card
		StampRules.BILL: return bill_card
		StampRules.SLIP: return slip_card
	return null


func _doc_id(card: DocumentCard) -> String:
	return card.kind


## Kaşe nesnesi bırakıldı: lastik yüzün altındaki belgeye basılır (yoksa hiçbir şey olmaz; kaşe yine yerine döner).
func _on_stamp_released(tool: StampTool) -> void:
	stamp_at(tool.face_point(), tool.pass_it)


# ---------------------------------------------------------------- Plomba (SealRules / GameData.SEAL_FEATURE)

## Plomba bekleniyor mu (gereken kaşeler basıldı, kamyon/tır GEÇ).
func is_awaiting_seal() -> bool:
	return _awaiting_seal


## Bugünün doğru plomba serisi (plomba beklenmiyorsa "").
func seal_series() -> String:
	return _seal_series if _awaiting_seal else ""


func _begin_seal_wait() -> void:
	_awaiting_seal = true
	_seal_series = SealRules.series_for_day(_day_number)
	var seed_value := hash("%s/%s/%d" % [_case.permit_plate, _case.seal_number, _day_number])
	seal_box.open(SealRules.make_choices(_seal_series, seed_value))
	_refresh_stamps()


func _end_seal_wait() -> void:
	_awaiting_seal = false
	_seal_series = ""
	if seal_box != null:
		seal_box.close()


## Plomba kutudan bırakıldı: sprite merkezi yük kapısı bölgesindeyse takılır, değilse hiçbir şey olmaz (plomba kutuya döner).
func _on_seal_dropped(series: String, global_point: Vector2) -> void:
	drop_seal(global_point - global_position, series)


func _on_seal_drag_changed(on: bool) -> void:
	seal_door.visible = on and _awaiting_seal and seal_drop_rect.size != Vector2.ZERO
	seal_door.position = seal_drop_rect.position
	seal_door.size = seal_drop_rect.size


## Plombayı WorkArea yerel noktasına bırakır. Kapı bölgesi dışı / plomba beklenmiyor: false.
func drop_seal(point: Vector2, series: String) -> bool:
	if not _awaiting_seal or not _stamps_enabled or not seal_drop_rect.has_point(point):
		return false
	return attach_seal(series)


## Plombayı yük kapısına takar (bırakma doğrulaması yapılmış sayılır). Doğru seri: araca takılır, karar gider (true).
## Yanlış seri: usul hatası sinyali, plomba kutuya döner (false).
func attach_seal(series: String) -> bool:
	if not _awaiting_seal:
		return false
	if series != _seal_series:
		seal_wrong.emit(series, _seal_series)
		return false
	_awaiting_seal = false
	seal_box.close()
	seal_door.visible = false
	Sfx.play("inspect_link")
	seal_attached.emit(series)
	_refresh_stamps()
	_finish_decision()
	return true


# ---------------------------------------------------------------- Kurulum yardımcıları

func _card(node_name: String, title: String, kind: String, width: float = 460.0) -> DocumentCard:
	var card := DocumentCard.new()
	card.name = node_name
	card.open_width = width
	card.set_kind(kind)
	card.set_title(title)
	card.set_open(false)
	desk.add_card(card)
	return card


## Tepsi / İşlem Alanı zemin paneli (yalnız görsel; fareyi engellemez).
func _zone_panel(node_name: String, pos: Vector2, sz: Vector2, color: Color, art_id: String = "", center: bool = true) -> Panel:
	var p := Panel.new()
	p.name = node_name
	p.position = pos
	p.size = sz
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_only := art_id == "ui/tray_frame"  # tezgâh: yalnız ahşap kenar, içi masa dokusu (tahtalar) görünür
	var sb: StyleBox = Art.box("ui/frame_wood" if frame_only else art_id, 16.0, center and not frame_only) if art_id != "" else null
	if sb == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = color
		flat.set_border_width_all(3)
		flat.border_color = color.lightened(0.18)
		flat.set_corner_radius_all(6)
		sb = flat
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	return p


func _label_on(parent: Control, node_name: String, text: String, font_size: int, color: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Düğmeye 9-slice sprite kutularını takar (normal/hover/pressed + devre dışı için gri). Asset yoksa false.
func _apply_button_art(b: Button, tone: String, with_disabled: bool) -> bool:
	var boxes := Art.button_boxes(tone)
	var gray := Art.button_boxes("gray")
	if boxes.is_empty() or gray.is_empty():
		return false
	b.add_theme_stylebox_override("normal", boxes["normal"])
	b.add_theme_stylebox_override("hover", boxes["hover"])
	b.add_theme_stylebox_override("pressed", boxes["pressed"])
	b.add_theme_stylebox_override("focus", boxes["normal"])
	b.add_theme_stylebox_override("disabled", gray["normal"])
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	return true


## İNCELE düğmesi (aç/kapa): normal mavi, basılı (açık) kehribar, devre dışı gri.
func _inspect_button_art(b: Button) -> bool:
	var blue := Art.button_boxes("blue")
	var amber := Art.button_boxes("amber")
	var gray := Art.button_boxes("gray")
	if blue.is_empty() or amber.is_empty() or gray.is_empty():
		return false
	b.add_theme_stylebox_override("normal", blue["normal"])
	b.add_theme_stylebox_override("hover", blue["hover"])
	b.add_theme_stylebox_override("pressed", amber["normal"])
	b.add_theme_stylebox_override("hover_pressed", amber["hover"])
	b.add_theme_stylebox_override("disabled", gray["normal"])
	b.add_theme_color_override("font_pressed_color", Color(0.1, 0.1, 0.1))
	b.add_theme_color_override("font_hover_pressed_color", Color(0.1, 0.1, 0.1))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	return true


func _inspect_button() -> Button:
	var b := Button.new()
	b.name = "InspectButton"
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = "İNCELE [Space]"
	b.add_theme_font_size_override("font_size", 24)
	if _inspect_button_art(b):
		return b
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
	b.toggled.connect(func(on: bool) -> void:
		Sfx.play("click")
		set_inspect(on))
	return b


## Alt satır boyunca (tepsi + İşlem Alanı) koyu panel.
func _overlay_panel(node_name: String) -> Panel:
	var p := Panel.new()
	p.name = node_name
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.14, 0.10, 1.0)
	p.add_theme_stylebox_override("panel", sb)
	p.position = DESK_RECT.position
	p.size = DESK_RECT.size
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
	box.position = Vector2(60, 40)
	box.size = Vector2(1192, 680)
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
	bulletin_button.pressed.connect(func() -> void:
		Sfx.play("click")
		shift_started.emit())
	box.add_child(bulletin_button)


func _build_end() -> void:
	end_overlay = _overlay_panel("EndOverlay")
	var box := _center_box(end_overlay)
	end_title = _plain_label(box, "EndTitle", 52, Color(1.0, 0.85, 0.4))
	end_body = _plain_label(box, "EndBody", 30, Color(0.92, 0.92, 0.92))
	end_button = _big_button("Yeni oyun", 40, Vector2(460, 90))
	end_button.name = "EndButton"
	end_button.pressed.connect(func() -> void:
		Sfx.play("click")
		restart_requested.emit())
	box.add_child(end_button)


## Gün sonu özeti: üç sütun (gün sayıları | kariyer | hatalar) + sağda "Sonraki gün".
func _build_summary() -> void:
	summary_overlay = _overlay_panel("SummaryOverlay")

	summary_label = _column_label("SummaryLabel", Vector2(30, 16), Vector2(390, 560), 24)
	summary_overlay.add_child(summary_label)
	career_label = _column_label("CareerLabel", Vector2(430, 16), Vector2(310, 560), 24)
	career_label.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	summary_overlay.add_child(career_label)
	mistakes_label = _column_label("MistakesLabel", Vector2(760, 16), Vector2(520, 560), 20)
	summary_overlay.add_child(mistakes_label)

	restart_button = _big_button("Sonraki gün", 34, Vector2(260, 110))
	restart_button.name = "RestartButton"
	restart_button.position = Vector2(30, 600)
	restart_button.size = Vector2(260, 110)
	restart_button.pressed.connect(func() -> void:
		Sfx.play("click")
		restart_requested.emit())
	summary_overlay.add_child(restart_button)

	buy_button = _big_button("İNCELE satın al", 26, Vector2(260, 100))
	buy_button.name = "BuyInspectButton"
	buy_button.position = Vector2(310, 610)
	buy_button.size = Vector2(260, 100)
	var dis := StyleBoxFlat.new()
	dis.bg_color = Color(0.20, 0.24, 0.30)
	dis.set_corner_radius_all(8)
	buy_button.add_theme_stylebox_override("disabled", dis)
	buy_button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	buy_button.pressed.connect(func() -> void:
		Sfx.play("click")
		buy_inspect_requested.emit())
	summary_overlay.add_child(buy_button)
	buy_label = _column_label("BuyInspectLabel", Vector2(590, 610), Vector2(680, 90), 20)
	buy_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	summary_overlay.add_child(buy_label)


func _column_label(node_name: String, pos: Vector2, sz: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.name = node_name
	Art.use_value_font(l, font_size)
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
	if _apply_button_art(b, "blue", false):
		return b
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
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var tone: String = {COLOR_PASS: "green", COLOR_REJECT: "red", COLOR_SCAN: "purple"}.get(color, "")
	if _apply_button_art(b, tone, true):
		return b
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


## Yasaklı yük listesi iki satırda (Kurallar belgesi yüksekliği için).
func _banned_text() -> String:
	var items := GameData.BANNED_CARGO
	var half := (items.size() + 1) / 2
	return ", ".join(items.slice(0, half)) + ",\n" + ", ".join(items.slice(half))
