class_name DocumentCard
extends PanelContainer
## Tek belge. İki durumu vardır:
##  - KAPALI: tezgâhta türüne özgü küçük bir NESNE sprite'ı (pasaport kapağı, zarf, makbuz, kart, kitapçık, film).
##    Kartın boyutu = nesnenin boyutu = tıklama/sürükleme alanı.
##  - AÇIK: masada gerçek evrak: 9-slice zemin + başlık bandı + süs parçaları; üstüne kodun yazdığı başlık/etiket/değer
##    Label'ları (metin sprite'larda yok).
## Sprite yoksa eski düz kâğıt görünümüne düşer. Fareyle sürüklenir; sürükleme mantığını DocumentDesk yürütür,
## kart yalnızca fare olaylarını sinyale çevirir. Dışarıya setup()/clear()/set_open() açılır.

signal grabbed(card: DocumentCard, mouse_global: Vector2)
signal dragged(card: DocumentCard, mouse_global: Vector2)
signal dropped(card: DocumentCard)

const COLOR_PAPER := Color(0.93, 0.90, 0.80)
const COLOR_INK := Color(0.12, 0.12, 0.15)
const COLOR_CAPTION := Color(0.40, 0.38, 0.32)
const COLOR_HEADER := Color(0.25, 0.32, 0.45)
const CLOSED_WIDTH := 300.0  # sprite yokken kapalı kart genişliği (yedek)
const S := GameData.PIXEL_SCALE
const BG_MARGIN := 20.0      # open_* 9-slice kenarı (5 mantıksal px)
const BAND_MARGIN := 12.0  # bevel halkası 3 mantıksal px
const BAND_HEIGHT := 56.0

## Açık belge görünümü. m: içerik kenar boşlukları [sol, üst, sağ, alt] (ekran px); min_h: en küçük yükseklik.
const LAYOUTS := {
	"permit": {"band": "navy", "m": [28, 8, 116, 14], "title": Color(0.93, 0.90, 0.80), "ink": Color(0.12, 0.12, 0.15), "cap": Color(0.40, 0.38, 0.32), "min_h": 232},
	"bill": {"band": "brown", "m": [28, 8, 24, 14], "title": Color(0.93, 0.90, 0.80), "ink": Color(0.12, 0.12, 0.15), "cap": Color(0.40, 0.38, 0.32), "min_h": 0},
	"slip": {"band": "", "m": [28, 28, 24, 30], "title": Color(0.23, 0.27, 0.40), "ink": Color(0.10, 0.10, 0.13), "cap": Color(0.35, 0.41, 0.53), "min_h": 0},
	"reg": {"band": "green", "m": [28, 8, 76, 14], "title": Color(1, 1, 1), "ink": Color(0.10, 0.12, 0.16), "cap": Color(0.23, 0.27, 0.40), "min_h": 160},
	"rules": {"band": "red", "m": [60, 8, 24, 14], "title": Color(0.93, 0.90, 0.80), "ink": Color(0.12, 0.12, 0.15), "cap": Color(0.40, 0.38, 0.32), "min_h": 0},
	"xray": {"band": "", "m": [28, 22, 24, 24], "title": Color(0.75, 0.80, 0.86), "ink": Color(0.93, 0.96, 1.0), "cap": Color(0.55, 0.61, 0.74), "min_h": 0},
}
const ICON_IDS := {"Araba": "doc/icon_car", "Kamyon": "doc/icon_truck", "Tır": "doc/icon_trailer"}

var is_open := false
var open_width := 460.0
var kind := ""                     # permit / bill / slip / reg / rules / xray; "" = düz kâğıt (yedek görünüm)

