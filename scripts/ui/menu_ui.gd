class_name MenuUi
extends RefCounted
## Ana menü, krediler ve duraklatma menüsünün ortak parçaları: oyun içi panellerle aynı görünen düğme, panel ve etiket.
## Düğmeler Art.button_boxes sprite'larını kullanır; asset yoksa düz renkli yedeğe düşer.

const COLOR_PANEL := Color(0.20, 0.14, 0.10, 1.0)  # work_area bülten/özet paneliyle aynı
const COLOR_PANEL_BORDER := Color(0.45, 0.32, 0.20)
const COLOR_TITLE := Color(1.0, 0.85, 0.4)
const COLOR_TEXT := Color(0.92, 0.92, 0.92)
const COLOR_DIM := Color(0.70, 0.80, 0.95)
const FALLBACK_TONES := {
	"green": Color(0.20, 0.55, 0.28), "red": Color(0.70, 0.20, 0.18), "blue": Color(0.25, 0.42, 0.62),
	"purple": Color(0.40, 0.32, 0.60), "amber": Color(0.85, 0.65, 0.15), "gray": Color(0.35, 0.37, 0.40),
}


## Klavyeyle gezilebilen menü düğmesi. Odaklıyken "hover" görünümünü alır.
static func button(text: String, tone: String, min_size: Vector2, font_size: int = 36) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", font_size)
	var boxes := Art.button_boxes(tone)
	var gray := Art.button_boxes("gray")
	if not boxes.is_empty() and not gray.is_empty():
		b.add_theme_stylebox_override("normal", boxes["normal"])
		b.add_theme_stylebox_override("hover", boxes["hover"])
		b.add_theme_stylebox_override("pressed", boxes["pressed"])
		b.add_theme_stylebox_override("focus", boxes["hover"])
		b.add_theme_stylebox_override("disabled", gray["normal"])
	else:
		var color: Color = FALLBACK_TONES.get(tone, FALLBACK_TONES["blue"])
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = color.lightened(0.15) if state in ["hover", "focus"] else color
			if state == "pressed":
				sb.bg_color = color.darkened(0.2)
			elif state == "disabled":
				sb.bg_color = color.darkened(0.55)
			sb.set_corner_radius_all(8)
			b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.45))
	return b


static func label(text: String, font_size: int, color: Color = COLOR_TEXT, center: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Koyu kahverengi çerçeveli panel (içine VBoxContainer konur); içerik boyutuna göre büyür.
static func panel(node_name: String, min_size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = node_name
	p.custom_minimum_size = min_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_PANEL
	sb.set_border_width_all(4)
	sb.border_color = COLOR_PANEL_BORDER
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(40)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Tüm ekranı kaplayan yarı saydam karartma (arkadaki girdiyi yutar).
static func dim(node_name: String, alpha: float = 0.6) -> ColorRect:
	var r := ColorRect.new()
	r.name = node_name
	r.color = Color(0, 0, 0, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	return r


static func centered(node_name: String) -> CenterContainer:
	var c := CenterContainer.new()
	c.name = node_name
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
