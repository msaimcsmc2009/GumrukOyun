class_name InspectOverlay
extends Control
## İNCELE modu: tıklanabilir alan hedefleri (alan kimliği -> Control), seçim, tutarsızlık işaretleri ve
## kırmızı bağlantı çizgileri. Hedef herhangi bir Control olabilir (belge kartı satırı, sahnedeki tartı, mühür
## etiketi...): register_target() ile kaydedilir, tüm ekran koordinatlarında çizilir (top_level).
## Karşılaştırma mantığı RuleChecker.compare'dedir; burası yalnızca arayüz durumunu tutar.

signal result_changed(kind: String, text: String)  # kind: "inconsistent" | "consistent" | "incomparable" | "info" | ""
signal flags_changed

const COLOR_CANDIDATE := Color(0.45, 0.75, 1.0, 0.55)
const COLOR_SELECTED := Color(1.0, 0.85, 0.2)
const COLOR_FLAG := Color(0.95, 0.15, 0.12)

var case_data: VehicleCase
var rules: Array = VehicleCase.ALL_REASONS
var today: String = GameData.GAME_DATE
var inspect_on := false

var _targets: Dictionary = {}  # alan kimliği -> {"ctrl": Control, "persistent": bool, "old_filter": int}
var _selected := ""
var _flags: Array[Dictionary] = []  # {a, b, reason}


func _init() -> void:
	name = "InspectOverlay"
	top_level = true
	position = Vector2.ZERO
	size = Vector2(1920, 1080)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Hedefler hareket edebilir (araç) ya da yerleşim sonradan oturabilir: işaret varken her karede yeniden çiz.
func _process(_delta: float) -> void:
	if inspect_on or not _flags.is_empty() or _selected != "":
		queue_redraw()


## Bir Control'ü tıklanabilir alan hedefi olarak kaydeder. persistent=true: araç değişince silinmez (sahne alanları).
func register_target(field: String, ctrl: Control, persistent: bool = false) -> void:
	var already: bool = _targets.has(field) and _targets[field]["ctrl"] == ctrl
	_targets[field] = {"ctrl": ctrl, "persistent": persistent, "old_filter": ctrl.mouse_filter}
	if not already:
		ctrl.gui_input.connect(_on_target_input.bind(field))
	_apply_filter(field)
	queue_redraw()


## Tek bir hedefi siler (kural o gün aktif değilse sahne hedefi kaldırılır).
func unregister_target(field: String) -> void:
	if _targets.has(field):
		var ctrl = _targets[field]["ctrl"]
		if is_instance_valid(ctrl):
			(ctrl as Control).mouse_filter = _targets[field]["old_filter"]
			var cb := _on_target_input.bind(field)
			if (ctrl as Control).gui_input.is_connected(cb):
				(ctrl as Control).gui_input.disconnect(cb)
		_targets.erase(field)
	queue_redraw()


## Belge İşlem Alanı'ndan tepsiye dönünce: alanı hedeflerden çıkarır, seçimini ve o alana bağlı işaretleri siler.
func drop_field(field: String) -> void:
	unregister_target(field)
	if _selected == field:
		_selected = ""
	var kept: Array[Dictionary] = []
	for f in _flags:
		if f["a"] != field and f["b"] != field:
			kept.append(f)
	if kept.size() != _flags.size():
		_flags = kept
		flags_changed.emit()
		if _flags.is_empty():
			result_changed.emit("", "")
	queue_redraw()


func unregister_transient() -> void:
	for field in _targets.keys():
		var t: Dictionary = _targets[field]
		if not t["persistent"]:
			_targets.erase(field)
	_selected = ""
	queue_redraw()


func set_inspect_mode(on: bool) -> void:
	inspect_on = on
	_selected = ""
	for field in _targets:
		_apply_filter(field)
	if on:
		result_changed.emit("info", "İNCELE açık: karşılaştırmak için iki alana tıkla")
	queue_redraw()


## Yeni araç / gün sonu: tüm seçim ve işaretleri temizler (mod açık/kapalı durumu da kapanır).
func reset() -> void:
	_flags.clear()
	set_inspect_mode(false)
	result_changed.emit("", "")
	flags_changed.emit()


