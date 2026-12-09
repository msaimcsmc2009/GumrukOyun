class_name DocumentCard
extends PanelContainer
## Tek belge kartı: başlık + alan satırları (etiket / değer). Placeholder görünüm.
## Belgeler sprite'a geçtiğinde değişecek tek yer burasıdır; dışarıya yalnızca setup()/clear() açılır.

const COLOR_PAPER := Color(0.93, 0.90, 0.80)
const COLOR_INK := Color(0.12, 0.12, 0.15)
const COLOR_CAPTION := Color(0.40, 0.38, 0.32)
const COLOR_HEADER := Color(0.25, 0.32, 0.45)

var _title_label: Label
var _rows_box: VBoxContainer
var _field_controls: Dictionary = {}


func _init() -> void:
	custom_minimum_size = Vector2(520, 280)
	var sb := StyleBoxFlat.new()
	sb.bg_color = COLOR_PAPER
	sb.set_border_width_all(3)
	sb.border_color = COLOR_CAPTION
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(18)
	add_theme_stylebox_override("panel", sb)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 34)
	_title_label.add_theme_color_override("font_color", COLOR_HEADER)
	box.add_child(_title_label)
	box.add_child(HSeparator.new())

	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 2)
	box.add_child(_rows_box)


## Kart içi kenar boşluğu (kalabalık yerleşimlerde küçültülür).
func set_margin(px: int) -> void:
	(get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(px)


## title: belge başlığı. rows: [[etiket, değer], ...] ya da [[etiket, değer, alan_kimliği], ...].
## Alan kimliği verilen satırın değeri İNCELE modunda tıklanabilir hedef olur (get_field_controls).
## Değer "" ise yalnız etiket gösterilir (bilgi satırı).
## opts: "inline" (etiket ve değer yan yana), "value_size", "caption_size", "title_size".
func setup(title: String, rows: Array, opts: Dictionary = {}) -> void:
	clear()
	_title_label.text = title
	var inline: bool = opts.get("inline", false)
	var value_size: int = opts.get("value_size", 38)
	var caption_size: int = opts.get("caption_size", 22)
	_title_label.add_theme_font_size_override("font_size", opts.get("title_size", 34))
	for row in rows:
		var caption := Label.new()
		caption.text = row[0]
		caption.add_theme_font_size_override("font_size", caption_size)
		caption.add_theme_color_override("font_color", COLOR_CAPTION)
		var has_value := String(row[1]) != ""
		var value: Label = null
		if has_value:
			value = Label.new()
			value.name = "Value"
			value.text = row[1]
			value.add_theme_font_size_override("font_size", value_size)
			value.add_theme_color_override("font_color", COLOR_INK)
			value.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if inline and has_value:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 10)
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


## Alan kimliği -> değer Label'ı (yalnızca alan kimliği bağlanmış satırlar).
func get_field_controls() -> Dictionary:
	return _field_controls


## Kartı boşaltır (başlık kalır).
func clear() -> void:
	_field_controls = {}
	for ch in _rows_box.get_children():
		_rows_box.remove_child(ch)
		ch.queue_free()


func set_title(title: String) -> void:
	_title_label.text = title


func get_title() -> String:
	return _title_label.text
