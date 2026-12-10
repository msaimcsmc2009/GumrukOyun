class_name BoothWall
extends Control
## Kulübenin iç duvarı (sağ üst bölme): dekoratif raf/pano placeholder'ları + duvardaki bilgi panosu
## (Gün, Saat, Araç, Para, Hata, Uyarı). Her parça ayrı node; sprite sonradan takılabilir.

const SIZE_PX := Vector2(1248, 460)
const COLOR_WALL := Color(0.40, 0.37, 0.31)
const COLOR_WAINSCOT := Color(0.28, 0.25, 0.21)
const COLOR_SHELF := Color(0.30, 0.20, 0.13)

var info_label: Label


func _init() -> void:
	name = "BoothWall"
	size = SIZE_PX
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_rect("Wall", Vector2.ZERO, SIZE_PX, COLOR_WALL)
	_rect("Wainscot", Vector2(0, 330), Vector2(SIZE_PX.x, 130), COLOR_WAINSCOT)
	_rect("WainscotTrim", Vector2(0, 326), Vector2(SIZE_PX.x, 8), COLOR_SHELF)

	# Bilgi panosu (duvara asılı tabela)
	var board := Panel.new()
	board.name = "InfoBoard"
	board.position = Vector2(30, 28)
	board.size = Vector2(840, 150)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.11, 0.10)
	sb.set_border_width_all(6)
	sb.border_color = COLOR_SHELF
	sb.set_corner_radius_all(4)
	board.add_theme_stylebox_override("panel", sb)
	add_child(board)
	info_label = Label.new()
	info_label.name = "InfoLine"
	info_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	info_label.offset_left = 20
	info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info_label.add_theme_font_size_override("font_size", 32)
	info_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.60))
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(info_label)

	# Duvar saati (placeholder: yuvarlak + iki ibre)
	var clock := Panel.new()
	clock.name = "WallClock"
	clock.position = Vector2(930, 30)
	clock.size = Vector2(110, 110)
	clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.90, 0.88, 0.80)
	csb.set_border_width_all(6)
	csb.border_color = COLOR_SHELF
	csb.set_corner_radius_all(55)
	clock.add_theme_stylebox_override("panel", csb)
	add_child(clock)
	_rect("ClockHourHand", Vector2(985, 55), Vector2(5, 32), Color(0.1, 0.1, 0.1))
	_rect("ClockMinuteHand", Vector2(985, 85), Vector2(30, 5), Color(0.1, 0.1, 0.1))

	# Duvardaki ilan panosu
	_rect("NoticeBoard", Vector2(1090, 30), Vector2(130, 150), Color(0.55, 0.40, 0.25))
	for i in 3:
		_rect("Notice%d" % i, Vector2(1102 + (i % 2) * 52, 46 + i * 44), Vector2(42, 36), Color(0.93, 0.90, 0.80))

	# Raf: dosya kutuları
	_rect("Shelf", Vector2(30, 280), Vector2(700, 14), COLOR_SHELF)
	var colors := [Color(0.55, 0.30, 0.25), Color(0.30, 0.42, 0.55), Color(0.45, 0.50, 0.30), Color(0.60, 0.52, 0.30), Color(0.35, 0.35, 0.45)]
	for i in colors.size():
		_rect("FileBox%d" % i, Vector2(50 + i * 82, 280 - 62 - (i % 2) * 10), Vector2(64, 62 + (i % 2) * 10), colors[i])
	# Alt raf: kutu ve evrak yığını
	_rect("Shelf2", Vector2(800, 280), Vector2(400, 14), COLOR_SHELF)
	_rect("Crate", Vector2(830, 210), Vector2(120, 70), Color(0.50, 0.38, 0.22))
	_rect("Papers", Vector2(990, 250), Vector2(150, 30), Color(0.85, 0.82, 0.72))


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