var _title_label: Label
var _separator: HSeparator
var _rows_box: VBoxContainer
var _field_controls: Dictionary = {}
var _dragging := false
var _object: TextureRect           # kapalı hâl nesnesi
var _deco: Control                 # açık hâl süs parçaları
var _margin: MarginContainer
var _footer: Label
var _vehicle_icon: TextureRect
var _vehicle_type := ""
var _stamp: TextureRect            # karar kaşesi mürekkebi (show_stamp)
var _stamp_pass := true
var _stamp_layer: Control          # kaşe mürekkebi katmanı (kartı doldurur, kırpar)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	_object = TextureRect.new()
	_object.name = "Object"
	_object.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_object.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_object.stretch_mode = TextureRect.STRETCH_SCALE
	_object.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_object)

	_deco = Control.new()
	_deco.name = "Deco"
	_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_deco)

	_margin = MarginContainer.new()
	_margin.name = "Content"
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)

	_stamp_layer = Control.new()
	_stamp_layer.name = "StampLayer"
	_stamp_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_layer.visible = false
	add_child(_stamp_layer)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(box)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 26)
	_title_label.add_theme_color_override("font_color", COLOR_HEADER)
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_title_label)
	_separator = HSeparator.new()
	_separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_separator)

	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 2)
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_rows_box)

	_footer = Label.new()
	_footer.name = "Footer"
	Art.use_value_font(_footer, 17)
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer.visible = false
	box.add_child(_footer)
	set_open(false)


## Belge türünü belirler (kapalı nesne + açık görünüm); sprite'lar yoksa düz kâğıt yedeği kalır.
func set_kind(k: String) -> void:
	kind = k
	_object.texture = Art.tex("doc/closed_%s" % k)
	set_open(is_open)


## Kapalı nesne sprite'ı var mı (yoksa eski başlıklı kapalı kart).
func has_object_art() -> bool:
	return _object.texture != null


## Nesnenin (kapalı kartın) boyutu: ekran pikseli.
func object_size() -> Vector2:
	return _object.texture.get_size() * S if _object.texture != null else Vector2(CLOSED_WIDTH, 0)


## Kart içi kenar boşluğu (yedek düz kâğıt görünümü).
func set_margin(px: int) -> void:
	for side in ["left", "top", "right", "bottom"]:
		_margin.add_theme_constant_override("margin_" + side, px)


## Açık: gerçek evrak görünümü. Kapalı: tezgâh nesnesi. Boyut hemen güncellenir.
func set_open(open: bool) -> void:
	is_open = open
	var obj := _object.texture != null
	_object.visible = (not open) and obj
	_deco.visible = open and _has_open_art()
	_stamp_layer.visible = open
	_rows_box.visible = open
	_separator.visible = open and not _has_open_art()
	_footer.visible = open and _footer.text != ""
	var show_content := open or not obj
	_margin.visible = show_content
	_title_label.visible = show_content
	if open and _has_open_art():
		var lay: Dictionary = LAYOUTS[kind]
		var sb := Art.box("doc/open_%s" % kind, BG_MARGIN)
		add_theme_stylebox_override("panel", sb)
		var m: Array = lay["m"]
		_margin.add_theme_constant_override("margin_left", m[0])
		_margin.add_theme_constant_override("margin_top", m[1])
		_margin.add_theme_constant_override("margin_right", m[2])
		_margin.add_theme_constant_override("margin_bottom", m[3])
		_title_label.add_theme_color_override("font_color", lay["title"])
		_title_label.custom_minimum_size.y = BAND_HEIGHT if lay["band"] != "" else 0.0
		_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if lay["band"] != "" else VERTICAL_ALIGNMENT_TOP
		_footer.add_theme_color_override("font_color", lay["cap"])
		_build_deco()
		custom_minimum_size = Vector2(open_width, float(lay["min_h"]))
	elif not open and obj:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		_margin.add_theme_constant_override("margin_left", 0)
		_margin.add_theme_constant_override("margin_top", 0)
		_margin.add_theme_constant_override("margin_right", 0)
		_margin.add_theme_constant_override("margin_bottom", 0)
		custom_minimum_size = object_size()
	else:
		# yedek: düz kâğıt
		var sb: StyleBox = Art.box("ui/paper", 12.0)
		if sb == null:
			var flat := StyleBoxFlat.new()
			flat.bg_color = COLOR_PAPER
			flat.set_border_width_all(3)
			flat.border_color = COLOR_CAPTION
			flat.set_corner_radius_all(4)
			sb = flat
		add_theme_stylebox_override("panel", sb)
		set_margin(12)
		_title_label.custom_minimum_size.y = 0.0
		_title_label.add_theme_color_override("font_color", COLOR_HEADER)
		custom_minimum_size = Vector2(open_width if open else CLOSED_WIDTH, 0)
	fit()