func has_flags() -> bool:
	return not _flags.is_empty()


func flagged_reasons() -> Array[String]:
	var out: Array[String] = []
	for f in _flags:
		out.append(f["reason"])
	return out


## GEÇME kararıyla kaydedilecek neden (ilk işaretlenen); yoksa "".
func marked_reason() -> String:
	return _flags[0]["reason"] if not _flags.is_empty() else ""


func selected_field() -> String:
	return _selected


## Bir alana tıklanmış gibi davranır (arayüz ve test için tek giriş noktası).
func click_field(field: String) -> void:
	if not inspect_on or case_data == null or not _targets.has(field):
		return
	if _selected == "":
		_selected = field
		result_changed.emit("info", "İlk alan seçildi; karşılaştırmak için ikinci alana tıkla")
	elif _selected == field:
		_selected = ""
		result_changed.emit("info", "Seçim kaldırıldı")
	else:
		var first := _selected
		_selected = ""
		var r := RuleChecker.compare(case_data, first, field, rules, today)
		if not r["comparable"]:
			result_changed.emit("incomparable", "Bu iki alan karşılaştırılamaz")
		elif r["reason"] == "":
			result_changed.emit("consistent", "Tutarlı")
		else:
			_add_flag(first, field, r["reason"])
			result_changed.emit("inconsistent", "Tutarsızlık: %s" % VehicleCase.reason_text(r["reason"]))
	queue_redraw()


func _add_flag(a: String, b: String, reason: String) -> void:
	for f in _flags:
		if (f["a"] == a and f["b"] == b) or (f["a"] == b and f["b"] == a):
			return
	_flags.append({"a": a, "b": b, "reason": reason})
	Sfx.play("inspect_link")
	flags_changed.emit()


func _apply_filter(field: String) -> void:
	var t: Dictionary = _targets[field]
	var ctrl: Control = t["ctrl"]
	if not is_instance_valid(ctrl):
		return
	ctrl.mouse_filter = Control.MOUSE_FILTER_STOP if inspect_on else t["old_filter"]
	ctrl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if inspect_on else Control.CURSOR_ARROW


func _on_target_input(event: InputEvent, field: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click_field(field)


func _target_rect(field: String) -> Rect2:
	if not _targets.has(field):
		return Rect2()
	var ctrl = _targets[field]["ctrl"]
	if not is_instance_valid(ctrl) or not (ctrl as Control).is_visible_in_tree():
		return Rect2()
	return (ctrl as Control).get_global_rect().grow(5.0)


func _edge_point(rect: Rect2, toward: Vector2) -> Vector2:
	var c := rect.get_center()
	var d := toward - c
	if d.is_zero_approx():
		return c
	var tx := INF if is_zero_approx(d.x) else (rect.size.x / 2.0) / absf(d.x)
	var ty := INF if is_zero_approx(d.y) else (rect.size.y / 2.0) / absf(d.y)
	return c + d * minf(tx, ty)


func _draw() -> void:
	if inspect_on:
		for field in _targets:
			var r := _target_rect(field)
			if r.size != Vector2.ZERO:
				draw_rect(r, COLOR_CANDIDATE, false, 2.0)
	for f in _flags:
		var ra := _target_rect(f["a"])
		var rb := _target_rect(f["b"])
		if ra.size == Vector2.ZERO or rb.size == Vector2.ZERO:
			continue
		draw_rect(ra, COLOR_FLAG, false, 4.0)
		draw_rect(rb, COLOR_FLAG, false, 4.0)
		var pa := _edge_point(ra, rb.get_center())
		var pb := _edge_point(rb, ra.get_center())
		draw_line(pa, pb, COLOR_FLAG, 6.0, true)
		draw_circle(pa, 7.0, COLOR_FLAG)
		draw_circle(pb, 7.0, COLOR_FLAG)
	if _selected != "":
		var rs := _target_rect(_selected)
		if rs.size != Vector2.ZERO:
			draw_rect(rs, COLOR_SELECTED, false, 5.0)
