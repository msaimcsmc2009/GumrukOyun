class_name StampTool
extends Control
## Masada duran fiziksel kaşe (yeşil GEÇ / kırmızı GEÇME). Oyuncu kaşeyi tutup sürükler, bir belgenin üstüne bırakır;
## bırakılan noktayı ve ne yapılacağını WorkArea belirler (`released` sinyali). Kaşe her bırakışta kısa bir
## tween'le yerine döner. Devre dışıyken sönük görünür ve tutulamaz. Sürükleme mantığı begin_drag/drag_to/end_drag'dedir
## (testler fare olayı olmadan çağırır; _gui_input yalnızca fare olaylarını bunlara çevirir).

signal released(tool: StampTool)

const S := GameData.PIXEL_SCALE
const TOOL_SIZE := Vector2(20, 28) * S          # sprite boyutu (ekran px)
const LABEL_H := 30.0
const FACE_LOCAL := Vector2(10, 24) * S          # lastik yüzün (basma noktasının) sprite içindeki yeri
const RETURN_SECONDS := 0.16
const LIFT_SCALE := 1.12
const DIM := Color(0.45, 0.45, 0.50, 0.55)

var pass_it := true
var home_position := Vector2.ZERO
var enabled := true : set = set_enabled
var dragging := false

var _sprite: TextureRect
var _label: Label
var _grab_offset := Vector2.ZERO
var _tween: Tween


func _init(p_pass: bool = true) -> void:
	pass_it = p_pass
	name = "PassStamp" if pass_it else "RejectStamp"
	size = Vector2(TOOL_SIZE.x, TOOL_SIZE.y)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pivot_offset = FACE_LOCAL
	_sprite = Art.sprite("ui/stamp_tool_pass" if pass_it else "ui/stamp_tool_reject", "Sprite")
	if _sprite == null:  # asset yoksa düz renkli yedek
		var r := ColorRect.new()
		r.color = Color(0.20, 0.55, 0.28) if pass_it else Color(0.70, 0.20, 0.18)
		r.size = TOOL_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)
	else:
		add_child(_sprite)
	_label = Label.new()
	_label.name = "Caption"
	_label.text = "GEÇ" if pass_it else "GEÇME"
	_label.position = Vector2(-20, TOOL_SIZE.y + 2)
	_label.size = Vector2(TOOL_SIZE.x + 40, LABEL_H)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Art.use_value_font(_label, 28)
	_label.add_theme_color_override("font_color", Color(0.99, 0.91, 0.67))
	_label.add_theme_color_override("font_outline_color", Color(0.24, 0.15, 0.19))
	_label.add_theme_constant_override("outline_size", 6)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


## Kaşenin yerleştiği yer (WorkArea yerel koordinatı).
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


## Kaşenin lastik yüzü: basma noktası (üst kontrolün yerel koordinatı).
func face_point() -> Vector2:
	return position + FACE_LOCAL


## Kaşe yerinde mi (sürüklenmiyor, dönüş tween'i bitti).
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
	return true


## Kaşe fareyi izler.
func drag_to(mouse_global: Vector2) -> void:
	if dragging:
		global_position = mouse_global - _grab_offset


## Bırakır: `released` sinyali (WorkArea karar verir) ve yerine dönüş.
func end_drag() -> void:
	if not dragging:
		return
	dragging = false
	scale = Vector2.ONE
	released.emit(self)
	return_home()


## Sürüklemeyi karar vermeden bırakır (duraklatma): `released` gitmez, kaşe yerine döner.
func cancel_drag() -> void:
	if not dragging:
		return
	dragging = false
	scale = Vector2.ONE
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
