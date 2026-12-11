extends Control
## Ana ekran yerleşimi — kullanıcının çizimine göre, oyuncu kulübenin İÇİNDEN bakar (placeholder görseller).
##
##   ┌───────────────┬──────────────────────────┐
##   │ Pencere:      │ Kulübe camı: dış görünüm, │  üst ~%43
##   │ araç + tartı  │ yansıma, bilgi panosu     │
##   ├───────────────┼──────────────────────────┤
##   │ Belge tepsisi │ İşlem Alanı:              │  alt ~%57
##   │ (kapalı belge)│ açık belgeler, kaşeler    │
##   └───────────────┴──────────────────────────┘
##
## Akış: gün başında Gümrük Bülteni (saat durur, araç yok) -> "Mesaiye başla" -> araç pencerede durur, belgeler
## tepsiye gelir (oyuncu sürükleyip İşlem Alanı'na açar) -> karar (kaşeyi belgeye bırak) -> GEÇ: araç camın arkasından sağa çıkar / GEÇME: sola geri döner
## -> sıradaki araç. 8 araç ya da 17:00'de gün sonu özeti -> "Sonraki gün"; iflas ya da 7. gün sonunda oyun sonu.
## Oyun mantığı DayState/CareerState'tedir; bu dosya yalnızca sahneyi kurar ve akışı yürütür.
## Pencere öğeleri (araç gövdesi, mühür etiketi) o günün kurallarına göre İNCELE hedefi olarak kaydedilir.
## Tartı artık sahnede gösterge değil: ağırlık kuralı olan günlerde "Tartı Fişi" belgesi olarak tepsiye gelir.

const SCREEN := Vector2(1920, 1080)
const MENU_SCENE := "res://scenes/menu.tscn"
const WINDOW_SIZE := Vector2(608, 440)        # sol alt bölme: kulübe penceresi (aracın durduğu yer)
const WINDOW_POS := Vector2(0, 320)           # penceranin ekran konumu (üst saha şeridinin altı)
const WORK_Y := 320.0                         # alt bölgenin (pencere + masa) üst kenarı
const COUNTER_Y := 760.0                       # ledge (belge yuvası) üst kenarı; 80 px yüksek, alt kenarı 840
const STRIP_POS := Vector2(0, 1016)           # cihaz şeridi (608 x 64)
const FRAME_WIDTH := 16.0                     # pencere çerçevesi kalınlığı (4 mantıksal piksel)
const GROUND_Y := 372.0                       # platform üst yüzeyi (araç tekerlekleri buraya basar)
const PLATFORM_HEIGHT := 16.0

const STAMP_HOLD_SECONDS := 0.6               # kaşe basıldıktan sonra belgelerin masada kalma süresi
const VEHICLE_ARRIVE_SECONDS := 2.5
const VEHICLE_LEAVE_SECONDS := 1.5            # GEÇME: sola geri dönüş
const VEHICLE_PASS_SECONDS := 1.2             # GEÇ: araç pencereden sağa çıkar; sonra sahada YardView devralır
const SEAL_LABEL_SIZE := Vector2(176, 32)
const SPRITE_VIEW_OFFSET := {  # yakın plan: sprite'ın pencerede görünen sol kenarı (mantıksal px); kabin/kapı bölgesi ortada kalır
	"Araba": 16, "Kamyon": 66, "Tır": 100,
}
const SPRITE_SEAL_POS := {  # mühür etiketinin sprite üzerindeki konumu (tür adı -> sol-üst, ekran pikseli)
	"Araba": Vector2(304, 208), "Kamyon": Vector2(280, 104), "Tır": Vector2(416, 128),
}

const COLOR_SKY := Color(0.55, 0.70, 0.82)
const COLOR_HILLS := Color(0.45, 0.58, 0.45)
const COLOR_ROAD := Color(0.12, 0.12, 0.12)
const COLOR_PLATFORM := Color(0.45, 0.47, 0.50)
const COLOR_FRAME := Color(0.26, 0.19, 0.13)
const COLOR_WINDOW := Color(0.80, 0.90, 0.95)
const COLOR_WHEEL := Color(0.08, 0.08, 0.08)

