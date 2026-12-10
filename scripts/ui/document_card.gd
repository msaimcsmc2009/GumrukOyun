class_name DocumentCard
extends PanelContainer
## Tek belge: başlık + alan satırları (etiket / değer). Placeholder görünüm.
## İki durumu vardır: kapalı (belge tepsisinde yalnız başlık görünür) ve açık (İşlem Alanı'nda satırlar görünür).
## Fareyle sürüklenebilir; sürükleme mantığını DocumentDesk yürütür, kart yalnızca fare olaylarını sinyale çevirir.
## Belgeler sprite'a geçtiğinde değişecek tek yer burasıdır; dışarıya setup()/clear()/set_open() açılır.

signal grabbed(card: DocumentCard, mouse_global: Vector2)
signal dragged(card: DocumentCard, mouse_global: Vector2)
signal dropped(card: DocumentCard)

const COLOR_PAPER := Color(0.93, 0.90, 0.80)
const COLOR_INK := Color(0.12, 0.12, 0.15)
const COLOR_CAPTION := Color(0.40, 0.38, 0.32)
const COLOR_HEADER := Color(0.25, 0.32, 0.45)
const CLOSED_WIDTH := 300.0

var is_open := false
var open_width := 460.0

var _title_label: Label
var _separator: HSeparator
var _rows_box: VBoxContainer
var _field_controls: Dictionary = {}
var _dragging := false


func _init() -> void:
	var sb: StyleBox = Art.box("ui/paper", 12.0)
	if sb == null:
		var flat := StyleBoxFlat.new()
		flat.bg_color = COLOR_PAPER
		flat.set_border_width_all(3)
		flat.border_color = COLOR_CAPTION
		flat.set_corner_radius_all(4)
		sb = flat
	sb.set_content_margin_all(12)
	add_theme_stylebox_override("panel", sb)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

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
	set_open(false)


## Kart içi kenar boşluğu.
func set_margin(px: int) -> void:
	get_theme_stylebox("panel").set_content_margin_all(px)


## Açık: satırlar görünür, geniş. Kapalı: yalnız başlık, dar (tepsi görünümü). Boyut hemen güncellenir.
func set_open(open: bool) -> void:
	is_open = open
	_separator.visible = open
	_rows_box.visible = open
	custom_minimum_size = Vector2(open_width if open else CLOSED_WIDTH, 0)
	fit()


## Boyutu içeriğin asgari boyutuna çeker.
func fit() -> void:
	size = Vector2.ZERO
	size = get_combined_minimum_size()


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
	_title_label.add_theme_font_size_override("font_size", opts.get("title_size", 26))
	for row in rows:
		var caption := Label.new()
		caption.text = row[0]
		Art.use_value_font(caption, caption_size)
		caption.add_theme_color_override("font_color", COLOR_CAPTION)
		caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var has_value := String(row[1]) != ""
		var value: Label = null
		if has_value:
			value = Label.new()
			value.name = "Value"
			value.text = row[1]
			Art.use_value_font(value, value_size)
			value.add_theme_color_override("font_color", COLOR_INK)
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


## Kartı boşaltır (başlık kalır) ve yarım kalmış sürüklemeyi bırakır.
func clear() -> void:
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
