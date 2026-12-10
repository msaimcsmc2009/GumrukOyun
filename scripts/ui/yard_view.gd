class_name YardView
extends Control
## Üst şerit: tam genişlikte KUŞBAKIŞI gümrük sahası (1920x320 = 480x80 mantıksal, ×4).
## Giriş şeridinde araç kuyruğu soldan kulübeye doğru ilerler, kulübenin yanında (bariyerin solunda) durur;
## GEÇ'te bariyer kalkar, araç sağa gider, bariyer iner; GEÇME'de araç dönüş şeridine geçer (sprite aynalanır) ve sola gider.
## Oyun mantığını bilmez: main.gd kuyruk türlerini verir (set_queue / bring_next) ve kararı iletir (release).
## Sprite yoksa (Art.tex null) düz renkli placeholder dikdörtgenlerle çalışır. Tüm konumlar ×4 ızgaraya oturtulur.
## Sprite adları: yard_td/{ground,booth,barrier_0..3,lamp_red,lamp_green}, vehicle_td/{car,truck,trailer_truck}.

const S := GameData.PIXEL_SCALE
const SIZE_PX := Vector2(1920, 320)

# Mantıksal koordinatlar (sprite ajanı kesinleştirirse yalnızca bu sabitler değişir)
const LANE_ENTRY_Y := 30          # giriş şeridi merkezi
const LANE_RETURN_Y := 54         # dönüş şeridi merkezi
const STOP_FRONT_X := 89           # durma noktası: aracın burnu (DUR çizgisi x 90..91 öncesi)
const BARRIER_X := 96             # bariyer merkezi
const BARRIER_SIZE := Vector2i(8, 20)
const BARRIER_POS := Vector2i(92, 18)   # bariyer sol-üst
const BOOTH_POS := Vector2i(64, 4)       # kulübe sol-üst
const LAMP_POS := Vector2i(86, 19)       # lamba sol-üst
const BOOTH_X := 76               # kulübe merkezi (ekran x 304 = sol sütunun ortası)
const BOOTH_SIZE := Vector2i(24, 20)
const LAMP_SIZE := 4
const QUEUE_GAP := 3
const QUEUE_MAX := 5              # en fazla bu kadar bekleyen araç çizilir
const DEFAULT_SIZE := {           # sprite yokken placeholder boyutları (mantıksal)
	"Araba": Vector2i(20, 10), "Kamyon": Vector2i(28, 12), "Tır": Vector2i(44, 12),
}

const BARRIER_FRAMES := 4         # yard_td/barrier_0 (kapalı) .. barrier_3 (açık)
const BARRIER_SECONDS := 0.35     # kolun kalkma / inme süresi
const ARRIVE_SECONDS := 2.5       # kuyruktan durma noktasına (yakın plan araç yanaşma süresiyle aynı)
const PASS_SECONDS := 2.4         # GEÇ: bariyerden geçip ekrandan çıkış
const TURN_SECONDS := 0.5         # GEÇME: dönüş şeridine geçiş
const RETURN_SECONDS := 1.8       # GEÇME: sola gidip çıkış

const COLOR_GROUND := Color(0.74, 0.72, 0.66)
const COLOR_LANE := Color(0.64, 0.64, 0.62)
const COLOR_BOOTH := Color(0.88, 0.76, 0.52)
const COLOR_BARRIER := Color(0.85, 0.25, 0.20)

var barrier_frame := 0                    # 0 kapalı ... BARRIER_FRAMES-1 açık
var pass_active := false                  # bir araç sahadan çıkış animasyonunda
var current_vehicle: Control              # durma noktasındaki (kulübenin yanındaki) araç; yoksa null
var current_type := ""
var leaving_vehicle: Control              # çıkış animasyonundaki araç
var leaving_flipped := false              # GEÇME: dönüşte sprite aynalandı mı
var queue_nodes: Array[Control] = []      # bekleyen araçlar (sıra: baştaki önce)
var queue_types: Array[String] = []

var _vehicles: Control
var _barrier: Control
var _lamp: Control
var _arrive_tween: Tween
var _depart_tween: Tween


