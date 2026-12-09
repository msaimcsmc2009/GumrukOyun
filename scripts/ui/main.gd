extends Control
## Ana ekran yerleşimi — kullanıcının çizimine göre (placeholder görseller).
##
##   ┌──────────────────────────────────────────┐
##   │ Sahne: araç soldan gelir, kulübede oyuncu │  ~%55
##   ├──────────────── yol çizgisi ──────────────┤
##   │ İşlem Alanı: belgeler, GEÇ/GEÇME/İNCELE/TARA │
##   └──────────────────────────────────────────┘
##
## Akış: gün başında Gümrük Bülteni (saat durur, araç yok) -> "Mesaiye başla" -> araç gelir, belgeler dolar,
## damgalar aktifleşir -> karar -> GEÇ: araç sağa çıkar / GEÇME: sola geri döner -> sıradaki araç.
## 8 araç ya da 17:00'de gün sonu özeti -> "Sonraki gün"; iflas ya da 7. gün sonunda oyun sonu ekranı.
## Oyun mantığı DayState/CareerState'tedir; bu dosya yalnızca sahneyi kurar ve akışı yürütür.
## Sahne öğeleri (araç gövdesi, tartı, mühür etiketi) o günün kurallarına göre İNCELE hedefi olarak kaydedilir.

const SCREEN := Vector2(1920, 1080)
const GROUND_Y := 600.0                       # yol çizgisi (sahne / işlem alanı sınırı)
const ROAD_LINE_HEIGHT := 8.0

const BOOTH_X := 760.0                        # kulübe gövdesinin sol kenarı
const BOOTH_SIZE := Vector2(130, 200)
const BOOTH_TOP_Y := 200.0
const POLE_WIDTH := 14.0

const VEHICLE_FRONT_X := 680.0                # durunca aracın ön kenarı (kulübenin solunda); tür uzunluğundan bağımsız
const VEHICLE_ARRIVE_SECONDS := 2.5
const VEHICLE_LEAVE_SECONDS := 1.5
const SEAL_LABEL_SIZE := Vector2(176, 30)
const SCALE_SIGN_POS := Vector2(380, 50)
const SCALE_SIGN_SIZE := Vector2(300, 56)

const COLOR_SKY := Color(0.55, 0.70, 0.82)
const COLOR_ROAD := Color(0.12, 0.12, 0.12)
const COLOR_WORK_AREA := Color(0.20, 0.22, 0.24)
const COLOR_BOOTH := Color(0.62, 0.55, 0.42)
const COLOR_BOOTH_ROOF := Color(0.40, 0.30, 0.22)
const COLOR_WINDOW := Color(0.80, 0.90, 0.95)
const COLOR_PLAYER := Color(0.15, 0.25, 0.45)
const COLOR_WHEEL := Color(0.08, 0.08, 0.08)

var scene_root: Control
var vehicle: Control
var vehicle_visual: Control      # türe göre yeniden kurulan gövde parçaları
var vehicle_hit: Control         # scene.vehicle İNCELE hedefi (aracın tamamı)
var seal_label: Panel            # scene.seal İNCELE hedefi, araçla birlikte hareket eder
var seal_text: Label
var scale_sign: Panel            # scene.scale İNCELE hedefi (tartı göstergesi)
var scale_text: Label
var work_area: WorkArea
var day: DayState
var career := CareerState.new()
var _day_report: Dictionary = {}  # end_day sonucu (gün sonu özeti için)
var _tween: Tween
var _leaving := false  # karar sonrası araç çıkış animasyonunda
var _shift_active := false  # bülten kapandı, mesai sürüyor (saat akar)
var _summary_shown := false
var _stop_x := 0.0


func _ready() -> void:
	_build_scene()
	_build_work_area()
	career.new_game()
	_start_day()


func _process(delta: float) -> void:
	if day == null or not _shift_active:
		return
	if day.is_finished():
		if not _leaving:
			_show_summary()
		return
	day.tick(delta)
	work_area.update_info(day)
	if day.is_finished() and not _leaving:
		_show_summary()


## Özet / oyun sonu ekranındaki ana buton: oyun bitti/tamamlandıysa yeni oyun, değilse sonraki gün.
func _on_continue_requested() -> void:
	if career.game_over or career.completed:
		career.new_game()
	else:
		career.next_day()
	_start_day()


## Yeni gün: kurallara göre ekranı hazırlar, Gümrük Bülteni'ni açar (saat/araç bülten kapanana kadar durur).
func _start_day() -> void:
	day = career.start_day()
	_day_report = {}
	_shift_active = false
	_summary_shown = false
	_leaving = false
	_kill_tween()
	work_area.hide_summary()
	work_area.configure_day(day.rules, career.day_number)
	_setup_scene_for_rules()
	vehicle.visible = false
	work_area.update_info(day)
	work_area.show_bulletin(career.current_rules(), career.day_number, career.money)


