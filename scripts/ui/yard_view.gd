class_name YardView
extends Control
## Gümrük sahası (sağ üst cam arkası): kanopi, bina, çit, bayraklar, bekleyen araç kuyruğu, şerit lambaları ve
## bariyer. GEÇ'te araç sahaya girer, bariyer kalkar, araç geçer, bariyer iner (Tween; kol kare kare piksel sprite).
## Oyun mantığını bilmez: main.gd kuyruk türlerini verir (set_queue) ve geçişi başlatır (pass_vehicle).
## Asset yoksa (Art.tex null) düz renkli zemin kalır; mantık (bariyer durumu, kuyruk) yine çalışır.

const SIZE_PX := Vector2(1248, 460)
const QUEUE_MAX := 3                      # en fazla bu kadar bekleyen araç çizilir
const PASS_SECONDS := 2.6                 # sahadan geçiş süresi (bariyer kalkma/inme dahil)
const BARRIER_SECONDS := 0.5              # kolun kalkma / inme süresi
const BARRIER_FRAMES := 7                 # yard/barrier_0 (kapalı) .. barrier_6 (açık)
const S := GameData.PIXEL_SCALE
const BARRIER_POS := Vector2(145, 36) * S # kol karesinin sol-üstü (mafsal 204,95 - kare içi 59,59)
const BARRIER_TIP_X := 158.0 * S          # kapalı kolun ucu (araç buradan öteye ancak açıkken geçer)
const BARRIER_PIVOT_X := 204.0 * S
const LANE_Y_FRONT := 110.0 * S           # bizim şerit: araç tekerlek altı
const LANE_Y_BACK := 95.0 * S             # bekleme şeridi
const QUEUE_HEAD_X := 150.0 * S
const COLOR_SKY := Color(0.55, 0.70, 0.82)
const TYPE_KEYS := {"Araba": "car", "Kamyon": "truck", "Tır": "trailer_truck"}

var barrier_frame := 0                    # 0 kapalı ... BARRIER_FRAMES-1 açık
var pass_active := false                  # saha geçişi sürüyor
var queue_nodes: Array[TextureRect] = []  # görünen bekleyen araçlar (sıra: baştaki önce)
var queue_types: Array[String] = []

var _bg: Control
var _queue_box: Control
var _lamp_green: TextureRect
var _lamp_red: TextureRect
var _barrier: TextureRect
var _vehicle: TextureRect
var _tween: Tween


func _init() -> void:
	name = "Yard"
	size = SIZE_PX
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg = Art.sprite("yard/bg", "YardBg")
	if _bg == null:
		var r := ColorRect.new()
		r.name = "YardBg"
		r.color = COLOR_SKY
		r.size = SIZE_PX
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg = r
	_bg.size = SIZE_PX
	add_child(_bg)
	_queue_box = Control.new()
	_queue_box.name = "Queue"
	_queue_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_queue_box)
	_lamp_green = _make_lamp("LampGreen", Vector2(174, 56) * S)
	_lamp_red = _make_lamp("LampRed", Vector2(188, 56) * S)
	_barrier = Art.sprite("yard/barrier_0", "Barrier")
	if _barrier == null:
		_barrier = TextureRect.new()
		_barrier.name = "Barrier"
		_barrier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barrier.position = BARRIER_POS
	add_child(_barrier)
	_vehicle = TextureRect.new()
	_vehicle.name = "PassVehicle"
	_vehicle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vehicle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vehicle.stretch_mode = TextureRect.STRETCH_SCALE
	_vehicle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vehicle.visible = false
	add_child(_vehicle)
	_apply_barrier()


func _make_lamp(node_name: String, pos: Vector2) -> TextureRect:
	var l := Art.sprite("yard/lamp_red_off", node_name)
	if l == null:
		l = TextureRect.new()
		l.name = node_name
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = pos
	add_child(l)
	return l


# ---------------------------------------------------------------- Bariyer

func is_barrier_open() -> bool:
	return barrier_frame >= BARRIER_FRAMES - 1