var scene_root: Control          # pencere bölmesi (içeriği kırpar)
var vehicle: Control
var vehicle_visual: Control      # türe göre yeniden kurulan gövde parçaları
var vehicle_hit: Control         # scene.vehicle İNCELE hedefi (aracın tamamı)
var seal_label: Panel            # scene.seal İNCELE hedefi, araçla birlikte hareket eder
var seal_text: Label
var scale_platform: Control      # tartı platformu (her gün çizilir; ağırlık kuralı yoksa yalnız zemin gibi durur)
var scale_platform_label: Label
var yard: YardView                 # sağ üst cam arkası: gümrük sahası, bariyer, kuyruk
var device_strip: DeviceStrip
var work_area: WorkArea
var day: DayState
var career := CareerState.new()
var _day_report: Dictionary = {}  # end_day sonucu (gün sonu özeti için)
var _tween: Tween
var _stamp_timer: Tween  # kaşe sonrası belgeleri toplama gecikmesi
var _leaving := false  # karar sonrası araç çıkış animasyonunda
var _shift_active := false  # bülten kapandı, mesai sürüyor (saat akar)
var _summary_shown := false
var _stop_x := 0.0
var pause_menu: PauseMenu
var change_scenes := true  # kapalıyken (testler) Ana Menü sahne geçişi yapılmaz, yalnız `menu_requested` gider

signal menu_requested


func _ready() -> void:
	var sfx := Sfx.new()
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS  # duraklatma menüsünde tık sesi çalsın
	add_child(sfx)
	_build_window()
	_build_yard()
	_build_work_area()
	_build_counter()
	_build_pause_menu()
	var loaded := SaveSystem.load_career()
	if loaded != null:
		career = loaded  # kayıt varsa kaldığı günden devam (menüdeki "Yeni Oyun" kaydı önceden siler)
	else:
		career.new_game()
		SaveSystem.save(career)  # 1. gün ortasında çıkan oyuncu da "Devam Et" görsün (gün baştan başlar)
	_start_day()


func _process(delta: float) -> void:
	if day == null or not _shift_active or get_tree().paused:
		return
	if day.is_finished():
		if not _leaving:
			_show_summary()
		return
	day.tick(delta)
	_update_info()
	if day.is_finished() and not _leaving:
		_show_summary()


## Özet / oyun sonu ekranındaki ana buton: oyun bitti/tamamlandıysa yeni oyun, değilse sonraki gün.
func _on_continue_requested() -> void:
	if career.game_over or career.completed:
		career.new_game()
	else:
		career.next_day()
	SaveSystem.save(career)
	_start_day()


func _update_info() -> void:
	device_strip.update_info(day, career.day_number)


## Yeni gün: kurallara göre ekranı hazırlar, Gümrük Bülteni'ni açar (saat/araç bülten kapanana kadar durur).
func _start_day() -> void:
	day = career.start_day()
	_day_report = {}
	_shift_active = false
	_summary_shown = false
	_leaving = false
	_kill_tween()
	work_area.hide_summary()
	work_area.set_inspect_unlocked(career.inspect_unlocked)
	work_area.configure_day(day.rules, career.day_number)
	_setup_scene_for_rules()
	vehicle.visible = false
	yard.reset()
	yard.set_queue(_waiting_types(0))
	_update_info()
	work_area.show_bulletin(career.current_rules(), career.day_number, career.money, _bulletin_extra())


func _on_shift_started() -> void:
	if _shift_active:
		return
	work_area.hide_bulletin()
	Sfx.play("bell")
	_shift_active = true
	_next_vehicle()


## Sıradaki aracı soldan getirir; durunca belgeler tepsiye gelir ve düğmeler aktifleşir.
func _next_vehicle() -> void:
	work_area.clear_cards()
	work_area.set_stamps_enabled(false)
	_update_info()
	var c := day.current_case()
	if c == null:
		_show_summary()
		return
	Sfx.play("engine_arrive")
	yard.bring_next(c.vehicle_type, _waiting_types(day.vehicle_number()))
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
	work_area.show_case(c, day.rules, day.today, day.time_string())
	work_area.set_stamps_enabled(true)


func _on_decision(pass_it: bool, marked_reason: String) -> void:
	if _leaving or day.is_finished():
		return
	work_area.set_stamps_enabled(false)
	var res := day.submit_decision(pass_it, marked_reason)
	work_area.show_result(res)
	if res.get("warning", false):
		Sfx.play("warning", 0.25)
	elif res.get("correct", false):
		Sfx.play("coin", 0.25)
	Sfx.play("engine_leave")
	if work_area.has_any_stamp():
		# kaşe kısa bir an görünsün, sonra belgeler toplanır (araç bu arada çıkmaya başlar)
		_stamp_timer = create_tween()
		_stamp_timer.tween_callback(work_area.clear_cards).set_delay(STAMP_HOLD_SECONDS)
	else:
		work_area.clear_cards()
	_update_info()
	_leaving = true
	yard.release(pass_it)
	# GEÇ: araç pencereden sağa çıkar, gümrük sahasında bariyerden geçer; GEÇME: geldiği yere, sola geri döner
	var target_x := WINDOW_SIZE.x + 20.0 if pass_it else -vehicle.size.x - 20.0
	var secs := VEHICLE_PASS_SECONDS if pass_it else VEHICLE_LEAVE_SECONDS
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(vehicle, "position:x", target_x, secs) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_vehicle_left)


