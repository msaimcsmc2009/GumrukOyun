class_name Art
extends RefCounted
## Piksel art asset erişimi (assets/generated/). Asset yoksa null döner; çağıran placeholder'a düşer.
## Sprite'lar mantıksal çözünürlükte çizilir, ekranda GameData.PIXEL_SCALE (×4) ile gösterilir.
## 9-slice / döşeme dokuları üreticide zaten ×4 büyütülmüş yazılır (kenar kalınlıkları piksel cinsinden verilir).

const ROOT := "res://assets/generated/"

static var _cache: Dictionary = {}


## "vehicle/car" -> assets/generated/vehicle/car.png. Yoksa null.
static func tex(id: String) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var path := ROOT + id + ".png"
	if not ResourceLoader.exists(path):
		return null
	var t := load(path) as Texture2D
	if t != null:
		_cache[id] = t
	return t


## Sprite'ı ×PIXEL_SCALE boyutunda TextureRect olarak verir; asset yoksa null. Fareyi engellemez.
static func sprite(id: String, node_name: String, scale: int = GameData.PIXEL_SCALE) -> TextureRect:
	var t := tex(id)
	if t == null:
		return null
	var r := TextureRect.new()
	r.name = node_name
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = t.get_size() * scale
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Dokuyu (verilen piksel boyutunda) döşeyen TextureRect (masa dokusu gibi). Yoksa null.
static func tiled(id: String, node_name: String, sz: Vector2) -> TextureRect:
	var t := tex(id)
	if t == null:
		return null
	var r := TextureRect.new()
	r.name = node_name
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## 9-slice StyleBoxTexture. margin: kenar kalınlığı (ekran pikseli). Asset yoksa null.
static func box(id: String, margin: float, draw_center: bool = true) -> StyleBoxTexture:
	var t := tex(id)
	if t == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.set_texture_margin_all(margin)
	sb.draw_center = draw_center
	return sb


## Düğme durum kutuları: tone = green/red/blue/purple/amber/gray. Hepsi yoksa boş sözlük.
static func button_boxes(tone: String, margin: float = 12.0) -> Dictionary:
	var out := {}
	for state in ["normal", "hover", "pressed"]:
		var sb := box("ui/btn_%s_%s" % [tone, state], margin)
		if sb == null:
			return {}
		out[state] = sb
	return out


## Değer/sayı fontu: Pixelify Sans'ta Z/2, 8/S/6, G/6 gibi karakterler karışıyor; plaka, sayı, tarih, ağırlık,
## mühür no ve bilgi panosu gibi okunurluğun oynanışı etkilediği yerlerde VT323 kullanılır (₺ ve Türkçe harfler dahil).
const VALUE_FONT_PATH := "res://assets/fonts/VT323-Regular.ttf"
const VALUE_FONT_SCALE := 1.3  # VT323 aynı punto için daha küçük çizilir; boyut bu katsayıyla büyütülür


static func value_font() -> Font:
	return load(VALUE_FONT_PATH) as Font


static func value_size(base_size: int) -> int:
	return int(round(base_size * VALUE_FONT_SCALE))


## Label'ı değer fontuna geçirir; base_size Pixelify'daki eski punto (VT323 için ölçeklenir).
static func use_value_font(label: Label, base_size: int) -> void:
	var f := value_font()
	if f != null:
		label.add_theme_font_override("font", f)
		label.add_theme_font_size_override("font_size", value_size(base_size))
	else:
		label.add_theme_font_size_override("font_size", base_size)