## Kol karesini ayarlar (0 kapalı .. BARRIER_FRAMES-1 açık); lambalar ona uyar: kapalıyken kırmızı X, açılınca yeşil ok.
func set_barrier_frame(v: float) -> void:
	var f := clampi(int(round(v)), 0, BARRIER_FRAMES - 1)
	if f == barrier_frame:
		return
	barrier_frame = f
	_apply_barrier()


func _apply_barrier() -> void:
	var t := Art.tex("yard/barrier_%d" % barrier_frame)
	if t != null:
		_barrier.texture = t
		_barrier.size = t.get_size() * S
	var open := barrier_frame > 0
	_set_lamp(_lamp_green, "yard/lamp_green_%s" % ("on" if open else "off"))
	_set_lamp(_lamp_red, "yard/lamp_red_%s" % ("off" if open else "on"))


func _set_lamp(lamp: TextureRect, art_id: String) -> void:
	var t := Art.tex(art_id)
	if t != null:
		lamp.texture = t
		lamp.size = t.get_size() * S


# ---------------------------------------------------------------- Kuyruk

## Bekleyen araçların türleri (baştaki ilk); en fazla QUEUE_MAX çizilir.
func set_queue(types: Array) -> void:
	for n in queue_nodes:
		_queue_box.remove_child(n)
		n.queue_free()
	queue_nodes.clear()
	queue_types.clear()
	var cursor := QUEUE_HEAD_X
	for t in types:
		if queue_nodes.size() >= QUEUE_MAX:
			break
		var type_name := String(t)
		queue_types.append(type_name)
		var spr := Art.sprite("yard/%s_far" % TYPE_KEYS.get(type_name, "car"), "Q%d" % queue_nodes.size())
		if spr == null:
			spr = TextureRect.new()
			spr.name = "Q%d" % queue_nodes.size()
			spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spr.position = Vector2(cursor - spr.size.x, LANE_Y_BACK - spr.size.y)
		cursor = spr.position.x - 3.0 * S
		_queue_box.add_child(spr)
		queue_nodes.append(spr)


# ---------------------------------------------------------------- Geçiş

## GEÇ'te pencereden çıkan araç sahaya girer: bariyer kalkar, araç geçer, bariyer iner.
func pass_vehicle(type_name: String) -> void:
	_kill_tween()
	var t := Art.tex("yard/%s_mid" % TYPE_KEYS.get(type_name, "car"))
	var w: float = t.get_size().x * S if t != null else 120.0
	if t != null:
		_vehicle.texture = t
		_vehicle.size = t.get_size() * S
	_vehicle.position = Vector2(-w, LANE_Y_FRONT - _vehicle.size.y)
	_vehicle.visible = true
	pass_active = true
	var dist := SIZE_PX.x + 20.0 + w
	var t_front := BARRIER_TIP_X * PASS_SECONDS / dist                    # aracın burnu kol ucuna varır
	var t_rear := (BARRIER_PIVOT_X + 32.0 + w) * PASS_SECONDS / dist      # araç mafsalı geçer
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_vehicle, "position:x", SIZE_PX.x + 20.0, PASS_SECONDS)
	_tween.tween_method(set_barrier_frame, 0.0, float(BARRIER_FRAMES - 1), BARRIER_SECONDS) \
		.set_delay(maxf(0.0, t_front - BARRIER_SECONDS - 0.1))
	_tween.tween_method(set_barrier_frame, float(BARRIER_FRAMES - 1), 0.0, BARRIER_SECONDS).set_delay(t_rear)
	_tween.tween_callback(_finish_pass).set_delay(maxf(PASS_SECONDS, t_rear + BARRIER_SECONDS))


func _finish_pass() -> void:
	pass_active = false
	_vehicle.visible = false
	set_barrier_frame(0)


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


## Yeni gün / yeniden başlatma: geçiş durur, bariyer kapanır, kuyruk temizlenir.
func reset() -> void:
	_kill_tween()
	pass_active = false
	_vehicle.visible = false
	set_barrier_frame(0)
	set_queue([])


## Testler için: devam eden geçiş animasyonunu verilen süre kadar ilerletir.
func step_pass(seconds: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.custom_step(seconds)
