class_name SealBox
extends Control
## Masanın sağ kenarındaki mühür kutusu: içinde 4 plomba (SealTag). Yalnız plomba beklenirken (open) görünür.
## Bir plomba bırakılınca `tag_dropped(series, global_point)` sinyali gider; ne yapılacağını WorkArea belirler.
## Sürükleme başlayınca/bitince `drag_changed(on)` (kapı vurgusu için).

signal tag_dropped(series: String, global_point: Vector2)
signal drag_changed(on: bool)

const BOX_SIZE := Vector2(228, 208)
const TITLE_H := 28.0

var tags: Array[SealTag] = []


func _init() -> void:
	name = "SealBox"
	size = BOX_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var bg := Panel.new()
	bg.name = "Background"
	bg.size = BOX_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.26, 0.17, 0.12)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.64, 0.42, 0.24)
	sb.set_corner_radius_all(6)
	bg.add_theme_stylebox_override("panel", sb)
	add_child(bg)
	var title := Label.new()
	title.name = "Title"
	title.text = "MÜHÜR KUTUSU"
	title.position = Vector2(0, 2)
	title.size = Vector2(BOX_SIZE.x, TITLE_H)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Art.use_value_font(title, 22)
	title.add_theme_color_override("font_color", Color(0.99, 0.91, 0.67))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	for i in SealRules.CHOICE_COUNT:
		var tag := SealTag.new()
		tag.name = "Tag%d" % i
		tag.place_at(Vector2((i % 2) * SealTag.CELL_W, TITLE_H + 4 + (i / 2) * SealTag.TAG_SIZE.y))
		tag.visible = false
		tag.grabbed.connect(func(_t: SealTag) -> void: drag_changed.emit(true))
		tag.released.connect(_on_tag_released)
		add_child(tag)
		tags.append(tag)


## Kutuyu verilen serilerle açar (karışık sıra = kutudaki sıra).
func open(choices: Array[String]) -> void:
	for i in tags.size():
		tags[i].series = choices[i] if i < choices.size() else ""
		tags[i].visible = i < choices.size()
		tags[i].enabled = true
		tags[i].position = tags[i].home_position
	visible = true


func close() -> void:
	for tag in tags:
		if tag.dragging:
			tag.dragging = false
			tag.scale = Vector2.ONE
		tag.visible = false
	visible = false
	drag_changed.emit(false)


func set_tags_enabled(on: bool) -> void:
	for tag in tags:
		tag.enabled = on


func tag_for_series(series: String) -> SealTag:
	for tag in tags:
		if tag.series == series:
			return tag
	return null


func _on_tag_released(tag: SealTag) -> void:
	drag_changed.emit(false)
	tag_dropped.emit(tag.series, tag.face_point())
