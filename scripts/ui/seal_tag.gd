class_name SealTag
extends Control
## Mühür kutusundaki plomba (turuncu plastik etiket + altında seri numarası). Oyuncu tutup sürükler, penceredeki aracın
## yük kapısına bırakır; bırakılan noktayı WorkArea değerlendirir (`released` sinyali), plomba her bırakışta kutudaki
## yerine döner (doğru takıldıysa kutu kapanır). Sürükleme mantığı StampTool ile aynıdır: begin_drag/drag_to/end_drag.

signal grabbed(tag: SealTag)
signal released(tag: SealTag)

const S := GameData.PIXEL_SCALE
const SPRITE_SIZE := Vector2(12, 15) * S           # 48 x 60
const CELL_W := 114.0
const LABEL_H := 26.0
const TAG_SIZE := Vector2(CELL_W, SPRITE_SIZE.y + LABEL_H)
const FACE_LOCAL := Vector2(CELL_W / 2.0, SPRITE_SIZE.y / 2.0)  # bırakma noktası: sprite merkezi
const RETURN_SECONDS := 0.16
const LIFT_SCALE := 1.12
const DIM := Color(0.45, 0.45, 0.50, 0.55)

var series := "" : set = set_series
var home_position := Vector2.ZERO
var enabled := true : set = set_enabled
var dragging := false

var _label: Label
var _grab_offset := Vector2.ZERO
var _tween: Tween


func _init() -> void:
	name = "SealTag"
	size = TAG_SIZE
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pivot_offset = FACE_LOCAL
	var spr := make_sprite("Sprite")
	spr.position = Vector2((CELL_W - SPRITE_SIZE.x) / 2.0, 0)
	add_child(spr)
	_label = Label.new()
	_label.name = "Series"
	_label.position = Vector2(0, SPRITE_SIZE.y)
	_label.size = Vector2(CELL_W, LABEL_H)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Art.use_value_font(_label, 24)
	_label.add_theme_color_override("font_color", Color(0.99, 0.91, 0.67))
	_label.add_theme_color_override("font_outline_color", Color(0.24, 0.15, 0.19))
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


## Plomba görseli (sprite yoksa düz turuncu yedek). Araca takılı küçük hâli için scale 3 verilir.
static func make_sprite(node_name: String, scale: int = S) -> Control:
	var spr: Control = Art.sprite("ui/seal_tag", node_name, scale)
	if spr == null:
		var r := ColorRect.new()
		r.name = node_name
		r.color = Color(0.93, 0.55, 0.15)
		r.size = Vector2(12, 15) * scale
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spr = r
	return spr


func set_series(value: String) -> void:
	series = value
	if _label != null:
		_label.text = value


func place_at(pos: Vector2) -> void:
	home_position = pos
	if not dragging:
		_kill_tween()
		position = pos


func set_enabled(on: bool) -> void:
	enabled = on
	modulate = Color.WHITE if on else DIM
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	if not on and dragging:
		end_drag()


## Bırakma noktası (global koordinat; sprite merkezi).
func face_point() -> Vector2:
	return global_position + FACE_LOCAL


func is_home() -> bool:
	return not dragging and position.is_equal_approx(home_position)


func begin_drag(mouse_global: Vector2) -> bool:
	if not enabled or dragging:
		return false
	_kill_tween()
	dragging = true
	_grab_offset = mouse_global - global_position
	scale = Vector2(LIFT_SCALE, LIFT_SCALE)
	var p := get_parent()
	if p != null:
		p.move_child(self, p.get_child_count() - 1)
	grabbed.emit(self)
	return true


func drag_to(mouse_global: Vector2) -> void:
	if dragging:
		global_position = mouse_global - _grab_offset


func end_drag() -> void:
	if not dragging:
		return
	dragging = false
	scale = Vector2.ONE
	released.emit(self)
	return_home()


func return_home() -> void:
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "position", home_position, RETURN_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if begin_drag(get_global_mouse_position()):
				accept_event()
		elif dragging:
			end_drag()
			accept_event()
	elif event is InputEventMouseMotion and dragging:
		drag_to(get_global_mouse_position())
		accept_event()