func _has_open_art() -> bool:
	return kind != "" and LAYOUTS.has(kind) and Art.tex("doc/open_%s" % kind) != null


## Boyutu içeriğin asgari boyutuna çeker.
func fit() -> void:
	size = Vector2.ZERO
	size = get_combined_minimum_size()


## Alt satırdaki küçük seri numarası / not ("" = gizli).
func set_footer(text: String) -> void:
	_footer.text = text
	_footer.visible = is_open and text != ""
	fit()


## Giriş İzni'ndeki araç kutusunun ikonu (türe göre); yoksa kutu boş kalır.
func set_vehicle_type(type_name: String) -> void:
	_vehicle_type = type_name
	if _vehicle_icon != null:
		var t := Art.tex(ICON_IDS.get(type_name, "doc/icon_car"))
		_vehicle_icon.texture = t
		if t != null:
			# kutunun ortasında, tam ×4 boyutta (yer çizgisi için 2 px yukarı)
			var sz: Vector2 = t.get_size() * S
			_vehicle_icon.anchor_left = 0.5
			_vehicle_icon.anchor_right = 0.5
			_vehicle_icon.anchor_top = 0.5
			_vehicle_icon.anchor_bottom = 0.5
			_vehicle_icon.offset_left = -sz.x / 2.0
			_vehicle_icon.offset_right = sz.x / 2.0
			_vehicle_icon.offset_top = -sz.y / 2.0 - S
			_vehicle_icon.offset_bottom = sz.y / 2.0 - S


func vehicle_icon_node() -> TextureRect:
	return _vehicle_icon


## Karar kaşesi: açık belgeye mürekkep basılır. center: kartın YEREL koordinatında basma noktası (null = varsayılan
## nokta); mürekkep belgenin sınırları içine kaydırılır. Giriş İzni'nde damga kutusu mürekkebin altında kalırsa gizlenir.
## Kapalı belgeye ya da zaten kaşeli belgeye basılmaz (false).
func show_stamp(pass_it: bool, center: Variant = null) -> bool:
	if has_stamp() or not is_open:
		return false
	var ink := Art.sprite("ui/stamp_pass_ink" if pass_it else "ui/stamp_reject_ink", "StampInk")
	if ink == null:
		return false
	var c: Vector2 = center if center != null else default_stamp_point()
	var inset := _inset()
	var lo := inset
	var hi := (size - inset - _inset_end() - ink.size).max(Vector2.ZERO) + inset
	var card_pos := (c - ink.size / 2.0).clamp(lo, hi)  # kart yerel (kâğıt kenarının içinde)
	ink.position = card_pos - inset  # katman, kartın iç dikdörtgenine oturur
	_stamp_layer.add_child(ink)
	_stamp = ink
	_stamp_pass = pass_it
	var box := stamp_box_rect()
	if box.size != Vector2.ZERO and Rect2(card_pos, ink.size).has_point(box.get_center()):
		_set_stamp_box_visible(false)  # kaşe boş kutunun yerini alır
	ink.pivot_offset = ink.size / 2.0
	ink.scale = Vector2(1.25, 1.25)
	ink.create_tween().tween_property(ink, "scale", Vector2.ONE, 0.08).set_ease(Tween.EASE_OUT)
	return true


## Kaşenin varsayılan basma noktası (kart yerel): Giriş İzni'nde damga kutusu, diğerlerinde belgenin alt-ortası.
func default_stamp_point() -> Vector2:
	var box := stamp_box_rect()
	if box.size != Vector2.ZERO:
		return box.get_center()
	return Vector2(size.x * 0.5, size.y * 0.62)


## Giriş İzni'ndeki noktalı damga kutusunun kart yerel dikdörtgeni (kutu yoksa boş Rect2).
func stamp_box_rect() -> Rect2:
	var box := _deco.get_node_or_null("StampBox") as Control if _deco != null else null
	if box == null:
		return Rect2()
	var inset := _inset()
	var inner := size - inset - _inset_end()
	return Rect2(inset + Vector2(inner.x * box.anchor_left + box.offset_left, inner.y * box.anchor_top + box.offset_top),
		Vector2(box.offset_right - box.offset_left, box.offset_bottom - box.offset_top))