func _on_shift_started() -> void:
	if _shift_active:
		return
	work_area.hide_bulletin()
	_shift_active = true
	_next_vehicle()


## Sıradaki aracı soldan getirir; durunca belgeler dolar ve damgalar aktifleşir.
func _next_vehicle() -> void:
	work_area.clear_cards()
	work_area.set_stamps_enabled(false)
	work_area.update_info(day)
	var c := day.current_case()
	if c == null:
		_show_summary()
		return
	_apply_vehicle(c)
	vehicle.position.x = -vehicle.size.x - 20.0
	vehicle.visible = true
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(vehicle, "position:x", _stop_x, VEHICLE_ARRIVE_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_vehicle_arrived)


func _on_vehicle_arrived() -> void:
	var c := day.current_case()
	if c == null or day.is_finished():
		return
	vehicle.position.x = _stop_x
	scale_text.text = "Tartı: %s" % GameData.format_kg(c.actual_weight)
	work_area.show_case(c, day.rules, day.today)
	work_area.set_stamps_enabled(true)


func _on_decision(pass_it: bool, marked_reason: String) -> void:
	if _leaving or day.is_finished():
		return
	work_area.set_stamps_enabled(false)
	var res := day.submit_decision(pass_it, marked_reason)
	work_area.show_result(res)
	work_area.clear_cards()
	work_area.update_info(day)
	scale_text.text = "Tartı: ---"
	_leaving = true
	var target_x := SCREEN.x + 20.0 if pass_it else -vehicle.size.x - 20.0
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(vehicle, "position:x", target_x, VEHICLE_LEAVE_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_vehicle_left)


func _on_vehicle_left() -> void:
	_leaving = false
	if day.is_finished():
		_show_summary()
	else:
		_next_vehicle()


## Gün bitti: kariyere işler; iflas/7. gün ise oyun sonu ekranı, değilse gün sonu özeti.
func _show_summary() -> void:
	if _summary_shown:
		return
	_summary_shown = true
	_kill_tween()
	work_area.clear_cards()
	work_area.update_info(day)
	vehicle.visible = false
	_day_report = career.end_day(day)
	if _day_report["game_over"] or _day_report["completed"]:
		work_area.show_end(_day_report)
	else:
		work_area.show_summary(day, _day_report)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


# ---------------------------------------------------------------- Sahne (üst kısım)

func _build_scene() -> void:
	scene_root = Control.new()
	scene_root.name = "Scene"
	scene_root.size = Vector2(SCREEN.x, GROUND_Y)
	scene_root.clip_contents = true
	add_child(scene_root)

	var sky := _rect(scene_root, "Sky", Vector2.ZERO, Vector2(SCREEN.x, GROUND_Y), COLOR_SKY)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_booth()
	_build_scale()
	_build_vehicle()

	# Yol çizgisi: sahne ile işlem alanını ayırır
	_rect(self, "RoadLine", Vector2(0, GROUND_Y - ROAD_LINE_HEIGHT / 2.0), Vector2(SCREEN.x, ROAD_LINE_HEIGHT), COLOR_ROAD)


## Direk üstünde kulübe + içinde oyuncu (gümrük memuru).
func _build_booth() -> void:
	var booth := Control.new()
	booth.name = "Booth"
	booth.position = Vector2(BOOTH_X, BOOTH_TOP_Y)
	scene_root.add_child(booth)

	# Direk: kulübenin altından yola kadar
	var pole_x := BOOTH_SIZE.x / 2.0 - POLE_WIDTH / 2.0
	_rect(booth, "Pole", Vector2(pole_x, BOOTH_SIZE.y), Vector2(POLE_WIDTH, GROUND_Y - BOOTH_TOP_Y - BOOTH_SIZE.y), COLOR_ROAD)
	# Taban, gövde, çatı
	_rect(booth, "Base", Vector2(-30, BOOTH_SIZE.y - 6), Vector2(BOOTH_SIZE.x + 60, 12), COLOR_BOOTH_ROOF)
	_rect(booth, "Body", Vector2.ZERO, BOOTH_SIZE, COLOR_BOOTH)
	_rect(booth, "Roof", Vector2(-8, -16), Vector2(BOOTH_SIZE.x + 16, 22), COLOR_BOOTH_ROOF)
	# Pencere
	var window := _rect(booth, "Window", Vector2(14, 22), Vector2(BOOTH_SIZE.x - 28, 70), COLOR_WINDOW)
	# Oyuncu: pencerede görünen memur (baş + omuzlar)
	var player := Control.new()
	player.name = "Player"
	window.add_child(player)
	_rect(player, "Shoulders", Vector2(window.size.x / 2.0 - 30, 46), Vector2(60, 24), COLOR_PLAYER)
	_circle(player, "Head", Vector2(window.size.x / 2.0, 30), 16.0, Color(0.92, 0.76, 0.62))
	# Gövde çizgileri (çizimdeki dikey çıtalar)
	for i in 3:
		_rect(booth, "Slat%d" % i, Vector2(30 + i * 30, 110), Vector2(6, 80), COLOR_BOOTH_ROOF)