func _init() -> void:
	name = "Yard"
	size = SIZE_PX
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ground: Control = Art.sprite("yard_td/ground", "Ground")
	if ground == null:
		ground = _rect_node("Ground", Vector2.ZERO, SIZE_PX, COLOR_GROUND)
		for lane_y in [LANE_ENTRY_Y, LANE_RETURN_Y]:
			var lane := _rect_node("Lane", Vector2(0, (lane_y - 6) * S), Vector2(SIZE_PX.x, 12 * S), COLOR_LANE)
			ground.add_child(lane)
	add_child(ground)
	var booth: Control = Art.sprite("yard_td/booth", "Booth")
	if booth == null:
		booth = _rect_node("Booth", Vector2.ZERO, Vector2(BOOTH_SIZE) * S, COLOR_BOOTH)
	booth.position = Vector2(BOOTH_POS) * S
	add_child(booth)
	_vehicles = Control.new()
	_vehicles.name = "Vehicles"
	_vehicles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vehicles)
	_barrier = _make_sprite("yard_td/barrier_0", "Barrier", Vector2(BARRIER_SIZE), COLOR_BARRIER)
	_barrier.position = Vector2(BARRIER_POS) * S
	add_child(_barrier)
	_lamp = _make_sprite("yard_td/lamp_red", "Lamp", Vector2(LAMP_SIZE, LAMP_SIZE), Color(0.9, 0.2, 0.2))
	_lamp.position = Vector2(LAMP_POS) * S
	add_child(_lamp)
	_apply_barrier()