func has_stamp() -> bool:
	return _stamp != null and is_instance_valid(_stamp)


## Kaşe mürekkebi basıldıysa: GEÇ ise true, GEÇME ise false.
func stamp_is_pass() -> bool:
	return _stamp_pass


## Mürekkebin kart yerel dikdörtgeni (kaşe yoksa boş Rect2).
func stamp_rect() -> Rect2:
	return Rect2(_stamp.position + _inset(), _stamp.size) if has_stamp() else Rect2()


func remove_stamp() -> void:
	if has_stamp():
		_stamp.get_parent().remove_child(_stamp)
		_stamp.queue_free()
	_stamp = null
	_set_stamp_box_visible(true)


func _set_stamp_box_visible(on: bool) -> void:
	var box := _deco.get_node_or_null("StampBox") if _deco != null else null
	if box != null:
		box.visible = on


## Süs parçalarını (başlık bandı, damga kutusu, araç kutusu, barkod...) kurar; konumlar karta göre sabitlenir.
func _build_deco() -> void:
	for ch in _deco.get_children():
		_deco.remove_child(ch)
		ch.queue_free()
	_deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vehicle_icon = null
	var lay: Dictionary = LAYOUTS[kind]
	if lay["band"] != "":
		var band := Panel.new()
		band.name = "Band"
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bsb := Art.box("doc/band_%s" % lay["band"], BAND_MARGIN)
		if bsb != null:
			band.add_theme_stylebox_override("panel", bsb)
		_anchor_rect(band, 0.0, 1.0, 0.0, 0.0, 8, -8, 8, 8 + BAND_HEIGHT)
		_deco.add_child(band)
	match kind:
		"permit":
			_part("doc/stamp_box", "StampBox", 1.0, 1.0, 0.0, 0.0, -100, 8 + BAND_HEIGHT + 12)
			var vb := _part("doc/vehicle_box", "VehicleBox", 1.0, 1.0, 0.0, 0.0, -100, 8 + BAND_HEIGHT + 12 + 48 + 12)
			if vb != null:
				_vehicle_icon = TextureRect.new()
				_vehicle_icon.name = "VehicleIcon"
				_vehicle_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				_vehicle_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				_vehicle_icon.stretch_mode = TextureRect.STRETCH_SCALE
				_vehicle_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
				vb.add_child(_vehicle_icon)
				set_vehicle_type(_vehicle_type if _vehicle_type != "" else "Araba")
		"bill":
			_part("doc/barcode", "Barcode", 1.0, 1.0, 1.0, 1.0, -24 - 96, -26 - 24)
		"reg":
			_part("doc/chip", "Chip", 1.0, 1.0, 0.0, 0.0, -28 - 24, 8 + BAND_HEIGHT + 16)
			_part("doc/holo", "Holo", 1.0, 1.0, 0.0, 0.0, -28 - 24, 8 + BAND_HEIGHT + 16 + 20 + 16)
		"slip":
			for top in [true, false]:
				var z := Art.tiled("doc/zigzag", "ZigzagTop" if top else "ZigzagBottom", Vector2(10, 8))
				if z != null:
					z.flip_v = not top
					_anchor_rect(z, 0.0, 1.0, 0.0 if top else 1.0, 0.0 if top else 1.0, 8, -8, 8 if top else -16, 16 if top else -8)
					_deco.add_child(z)
		"rules":
			var sp := Art.tiled("doc/spine", "Spine", Vector2(24, 10))
			if sp != null:
				_anchor_rect(sp, 0.0, 0.0, 0.0, 1.0, 14, 38, 8 + BAND_HEIGHT + 8, -14)
				_deco.add_child(sp)



