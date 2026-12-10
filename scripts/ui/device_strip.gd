class_name DeviceStrip
extends Control
## Tezgâhın altındaki cihaz şeridi (sol alt, ekranda y 1016..1080, x 0..608): üç küçük dijital ekran.
## Ekran 1: tarih + saat; ekran 2: gün + araç sırası; ekran 3: para + hata + uyarı. VT323 değer fontu.
## Sprite: ui/device_strip (152x16 mantıksal). Ekran kutularının konumu SCREEN_BOXES içinde TEK yerde (mantıksal px);
## sprite ajanı ekran yerlerini değiştirirse yalnız bu sabit güncellenir. Fareyi engellemez.

const S := GameData.PIXEL_SCALE
const SIZE_PX := Vector2(608, 64)
## Mantıksal (x, y, w, h), EnvArt.DEVICE_SCREENS ile aynı: tarih/saat | gün/araç | para/hata/uyarı
const SCREEN_BOXES := [Rect2(4, 4, 54, 8), Rect2(63, 4, 38, 8), Rect2(106, 4, 42, 8)]
const COLOR_STRIP := Color(0.52, 0.46, 0.40)
const COLOR_SCREEN := Color(0.10, 0.16, 0.12)
const COLOR_TEXT := Color(0.55, 0.95, 0.60)

var time_label: Label       # ekran 1
var day_label: Label        # ekran 2
var money_label: Label      # ekran 3


func _init() -> void:
	name = "DeviceStrip"
	size = SIZE_PX
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Art.sprite("ui/device_strip", "Strip")
	if bg == null:
		var r := ColorRect.new()
		r.name = "Strip"
		r.size = SIZE_PX
		r.color = COLOR_STRIP
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
		for i in SCREEN_BOXES.size():
			var b: Rect2 = SCREEN_BOXES[i]
			var scr := ColorRect.new()
			scr.name = "ScreenBox%d" % i
			scr.position = b.position * S
			scr.size = b.size * S
			scr.color = COLOR_SCREEN
			scr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(scr)
	else:
		add_child(bg)
	time_label = _screen_label("TimeScreen", 0, 20)
	day_label = _screen_label("DayScreen", 1, 20)
	money_label = _screen_label("MoneyScreen", 2, 20)


func _screen_label(node_name: String, idx: int, font_size: int) -> Label:
	var b: Rect2 = SCREEN_BOXES[idx]
	var l := Label.new()
	l.name = node_name
	l.position = b.position * S
	l.size = b.size * S
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	Art.use_value_font(l, font_size)
	l.add_theme_color_override("font_color", COLOR_TEXT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Ekranları günceller (her kare değil, main.gd _update_info çağırır).
func update_info(day: DayState, day_number: int) -> void:
	time_label.text = "%s %s" % [day.date_string(), day.time_string()]
	day_label.text = "G%d/%d  A%d/%d" % [day_number, GameData.LAST_DAY, day.vehicle_number(), day.total_vehicles()]
	money_label.text = "₺%d H%d U%d/%d" % [day.money, day.wrong_count, day.warning_count, GameData.FREE_WARNINGS_PER_DAY]