## Gerekmeyen belgeye kaşe basıldı: usul hatası (uyarı; aynı araçta en fazla biri cezalandırılır).
func _on_procedure_error(_doc_kind: String) -> void:
	if _leaving or day == null or day.is_finished():
		return
	var res := day.procedure_error(StampRules.procedure_error_text(work_area.required_docs()))
	if not res["applied"]:
		return
	work_area.show_result(res)
	Sfx.play("warning", 0.25)
	_update_info()


func _on_vehicle_left() -> void:
	_leaving = false
	if day.is_finished():
		_show_summary()
	else:
		_next_vehicle()


## Bekleyen araç türleri: dizin from_index'ten itibaren (yard kuyruk üst sınırını kendisi uygular).
func _waiting_types(from_index: int) -> Array[String]:
	var types: Array[String] = []
	if day != null and not day.is_finished():
		for i in range(from_index, day.total_vehicles()):
			types.append(day.cases[i].vehicle_type)
	return types


## Gün bitti: kariyere işler; iflas/7. gün ise oyun sonu ekranı, değilse gün sonu özeti.
func _show_summary() -> void:
	if _summary_shown:
		return
	_summary_shown = true
	_kill_tween()
	work_area.clear_cards()
	_update_info()
	vehicle.visible = false
	yard.clear_vehicles()
	_day_report = career.end_day(day)
	SaveSystem.save_after_day(career)  # bitişte siler, yoksa sıradaki günü yazar
	Sfx.play("bell")
	if _day_report["game_over"] or _day_report["completed"]:
		work_area.show_end(_day_report)
	else:
		work_area.show_summary(day, _day_report, career.inspect_unlocked)


## Gümrük Bülteni'ne eklenen İNCELE notu: kilitliyken duyuru, satın almadan sonraki ilk gün kurulum bilgisi.
func _bulletin_extra() -> String:
	if not career.inspect_unlocked:
		return "İNCELE cihazı satın alınabilir (%d ₺): gün sonu özetinden alınır." % GameData.INSPECT_PRICE
	if career.inspect_bought_day > 0 and career.day_number == career.inspect_bought_day + 1:
		return "İNCELE cihazı kulübeye kuruldu: Space ile aç/kapat, iki alanı seçip tutarsızlığı işaretle."
	return ""


## Gün sonu özetinde İNCELE satın alma (end_day'den sonra, sonraki gün başlamadan önce).
func _on_buy_inspect() -> void:
	if _day_report.is_empty() or not career.buy_inspect():
		return
	_day_report["money"] = career.money
	SaveSystem.save_after_day(career)
	work_area.set_inspect_unlocked(true)
	work_area.show_summary(day, _day_report, true)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


# ---------------------------------------------------------------- Pencere (sol üst)

## Dış görünüm: gökyüzü, tepeler, yol, tartı platformu ve araç. Tüm üst şeridi kaplar (sağ üstte camın
## arkasından görünür); dışı kırpılır, araç üst şeridin dışına taşmaz.
func _build_window() -> void:
	scene_root = Control.new()
	scene_root.name = "Window"
	scene_root.position = WINDOW_POS
	scene_root.size = WINDOW_SIZE
	scene_root.clip_contents = true
	add_child(scene_root)

	_env_layer("Sky", "env/close_sky", Vector2.ZERO, Vector2(WINDOW_SIZE.x, GROUND_Y), COLOR_SKY)
	_env_layer("Hills", "env/close_hills", Vector2.ZERO, Vector2(WINDOW_SIZE.x, GROUND_Y), COLOR_HILLS)
	_env_layer("Road", "env/close_road", Vector2(0, GROUND_Y), Vector2(WINDOW_SIZE.x, WINDOW_SIZE.y - GROUND_Y), COLOR_ROAD)
	_build_scale()
	_build_vehicle()
	var window_glass := Art.sprite("ui/window_glass", "WindowGlass")
	if window_glass != null:
		window_glass.size = WINDOW_SIZE
		scene_root.add_child(window_glass)

	# Çerçeve: araç pencerenin dışına taşmaz, kenarlar çerçevenin altında kalır
	var frame := Panel.new()
	frame.name = "WindowFrame"
	frame.position = WINDOW_POS
	frame.size = WINDOW_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBox = Art.box("ui/frame_wood", FRAME_WIDTH, false)
	if sb == null:
		var flat := StyleBoxFlat.new()
		flat.draw_center = false
		flat.set_border_width_all(int(FRAME_WIDTH))
		flat.border_color = COLOR_FRAME
		sb = flat
	frame.add_theme_stylebox_override("panel", sb)
	add_child(frame)


