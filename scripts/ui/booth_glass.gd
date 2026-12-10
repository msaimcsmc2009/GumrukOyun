class_name BoothGlass
extends Control
## Kulübenin camı (sağ üst bölme): arkasındaki dış görünüm (main.gd'deki scene_root) görünür; üstüne hafif cam
## tonu, çapraz yansıma çizgileri, çerçeve ve cama asılı bilgi panosu (Gün, Saat, Araç, Para, Hata, Uyarı) çizilir.
## Her parça ayrı node; sprite sonradan takılabilir. Fareyi engellemez.

const SIZE_PX := Vector2(1248, 460)
const FRAME_WIDTH := 16
const COLOR_FRAME := Color(0.26, 0.19, 0.13)
const COLOR_TINT := Color(0.75, 0.90, 1.0, 0.12)
const COLOR_STREAK := Color(1.0, 1.0, 1.0, 0.22)

var info_label: Label


func _init() -> void:
	name = "BoothGlass"
	size = SIZE_PX
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var overlay := Art.sprite("ui/glass_overlay", "Tint")
	if overlay != null:
		# cam tonu + çapraz yansıma şeritleri tek katman (sprite)
		overlay.size = SIZE_PX
		add_child(overlay)
	else:
		_rect("Tint", Vector2.ZERO, SIZE_PX, COLOR_TINT)
		# Yansıma çizgileri (placeholder): üç grup, eğik ince şeritler
		var groups := [[180.0, 4], [560.0, 5], [1000.0, 3]]
		var n := 0
		for g in groups:
			for i in int(g[1]):
				var streak := _rect("Streak%d" % n, Vector2(g[0] + i * 38.0, 150.0 + (i % 2) * 20.0),
					Vector2(6.0 + (i % 3) * 3.0, 260.0 - (i % 2) * 40.0), COLOR_STREAK)
				streak.pivot_offset = streak.size / 2.0
				streak.rotation = deg_to_rad(28.0 - (n % 4) * 4.0)
				n += 1

	# Çerçeve (sol kenar iki cam arasındaki dikme olur)
	var frame := Panel.new()
	frame.name = "GlassFrame"
	frame.size = SIZE_PX
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb: StyleBox = Art.box("ui/frame_wood", FRAME_WIDTH, false)
	if fsb == null:
		var flat := StyleBoxFlat.new()
		flat.draw_center = false
		flat.set_border_width_all(FRAME_WIDTH)
		flat.border_color = COLOR_FRAME
		fsb = flat
	frame.add_theme_stylebox_override("panel", fsb)
	add_child(frame)

	# Cama asılı bilgi panosu
	var board := Panel.new()
	board.name = "InfoBoard"
	board.position = Vector2(30, 24)
	board.size = Vector2(840, 132)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBox = Art.box("ui/board", 16.0)
	if sb == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(0.09, 0.11, 0.10)
		flat.set_border_width_all(6)
		flat.border_color = COLOR_FRAME
		flat.set_corner_radius_all(4)
		sb = flat
	board.add_theme_stylebox_override("panel", sb)
	add_child(board)
	info_label = Label.new()
	info_label.name = "InfoLine"
	info_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	info_label.offset_left = 20
	info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Art.use_value_font(info_label, 30)
	info_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.60))
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(info_label)


## Gün/saat/araç/para/hata/uyarı bilgisi (iki satır).
func update_info(day: DayState, day_number: int) -> void:
	info_label.text = "Gün %d/%d        Saat %s\nAraç %d/%d    Para %d ₺    Hata %d    Uyarı %d/%d" % [
		day_number, GameData.LAST_DAY, day.time_string(), day.vehicle_number(), day.total_vehicles(), day.money,
		day.wrong_count, day.warning_count, GameData.FREE_WARNINGS_PER_DAY]


func _rect(node_name: String, pos: Vector2, sz: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.name = node_name
	r.position = pos
	r.size = sz
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r