## Sprite parçasını (×4) verilen çapa/ofsetle yerleştirir; sprite yoksa null.
func _part(art_id: String, node_name: String, a_l: float, a_r: float, a_t: float, a_b: float, off_x: float, off_y: float) -> TextureRect:
	var r := Art.sprite(art_id, node_name)
	if r == null:
		return null
	var sz := r.size  # çapa verilince Control boyutu yeniden hesaplanır; önce kaydet
	r.anchor_left = a_l
	r.anchor_right = a_r
	r.anchor_top = a_t
	r.anchor_bottom = a_b
	r.offset_left = off_x
	r.offset_right = off_x + sz.x
	r.offset_top = off_y
	r.offset_bottom = off_y + sz.y
	_deco.add_child(r)
	return r


func _anchor_rect(c: Control, a_l: float, a_r: float, a_t: float, a_b: float, o_l: float, o_r: float, o_t: float, o_b: float) -> void:
	c.anchor_left = a_l
	c.anchor_right = a_r
	c.anchor_top = a_t
	c.anchor_bottom = a_b
	c.offset_left = o_l
	c.offset_right = o_r
	c.offset_top = o_t
	c.offset_bottom = o_b


## title: belge başlığı. rows: [[etiket, değer], ...] ya da [[etiket, değer, alan_kimliği], ...].
## Alan kimliği verilen satırın değeri İNCELE modunda tıklanabilir hedef olur (get_field_controls).
## Değer "" ise yalnız etiket gösterilir (bilgi satırı).
## opts: "inline" (etiket ve değer yan yana), "value_size", "caption_size", "title_size".
func setup(title: String, rows: Array, opts: Dictionary = {}) -> void:
	clear()
	_title_label.text = title
	var inline: bool = opts.get("inline", false)
	var value_size: int = opts.get("value_size", 30)
	var caption_size: int = opts.get("caption_size", 20)
	var ink := COLOR_INK
	var cap := COLOR_CAPTION
	if _has_open_art():
		ink = LAYOUTS[kind]["ink"]
		cap = LAYOUTS[kind]["cap"]
	_title_label.add_theme_font_size_override("font_size", opts.get("title_size", 26))
	for row in rows:
		var caption := Label.new()
		caption.text = row[0]
		Art.use_value_font(caption, caption_size)
		caption.add_theme_color_override("font_color", cap)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var has_value := String(row[1]) != ""
		var value: Label = null
		if has_value:
			value = Label.new()
			value.name = "Value"
			value.text = row[1]
			Art.use_value_font(value, value_size)
			value.add_theme_color_override("font_color", ink)
			value.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if inline and has_value:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 10)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(caption)
			line.add_child(value)
			_rows_box.add_child(line)
		else:
			_rows_box.add_child(caption)
			if has_value:
				_rows_box.add_child(value)
		if has_value and row.size() > 2 and String(row[2]) != "":
			_field_controls[row[2]] = value
	fit()


## Alan kimliği -> değer Label'ı (yalnızca alan kimliği bağlanmış satırlar).
func get_field_controls() -> Dictionary:
	return _field_controls


## Yarım kalmış sürüklemeyi bırakır (duraklatma); sinyal göndermez.
func cancel_drag() -> void:
	_dragging = false


## Kartı boşaltır (başlık kalır) ve yarım kalmış sürüklemeyi bırakır.
func clear() -> void:
	remove_stamp()
	_dragging = false
	_field_controls = {}
	for ch in _rows_box.get_children():
		_rows_box.remove_child(ch)
		ch.queue_free()


func set_title(title: String) -> void:
	_title_label.text = title


func get_title() -> String:
	return _title_label.text


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			grabbed.emit(self, get_global_mouse_position())
			accept_event()
		elif _dragging:
			_dragging = false
			dropped.emit(self)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		dragged.emit(self, get_global_mouse_position())
		accept_event()


## Kartın panel çerçevesinin sol-üst / sağ-alt iç boşluğu: çocuk katmanlar (Deco, StampLayer) iç dikdörtgene oturur.
func _inset() -> Vector2:
	var sb := get_theme_stylebox("panel")
	return Vector2(sb.get_margin(SIDE_LEFT), sb.get_margin(SIDE_TOP)) if sb != null else Vector2.ZERO


func _inset_end() -> Vector2:
	var sb := get_theme_stylebox("panel")
	return Vector2(sb.get_margin(SIDE_RIGHT), sb.get_margin(SIDE_BOTTOM)) if sb != null else Vector2.ZERO