## Dış görünüm katmanı: sprite varsa TextureRect (×4), yoksa düz renkli placeholder.
func _env_layer(node_name: String, art_id: String, pos: Vector2, sz: Vector2, fallback: Color) -> void:
	var s := Art.sprite(art_id, node_name)
	if s == null:
		_rect(scene_root, node_name, pos, sz, fallback).mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	s.position = pos
	s.size = sz
	scene_root.add_child(s)


## Gişe tezgâhı: pencerenin altındaki ledge (belge yuvası) ve cihaz şeridi. WorkArea'dan SONRA eklenir: belgeler ledge'in
## altından tezgâha çıkar (DocumentDesk.emerge_y), ledge üstte kalır. Fareyi engellemez.
func _build_counter() -> void:
	var ledge: Control = Art.sprite("ui/counter_ledge", "CounterLedge")
	if ledge == null:
		var r := _rect(self, "CounterLedge", Vector2.ZERO, Vector2(WINDOW_SIZE.x, 80), Color(0.60, 0.55, 0.50))
		r.get_parent().remove_child(r)
		ledge = r
	ledge.position = Vector2(0, COUNTER_Y)
	ledge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ledge)
	device_strip = DeviceStrip.new()
	device_strip.position = STRIP_POS
	add_child(device_strip)


## Gümrük sahası: ekranın üst şeridi (1920x320), kuşbakışı.
func _build_yard() -> void:
	yard = YardView.new()
	yard.position = Vector2.ZERO
	add_child(yard)



## Tartı platformu: yolun üstünde, aracın altında. Ağırlık kuralı yokken yalnız zemin gibi durur.
func _build_scale() -> void:
	scale_platform = Art.sprite("env/scale_platform", "ScalePlatform")
	if scale_platform != null:
		scale_platform.position = Vector2((WINDOW_SIZE.x - scale_platform.size.x) / 2.0, GROUND_Y)
		scene_root.add_child(scale_platform)
	else:
		scale_platform = _rect(scene_root, "ScalePlatform", Vector2(14, GROUND_Y), Vector2(WINDOW_SIZE.x - 28, PLATFORM_HEIGHT), COLOR_PLATFORM)
	scale_platform_label = Label.new()
	scale_platform_label.name = "ScalePlatformLabel"
	scale_platform_label.text = "TARTI"
	scale_platform_label.position = Vector2(20, GROUND_Y + 14)
	Art.use_value_font(scale_platform_label, 22)
	scale_platform_label.add_theme_color_override("font_color", Color(0.996, 0.906, 0.380))
	scale_platform_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scale_platform_label.visible = false
	scene_root.add_child(scale_platform_label)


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
	var sb: StyleBox = Art.box("ui/seal_label", 8.0)
	if sb == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.95, 0.80, 0.20)
		flat.set_border_width_all(2)
		flat.border_color = Color(0.35, 0.25, 0.05)
		flat.set_corner_radius_all(4)
		sb = flat
	seal_label.add_theme_stylebox_override("panel", sb)
	vehicle.add_child(seal_label)
	seal_text = Label.new()
	seal_text.name = "SealText"
	seal_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	seal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Art.use_value_font(seal_text, 19)
	seal_text.add_theme_color_override("font_color", Color(0.15, 0.10, 0.02))
	seal_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_label.add_child(seal_text)
	seal_label.visible = false
	_layout_vehicle("Araba", Color.GRAY)


## Günün kurallarına göre pencere öğelerini açar/kapatır ve İNCELE hedeflerini kaydeder.
## (Tartı hedefi artık Tartı Fişi belgesidir; WorkArea kaydeder.)
func _setup_scene_for_rules() -> void:
	var weight := VehicleCase.REASON_WEIGHT in day.rules
	var seal := VehicleCase.REASON_SEAL in day.rules
	var reg := VehicleCase.REASON_REGISTRATION in day.rules
	scale_platform_label.visible = weight
	seal_label.visible = seal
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