## Tartı: yolda platform + direkte asılı gösterge ("Tartı: 12.430 kg"). Yalnız ağırlık kuralı aktifken görünür.
func _build_scale() -> void:
	var platform := _rect(scene_root, "ScalePlatform", Vector2(20, GROUND_Y - 10), Vector2(660, 6), Color(0.45, 0.47, 0.50))
	platform.visible = true
	var pole := _rect(scene_root, "ScalePole", Vector2(SCALE_SIGN_POS.x + SCALE_SIGN_SIZE.x - 18, SCALE_SIGN_POS.y + SCALE_SIGN_SIZE.y), Vector2(10, GROUND_Y - SCALE_SIGN_POS.y - SCALE_SIGN_SIZE.y), Color(0.30, 0.30, 0.33))
	pole.visible = true
	scale_sign = Panel.new()
	scale_sign.name = "ScaleSign"
	scale_sign.position = SCALE_SIGN_POS
	scale_sign.size = SCALE_SIGN_SIZE
	scale_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.12, 0.12)
	sb.set_border_width_all(4)
	sb.border_color = Color(0.45, 0.47, 0.50)
	sb.set_corner_radius_all(6)
	scale_sign.add_theme_stylebox_override("panel", sb)
	scene_root.add_child(scale_sign)
	scale_text = Label.new()
	scale_text.name = "ScaleText"
	scale_text.text = "Tartı: ---"
	scale_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	scale_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scale_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scale_text.add_theme_font_size_override("font_size", 30)
	scale_text.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	scale_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale_sign.add_child(scale_text)
	scale_sign.visible = false
	scene_root.get_node("ScalePlatform").visible = false
	scene_root.get_node("ScalePole").visible = false


## Araç kabı: türe göre yeniden kurulan gövde (vehicle_visual), tıklanabilir alan (vehicle_hit), mühür etiketi.
func _build_vehicle() -> void:
	vehicle = Control.new()
	vehicle.name = "Vehicle"
	vehicle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_root.add_child(vehicle)
	vehicle_visual = Control.new()
	vehicle_visual.name = "Visual"
	vehicle_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vehicle.add_child(vehicle_visual)
	vehicle_hit = Control.new()
	vehicle_hit.name = "Hit"
	vehicle_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vehicle.add_child(vehicle_hit)

	seal_label = Panel.new()
	seal_label.name = "SealLabel"
	seal_label.size = SEAL_LABEL_SIZE
	seal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.80, 0.20)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.35, 0.25, 0.05)
	sb.set_corner_radius_all(4)
	seal_label.add_theme_stylebox_override("panel", sb)
	vehicle.add_child(seal_label)
	seal_text = Label.new()
	seal_text.name = "SealText"
	seal_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	seal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_text.add_theme_font_size_override("font_size", 19)
	seal_text.add_theme_color_override("font_color", Color(0.15, 0.10, 0.02))
	seal_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_label.add_child(seal_text)
	seal_label.visible = false
	_layout_vehicle("Araba", Color.GRAY)


## Günün kurallarına göre sahne öğelerini açar/kapatır ve İNCELE hedeflerini kaydeder.
func _setup_scene_for_rules() -> void:
	var weight := VehicleCase.REASON_WEIGHT in day.rules
	var seal := VehicleCase.REASON_SEAL in day.rules
	var reg := VehicleCase.REASON_REGISTRATION in day.rules
	scale_sign.visible = weight
	scene_root.get_node("ScalePlatform").visible = weight
	scene_root.get_node("ScalePole").visible = weight
	seal_label.visible = seal
	_sync_scene_target(RuleChecker.FIELD_SCENE_SCALE, scale_sign, weight)
	_sync_scene_target(RuleChecker.FIELD_SCENE_SEAL, seal_label, seal)
	_sync_scene_target(RuleChecker.FIELD_SCENE_VEHICLE, vehicle_hit, reg)


func _sync_scene_target(field: String, ctrl: Control, active: bool) -> void:
	if active:
		work_area.register_scene_target(field, ctrl)
	else:
		work_area.unregister_scene_target(field)


## Gelen aracın türüne göre siluet, mühür etiketi metni ve durma noktasını ayarlar.
func _apply_vehicle(c: VehicleCase) -> void:
	_layout_vehicle(c.vehicle_type, c.vehicle_color)
	seal_text.text = "MÜHÜR %s" % c.seal_number
	scale_text.text = "Tartı: ---"


