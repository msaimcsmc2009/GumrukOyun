extends Control
## Ana ekran yerleşimi — kullanıcının çizimine göre (placeholder görseller).
##
##   ┌──────────────────────────────────────────┐
##   │ Sahne: araç soldan gelir, kulübede oyuncu │  ~%55
##   ├──────────────── yol çizgisi ──────────────┤
##   │ İşlem Alanı: Giriş İzni, Konşimento, GEÇ/GEÇME │
##   └──────────────────────────────────────────┘
##
## Akış (MVP, yalnız plaka kuralı): araç gelir -> belgeler dolar, damgalar aktifleşir -> karar ->
## GEÇ: araç sağa çıkar / GEÇME: sola geri döner -> sıradaki araç. 8 araç ya da 17:00'de gün sonu özeti.
## Oyun mantığı DayState'tedir; bu dosya yalnızca sahneyi kurar ve akışı yürütür.

const SCREEN := Vector2(1920, 1080)
const GROUND_Y := 600.0                       # yol çizgisi (sahne / işlem alanı sınırı)
const ROAD_LINE_HEIGHT := 8.0

const BOOTH_X := 620.0                        # kulübe gövdesinin sol kenarı
const BOOTH_SIZE := Vector2(130, 200)
const BOOTH_TOP_Y := 200.0
const POLE_WIDTH := 14.0

const VEHICLE_SIZE := Vector2(380, 170)
const VEHICLE_STOP_X := 60.0                  # aracın durduğu yer (kulübenin solunda)
const VEHICLE_ARRIVE_SECONDS := 2.5
const VEHICLE_LEAVE_SECONDS := 1.5

const COLOR_SKY := Color(0.55, 0.70, 0.82)
const COLOR_ROAD := Color(0.12, 0.12, 0.12)
const COLOR_WORK_AREA := Color(0.20, 0.22, 0.24)
const COLOR_BOOTH := Color(0.62, 0.55, 0.42)
const COLOR_BOOTH_ROOF := Color(0.40, 0.30, 0.22)
const COLOR_WINDOW := Color(0.80, 0.90, 0.95)
const COLOR_PLAYER := Color(0.15, 0.25, 0.45)
const COLOR_VEHICLE := Color(0.75, 0.25, 0.20)
const COLOR_WHEEL := Color(0.08, 0.08, 0.08)

var scene_root: Control
var vehicle: Control
var work_area: WorkArea
var day: DayState
var career := CareerState.new()
var _day_report: Dictionary = {}  # end_day sonucu (gün sonu özeti için)
var _tween: Tween
var _leaving := false  # karar sonrası araç çıkış animasyonunda


func _ready() -> void:
	_build_scene()
	_build_work_area()
	career.new_game()
	_start_day()


func _process(delta: float) -> void:
	if day == null or day.is_finished():
		if day != null and not _leaving and not work_area.is_summary_visible():
			_show_summary()
		return
	day.tick(delta)
	work_area.update_info(day)
	if day.is_finished() and not _leaving:
		_show_summary()


## Özet ekranındaki ana buton: oyun bitti/tamamlandıysa yeni oyun, değilse sonraki gün.
func _on_continue_requested() -> void:
	if career.game_over or career.completed:
		career.new_game()
	else:
		career.next_day()
	_start_day()


func _start_day() -> void:
	day = career.start_day()
	_day_report = {}
	work_area.hide_summary()
	work_area.set_message("")
	_leaving = false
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
	_set_vehicle_color(c.vehicle_color)
	vehicle.position.x = -VEHICLE_SIZE.x - 20.0
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(vehicle, "position:x", VEHICLE_STOP_X, VEHICLE_ARRIVE_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_on_vehicle_arrived)


func _on_vehicle_arrived() -> void:
	var c := day.current_case()
	if c == null or day.is_finished():
		return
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
	_leaving = true
	var target_x := SCREEN.x + 20.0 if pass_it else -VEHICLE_SIZE.x - 20.0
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


func _show_summary() -> void:
	_kill_tween()
	work_area.clear_cards()
	work_area.update_info(day)
	if _day_report.is_empty():
		_day_report = career.end_day(day)
	work_area.show_summary(day)
	work_area.set_career_summary(_day_report)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _set_vehicle_color(color: Color) -> void:
	(vehicle.get_node("Body") as ColorRect).color = color
	(vehicle.get_node("Cabin") as ColorRect).color = color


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


## Kamyonet (çizimdeki gibi: kasa + kabin + iki teker). Sahneye yerleşir, x'i animasyonla değişir.
func _build_vehicle() -> void:
	vehicle = Control.new()
	vehicle.name = "Vehicle"
	vehicle.size = VEHICLE_SIZE
	vehicle.position = Vector2(VEHICLE_STOP_X, GROUND_Y - ROAD_LINE_HEIGHT / 2.0 - VEHICLE_SIZE.y)
	scene_root.add_child(vehicle)

	var wheel_r := 26.0
	var body_h := 70.0
	var body_y := VEHICLE_SIZE.y - wheel_r - body_h
	_rect(vehicle, "Body", Vector2(0, body_y), Vector2(VEHICLE_SIZE.x, body_h), COLOR_VEHICLE)
	_rect(vehicle, "Cabin", Vector2(VEHICLE_SIZE.x * 0.30, body_y - 60), Vector2(VEHICLE_SIZE.x * 0.30, 62), COLOR_VEHICLE)
	_rect(vehicle, "CabinWindow", Vector2(VEHICLE_SIZE.x * 0.34, body_y - 50), Vector2(VEHICLE_SIZE.x * 0.22, 36), COLOR_WINDOW)
	_rect(vehicle, "Headlight", Vector2(VEHICLE_SIZE.x - 18, body_y + 10), Vector2(14, 18), Color(1.0, 0.95, 0.6))
	_circle(vehicle, "WheelBack", Vector2(VEHICLE_SIZE.x * 0.20, VEHICLE_SIZE.y - wheel_r), wheel_r, COLOR_WHEEL)
	_circle(vehicle, "WheelFront", Vector2(VEHICLE_SIZE.x * 0.78, VEHICLE_SIZE.y - wheel_r), wheel_r, COLOR_WHEEL)


# ---------------------------------------------------------------- İşlem alanı (alt kısım)

func _build_work_area() -> void:
	work_area = WorkArea.new()
	work_area.position = Vector2(0, GROUND_Y + ROAD_LINE_HEIGHT / 2.0)
	work_area.size = Vector2(SCREEN.x, SCREEN.y - work_area.position.y)
	work_area.decision_made.connect(_on_decision)
	work_area.restart_requested.connect(_on_continue_requested)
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