## Araba / Kamyon / Tır: sprite varsa onu, yoksa placeholder dikdörtgenleri kurar.
func _layout_vehicle(type_name: String, color: Color) -> void:
	for ch in vehicle_visual.get_children():
		vehicle_visual.remove_child(ch)
		ch.queue_free()
	var v := vehicle_visual
	var dark := color.darkened(0.30)
	var seal_pos := Vector2.ZERO
	var sz := Vector2.ZERO
	var view_off := -1.0  # yakın plan sprite'ı: pencerede görünen sol kenar (px); < 0 = placeholder (ortala)
	var spr := Art.sprite(GameData.VEHICLE_SPRITES.get(type_name, GameData.VEHICLE_SPRITES["Araba"]), "Sprite")
	if spr != null:
		v.add_child(spr)
		sz = spr.size
		seal_pos = SPRITE_SEAL_POS.get(type_name, SPRITE_SEAL_POS["Araba"])
		view_off = float(SPRITE_VIEW_OFFSET.get(type_name, SPRITE_VIEW_OFFSET["Araba"]) * GameData.PIXEL_SCALE)
		type_name = ""
	match type_name:
		"":
			pass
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
	vehicle_hit.position = Vector2.ZERO
	seal_label.position = seal_pos
	if view_off >= 0.0:
		# yakın plan: araç pencereden geniştir; durunca kabin/kapı bölgesi pencerede görünür, İNCELE alanı yalnız görünen kısım
		_stop_x = -view_off
		vehicle_hit.position = Vector2(view_off, 0)
		vehicle_hit.size = Vector2(minf(WINDOW_SIZE.x, sz.x - view_off), sz.y)
	else:
		# Placeholder: araç pencerenin ortasında durur
		_stop_x = (WINDOW_SIZE.x - sz.x) / 2.0
	vehicle.position = Vector2(vehicle.position.x, GROUND_Y - sz.y)
	# Araç pencereden uzunsa üstü kırpılır; İNCELE alanı da pencerenin üstüne (sahaya) taşmasın
	var hidden_top := maxf(0.0, sz.y - GROUND_Y)
	vehicle_hit.position.y = hidden_top
	vehicle_hit.size.y = sz.y - hidden_top


# ---------------------------------------------------------------- Alt satır: belge tepsisi + İşlem Alanı

func _build_work_area() -> void:
	work_area = WorkArea.new()
	work_area.position = Vector2(0, WORK_Y)
	work_area.size = WorkArea.AREA_SIZE
	work_area.decision_made.connect(_on_decision)
	work_area.procedure_error.connect(_on_procedure_error)
	work_area.restart_requested.connect(_on_continue_requested)
	work_area.shift_started.connect(_on_shift_started)
	work_area.buy_inspect_requested.connect(_on_buy_inspect)
	work_area.menu_requested.connect(_go_to_menu)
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


# ---------------------------------------------------------------- Duraklatma / Ana Menü

## Esc duraklatma menüsü her ekranda çalışır (bülten, özet, oyun sonu dahil): oyun düğümleri durur, saat akmaz.
func _build_pause_menu() -> void:
	pause_menu = PauseMenu.new()
	pause_menu.opened.connect(_on_pause_opened)
	pause_menu.main_menu_requested.connect(_go_to_menu)
	add_child(pause_menu)  # en son eklenir: her şeyin üstünde


func _on_pause_opened() -> void:
	work_area.cancel_drags()
	pause_menu.warning_text = _pause_warning()


## Ana Menü uyarısı: kayıt hep "oynanacak sıradaki gün"ü tuttuğu için duruma göre ne olacağını söyler.
func _pause_warning() -> String:
	if career.game_over or career.completed:
		return "Oyun bitti; kayıt yok. Ana menüye dönülsün mü?"
	if _summary_shown:
		return "Gün kaydedildi. Devam Et ile sıradaki günden sürersin."
	if _shift_active and day != null and not day.is_finished():
		return "Bugünkü ilerleme kaydedilmez. Devam Et ile gün baştan başlar."
	return "Mesai başlamadı, bir şey kaybetmezsin. Devam Et ile bu günden başlarsın."


## Ana menüye döner (duraklatma menüsü ya da oyun sonu ekranından).
func _go_to_menu() -> void:
	get_tree().paused = false
	menu_requested.emit()
	if change_scenes:
		get_tree().change_scene_to_file(MENU_SCENE)