## Araba / Kamyon / Tır siluetlerini placeholder dikdörtgenlerle kurar.
func _layout_vehicle(type_name: String, color: Color) -> void:
	for ch in vehicle_visual.get_children():
		vehicle_visual.remove_child(ch)
		ch.queue_free()
	var v := vehicle_visual
	var dark := color.darkened(0.30)
	var seal_pos := Vector2.ZERO
	var sz := Vector2.ZERO
	match type_name:
		"Kamyon":
			sz = Vector2(440, 170)
			var r := 26.0
			_rect(v, "Chassis", Vector2(0, 130), Vector2(440, 14), COLOR_WHEEL)
			_rect(v, "CargoBox", Vector2(0, 12), Vector2(290, 118), color)
			_rect(v, "Cab", Vector2(296, 50), Vector2(144, 80), dark)
			_rect(v, "CabWindow", Vector2(352, 58), Vector2(80, 34), COLOR_WINDOW)
			_rect(v, "Headlight", Vector2(sz.x - 12, 100), Vector2(12, 18), Color(1.0, 0.95, 0.6))
			for x in [70.0, 150.0, 360.0]:
				_circle(v, "Wheel", Vector2(x, sz.y - r), r, COLOR_WHEEL)
			seal_pos = Vector2(60, 50)
		"Tır":
			sz = Vector2(640, 210)
			var r := 28.0
			_rect(v, "Chassis", Vector2(0, 168), Vector2(640, 14), COLOR_WHEEL)
			_rect(v, "Container", Vector2(0, 10), Vector2(440, 158), color.lightened(0.10))
			for i in range(1, 11):
				_rect(v, "Rib%d" % i, Vector2(i * 40 - 3, 10), Vector2(5, 158), color.darkened(0.18))
			_rect(v, "Hitch", Vector2(440, 150), Vector2(40, 18), COLOR_WHEEL)
			_rect(v, "Cab", Vector2(470, 60), Vector2(170, 108), dark)
			_rect(v, "CabWindow", Vector2(520, 70), Vector2(110, 42), COLOR_WINDOW)
			_rect(v, "Headlight", Vector2(sz.x - 12, 124), Vector2(12, 18), Color(1.0, 0.95, 0.6))
			for x in [280.0, 340.0, 400.0, 510.0, 590.0]:
				_circle(v, "Wheel", Vector2(x, sz.y - r), r, COLOR_WHEEL)
			seal_pos = Vector2(130, 70)
		_:
			type_name = "Araba"
			sz = Vector2(300, 110)
			var r := 22.0
			_rect(v, "Body", Vector2(0, 48), Vector2(300, 40), color)
			_rect(v, "Cabin", Vector2(84, 12), Vector2(132, 38), color)
			_rect(v, "CabinWindow", Vector2(96, 18), Vector2(108, 26), COLOR_WINDOW)
			_rect(v, "Headlight", Vector2(sz.x - 14, 56), Vector2(14, 16), Color(1.0, 0.95, 0.6))
			_circle(v, "Wheel", Vector2(66, sz.y - r), r, COLOR_WHEEL)
			_circle(v, "Wheel", Vector2(234, sz.y - r), r, COLOR_WHEEL)
			seal_pos = Vector2(60, 52)
	vehicle.size = sz
	vehicle_visual.size = sz
	vehicle_hit.size = sz
	seal_label.position = seal_pos
	_stop_x = VEHICLE_FRONT_X - sz.x
	vehicle.position = Vector2(vehicle.position.x, GROUND_Y - ROAD_LINE_HEIGHT / 2.0 - sz.y)


# ---------------------------------------------------------------- İşlem alanı (alt kısım)

func _build_work_area() -> void:
	work_area = WorkArea.new()
	work_area.position = Vector2(0, GROUND_Y + ROAD_LINE_HEIGHT / 2.0)
	work_area.size = Vector2(SCREEN.x, SCREEN.y - work_area.position.y)
	work_area.decision_made.connect(_on_decision)
	work_area.restart_requested.connect(_on_continue_requested)
	work_area.shift_started.connect(_on_shift_started)
	add_child(work_area)


# ---------------------------------------------------------------- Yardımcılar

func _rect(parent: Node, node_name: String, pos: Vector2, sz: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.name = node_name
	r.position = pos
	r.size = sz
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


## Yuvarlak placeholder (köşe yarıçaplı Panel). center: merkez noktası.
func _circle(parent: Node, node_name: String, center: Vector2, radius: float, color: Color) -> Panel:
	var p := Panel.new()
	p.name = node_name
	p.position = center - Vector2(radius, radius)
	p.size = Vector2(radius, radius) * 2.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(radius))
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	return p