func _rect_node(node_name: String, pos: Vector2, sz: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.name = node_name
	r.position = pos
	r.size = sz
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Sprite (×4) ya da placeholder ColorRect (mantıksal boyut ×4).
func _make_sprite(art_id: String, node_name: String, logical_size: Vector2, fallback: Color) -> Control:
	var s := Art.sprite(art_id, node_name)
	if s != null:
		return s
	return _rect_node(node_name, Vector2.ZERO, logical_size * S, fallback)


func _make_vehicle(type_name: String, node_name: String) -> Control:
	var art_id: String = GameData.VEHICLE_TD_SPRITES.get(type_name, GameData.VEHICLE_TD_SPRITES["Araba"])
	var def_size: Vector2i = DEFAULT_SIZE.get(type_name, DEFAULT_SIZE["Araba"])
	var color: Color = GameData.vehicle_type_by_name(type_name).get("color", Color(0.5, 0.5, 0.6))
	var v := _make_sprite(art_id, node_name, Vector2(def_size), color)
	_vehicles.add_child(v)
	return v


## Düğüm genişliği (mantıksal px).
func _w(node: Control) -> float:
	return node.size.x / S


func _snap(v: float) -> float:
	return roundf(v / S) * S


## Aracı şerit merkezine (mantıksal y) ve sol kenarına (mantıksal x) yerleştirir; ×4 hizalı.
func _place(node: Control, left: float, lane_y: float) -> void:
	node.position = Vector2(_snap(left * S), _snap((lane_y - node.size.y / S / 2.0) * S))


func _set_x(v: float, node: Control) -> void:
	if is_instance_valid(node):
		node.position.x = _snap(v)


func _set_y(v: float, node: Control) -> void:
	if is_instance_valid(node):
		node.position.y = _snap(v)


# ---------------------------------------------------------------- Bariyer

func is_barrier_open() -> bool:
	return barrier_frame >= BARRIER_FRAMES - 1


## Kol karesini ayarlar (0 kapalı .. BARRIER_FRAMES-1 açık); lamba kapalıyken kırmızı, açılınca yeşil.
func set_barrier_frame(v: float) -> void:
	var f := clampi(int(round(v)), 0, BARRIER_FRAMES - 1)
	if f == barrier_frame:
		return
	barrier_frame = f
	_apply_barrier()


func _apply_barrier() -> void:
	var open := barrier_frame > 0
	var t := Art.tex("yard_td/barrier_%d" % barrier_frame)
	if t != null and _barrier is TextureRect:
		(_barrier as TextureRect).texture = t
	elif _barrier is ColorRect:
		# placeholder: kapalıyken tam boy, açıkken yukarı kalkmış kısa kol
		(_barrier as ColorRect).size = Vector2(BARRIER_SIZE.x, BARRIER_SIZE.y if not open else 4) * S
		(_barrier as ColorRect).color = Color(0.40, 0.70, 0.35) if open else COLOR_BARRIER
	var lt := Art.tex("yard_td/lamp_green" if open else "yard_td/lamp_red")
	if lt != null and _lamp is TextureRect:
		(_lamp as TextureRect).texture = lt
	elif _lamp is ColorRect:
		(_lamp as ColorRect).color = Color(0.35, 0.85, 0.35) if open else Color(0.9, 0.2, 0.2)


# ---------------------------------------------------------------- Kuyruk

## Kuyruk düzeni: durma noktasında araç yoksa ilk araç DUR çizgisine burnunu dayar; varsa onun arkasından başlar (sol kenarlar, mantıksal).
func _queue_lefts(nodes: Array) -> Array[float]:
	var out: Array[float] = []
	var front := float(STOP_FRONT_X)
	if current_vehicle != null:
		front = STOP_FRONT_X - _w(current_vehicle) - QUEUE_GAP
	for n in nodes:
		var left := front - _w(n)
		out.append(left)
		front = left - QUEUE_GAP
	return out


## Bekleyen araçların türleri (baştaki ilk); en fazla QUEUE_MAX çizilir. Hepsi anında yerine konur.
func set_queue(types: Array) -> void:
	_clear_queue()
	for t in types:
		if queue_nodes.size() >= QUEUE_MAX:
			break
		queue_types.append(String(t))
		queue_nodes.append(_make_vehicle(String(t), "Q%d" % queue_nodes.size()))
	var lefts := _queue_lefts(queue_nodes)
	for i in queue_nodes.size():
		_place(queue_nodes[i], lefts[i], LANE_ENTRY_Y)


func _clear_queue() -> void:
	for n in queue_nodes:
		n.queue_free()
	queue_nodes.clear()
	queue_types.clear()


## Sıradaki araç durma noktasına yanaşır (yakın plan yanaşmasıyla aynı sürede); kuyruk bir sıra ilerler.
## waiting_types: bu araçtan sonra bekleyenler (en fazla QUEUE_MAX çizilir).
func bring_next(type_name: String, waiting_types: Array) -> void:
	_kill(_arrive_tween)
	if current_vehicle != null:
		current_vehicle.queue_free()
		current_vehicle = null
	var node: Control
	if not queue_nodes.is_empty() and queue_types[0] == type_name:
		node = queue_nodes.pop_front()
		queue_types.pop_front()
	else:
		node = _make_vehicle(type_name, "Current")
		_place(node, -_w(node) - 2.0, LANE_ENTRY_Y)
	node.name = "Current"
	current_vehicle = node
	current_type = type_name
	_arrive_tween = create_tween().set_parallel(true)
	var target_left := STOP_FRONT_X - _w(node)
	_arrive_tween.tween_method(_set_x.bind(node), node.position.x, _snap(target_left * S), ARRIVE_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# kuyruğu yeni bekleyenlerle eşitle: aynı tür sırasını koruyanlar kayar, eksikler eklenir, fazlalar silinir
	var want: Array[String] = []
	for t in waiting_types:
		if want.size() >= QUEUE_MAX:
			break
		want.append(String(t))
	var keep := 0
	while keep < queue_nodes.size() and keep < want.size() and queue_types[keep] == want[keep]:
		keep += 1
	while queue_nodes.size() > keep:
		queue_nodes.pop_back().queue_free()
		queue_types.pop_back()
	for i in range(keep, want.size()):
		queue_types.append(want[i])
		queue_nodes.append(_make_vehicle(want[i], "Q%d" % i))
		_place(queue_nodes[i], -200.0, LANE_ENTRY_Y)  # sahne dışında; aşağıda hedefine kayar
	var lefts := _queue_lefts(queue_nodes)
	for i in queue_nodes.size():
		_arrive_tween.tween_method(_set_x.bind(queue_nodes[i]), queue_nodes[i].position.x, _snap(lefts[i] * S), ARRIVE_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Karar sonrası çıkış

## Durma noktasındaki araç karar sonrası çıkar. GEÇ: bariyer kalkar, araç sağa gider, bariyer iner.
## GEÇME: araç dönüş şeridine geçer (sprite aynalanır) ve sola gidip çıkar.
func release(pass_it: bool) -> void:
	if current_vehicle == null:
		return
	_finish_departure()
	_kill(_arrive_tween)
	leaving_vehicle = current_vehicle
	current_vehicle = null
	leaving_flipped = false
	pass_active = true
	_depart_tween = create_tween().set_parallel(true)
	if pass_it:
		_start_pass()
	else:
		_start_return()


func _start_pass() -> void:
	var node := leaving_vehicle
	var x0 := node.position.x
	var x_end := SIZE_PX.x + 8.0
	var dist := x_end - x0
	# araç mafsalı geçince (sol kenarı bariyerin sağına varınca) kol iner; ease-in ivmesiyle süre hesaplanır
	var past := ((BARRIER_X + BARRIER_SIZE.x / 2) * S - x0) / dist
	var t_lower := BARRIER_SECONDS + PASS_SECONDS * sqrt(clampf(past, 0.0, 1.0))
	Sfx.play("barrier")
	_depart_tween.tween_callback(Sfx.play.bind("barrier")).set_delay(t_lower)
	_depart_tween.tween_method(set_barrier_frame, 0.0, float(BARRIER_FRAMES - 1), BARRIER_SECONDS)
	_depart_tween.tween_method(_set_x.bind(node), x0, x_end, PASS_SECONDS) \
		.set_delay(BARRIER_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_depart_tween.tween_method(set_barrier_frame, float(BARRIER_FRAMES - 1), 0.0, BARRIER_SECONDS).set_delay(t_lower)
	_depart_tween.tween_callback(_finish_departure).set_delay(maxf(BARRIER_SECONDS + PASS_SECONDS, t_lower + BARRIER_SECONDS))


func _start_return() -> void:
	var node := leaving_vehicle
	var y0 := node.position.y
	var y1 := _snap((LANE_RETURN_Y - node.size.y / S / 2.0) * S)
	var x0 := node.position.x
	_depart_tween.tween_method(_set_y.bind(node), y0, y1, TURN_SECONDS)
	_depart_tween.tween_callback(_flip_leaving).set_delay(TURN_SECONDS * 0.5)
	_depart_tween.tween_method(_set_x.bind(node), x0, -node.size.x - 8.0, RETURN_SECONDS) \
		.set_delay(TURN_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_depart_tween.tween_callback(_finish_departure).set_delay(TURN_SECONDS + RETURN_SECONDS)


func _flip_leaving() -> void:
	leaving_flipped = true
	if leaving_vehicle is TextureRect:
		(leaving_vehicle as TextureRect).flip_h = true


func _finish_departure() -> void:
	_kill(_depart_tween)
	if leaving_vehicle != null:
		leaving_vehicle.queue_free()
		leaving_vehicle = null
	pass_active = false
	set_barrier_frame(0)


func _kill(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()


## Yeni gün / yeniden başlatma: animasyonlar durur, araçlar ve kuyruk temizlenir, bariyer kapanır.
func reset() -> void:
	_kill(_arrive_tween)
	_finish_departure()
	if current_vehicle != null:
		current_vehicle.queue_free()
		current_vehicle = null
	current_type = ""
	_clear_queue()


## Gün bitti (17:00): durma noktasındaki araç ve bekleyen kuyruk kalkar; çıkış animasyonu sürüyorsa bitmesine izin verilir.
func clear_vehicles() -> void:
	_kill(_arrive_tween)
	if current_vehicle != null:
		current_vehicle.queue_free()
		current_vehicle = null
	current_type = ""
	_clear_queue()


## Testler için: devam eden animasyonları verilen süre kadar ilerletir.
func step_all(seconds: float) -> void:
	for tw in [_arrive_tween, _depart_tween]:
		if tw != null and tw.is_valid():
			tw.custom_step(seconds)
