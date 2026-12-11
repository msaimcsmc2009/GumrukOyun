class_name DocumentDesk
extends Control
## Belge katmanı: belge tepsisi (kapalı kartlar, sıralı) ile İşlem Alanı (açık kartlar, serbest yerleşim)
## arasındaki sürükle-bırak mantığı. Koordinatlar bu katmana (WorkArea'nın sol-üstüne) görelidir.
## Kartı açıp kapatmak (set_open) ve tepsiye dizmek burada; alan hedeflerinin kaydı WorkArea'dadır
## (card_opened / card_closed sinyalleri).

signal card_opened(card: DocumentCard)
signal card_closed(card: DocumentCard)

const SLOT_GAP := 18.0
const COUNTER_BOTTOM_PAD := 64.0                   # cihaz şeridi yüksekliği (tezgâhın en altı)
const SLIDE_SECONDS := 0.35
const SLIDE_STAGGER := 0.12
const DROP_SETTLE_SECONDS := 0.16                  # bırakılan açık belgenin alan içine yumuşakça oturma süresi
const EDGE_GIVE := 0.35                            # sürüklerken alan dışına taşma payı (lastik etkisi; 0 = sert duvar)
const OPEN_GRAB_MAX_X := 110.0                     # masada açılınca fare belgenin sol kısmını tutar: belge masaya doğru uzanır

var emerge_y := 520.0                              # ledge'in alt çizgisi: belgeler buradan (yuvadan) çıkıp tezgâha kayar
var tray_rect := Rect2(0, 520, 608, 240)           # tezgâh bölgesi (bırakınca kapanır)
var desk_zone := Rect2(608, 0, 1312, 640)          # büyük masa = İşlem Alanı bölgesi (bırakınca açılır)
var docs_rect := Rect2(630, 24, 1030, 600)         # açık kartların tamamen içinde kalacağı alan

var cards: Array[DocumentCard] = []               # kayıtlı tüm kartlar (tepsi sırası)
var _drag_card: DocumentCard
var _grab_offset := Vector2.ZERO
var _tweens: Dictionary = {}                      # kart -> Tween


func _init() -> void:
	name = "Documents"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func add_card(card: DocumentCard) -> void:
	cards.append(card)
	add_child(card)
	card.visible = false
	card.grabbed.connect(_on_grabbed)
	card.dragged.connect(_on_dragged)
	card.dropped.connect(_on_dropped)


# ---------------------------------------------------------------- Sorgular

func tray_cards() -> Array[DocumentCard]:
	var out: Array[DocumentCard] = []
	for c in cards:
		if c.visible and not c.is_open:
			out.append(c)
	return out


func open_cards() -> Array[DocumentCard]:
	var out: Array[DocumentCard] = []
	for c in cards:
		if c.visible and c.is_open:
			out.append(c)
	return out


func present_count() -> int:
	var n := 0
	for c in cards:
		if c.visible:
			n += 1
	return n


# ---------------------------------------------------------------- Tepsiye gelme / temizleme

## Kartları tezgâha getirir: yuvadan (tezgâh kenarının altından) çıkıp yerine kayarak, sırayla. Zaten görünür olanlar yerinde kalır.
func present(list: Array, animate: bool = true) -> void:
	var i := 0
	for c in list:
		var card := c as DocumentCard
		if card.visible:
			continue
		if i == 0:
			Sfx.play("paper")
		card.visible = true
		card.set_open(false)
		var slot := _slot_position(card)
		if animate:
			card.position = Vector2(slot.x, emerge_y - card.size.y)  # yuvanın arkasında gizli başlar
			_slide(card, slot, i * SLIDE_STAGGER)
		else:
			card.position = slot
		i += 1
	layout_tray(animate)


## Tüm kartları gizler ve kapatır (karar sonrası / yeni araç).
func dismiss_all() -> void:
	_drag_card = null
	for c in cards:
		_kill_tween(c)
		if c.is_open:
			c.set_open(false)
			card_closed.emit(c)
		c.visible = false


## Tepsideki kartları sırayla dizer.
func layout_tray(animate: bool = true) -> void:
	for card in tray_cards():
		if card == _drag_card:
			continue
		var slot := _slot_position(card)
		if animate and card.position != slot:
			_slide(card, slot, 0.0)
		else:
			_kill_tween(card)
			card.position = slot


func _slot_position(card: DocumentCard) -> Vector2:
	var idx := 0
	for c in tray_cards():
		if c == card:
			break
		if c != _drag_card:
			idx += 1
	# Tezgâh: kapalı nesneler tek sırada, soldan sağa; sığmazsa hafifçe üst üste biner. Döndürme yok; yalnız 6 px dikey ofset
	# (tek/çift sıra) nesnelerin üst üste bindiğini belli eder. En alt COUNTER_BOTTOM_PAD cihaz şeridine ayrılır.
	var list: Array[DocumentCard] = []
	for c in tray_cards():
		if c != _drag_card or c == card:
			list.append(c)
	var n := maxi(list.size(), 1)
	var mean_w := 0.0
	for c in list:
		mean_w += c.size.x
	mean_w /= n
	var usable := tray_rect.size.x - 24.0 - card.size.x
	var step := minf(mean_w + 6.0, usable / float(n - 1)) if n > 1 else 0.0
	var x := tray_rect.position.x + 12.0 + idx * step
	var y := tray_rect.position.y + 20.0 + (idx % 2) * 6.0
	return Vector2(x, y)


func _slide(card: DocumentCard, target: Vector2, delay: float, seconds: float = SLIDE_SECONDS) -> void:
	_kill_tween(card)
	var tw := create_tween()
	tw.tween_property(card, "position", target, seconds).set_delay(delay) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tweens[card] = tw


func _kill_tween(card: DocumentCard) -> void:
	if _tweens.has(card):
		var tw: Tween = _tweens[card]
		if tw != null and tw.is_valid():
			tw.kill()
		_tweens.erase(card)


# ---------------------------------------------------------------- Açma / kapama

## Kartı İşlem Alanı'na koyar. pos verilmezse önceki açık kartların biraz yanına/altına basamaklı yerleşir.
func move_to_desk(card: DocumentCard, pos: Variant = null) -> void:
	_kill_tween(card)
	var was_open := card.is_open
	if not was_open:
		card.set_open(true)
	if pos == null:
		var n := maxi(0, open_cards().size() - 1)
		pos = docs_rect.position + Vector2(10 + (n % 2) * 470 + (n / 2) * 30, 10 + (n / 2) * 150 + (n % 2) * 30)
	card.position = _clamp_to_docs(card, pos)
	move_child(card, get_child_count() - 1)
	if not was_open:
		card_opened.emit(card)
		layout_tray(true)


## Kartı tepsiye geri koyar.
func move_to_tray(card: DocumentCard) -> void:
	var was_open := card.is_open
	if was_open:
		card.set_open(false)
		card_closed.emit(card)
	layout_tray(true)


## Tüm görünür kartları İşlem Alanı'na açar (yardımcı; testler ve kısayol için).
func open_all() -> void:
	for card in cards:
		if card.visible and not card.is_open:
			move_to_desk(card)


func _clamp_to_docs(card: DocumentCard, pos: Vector2) -> Vector2:
	var max_x := maxf(docs_rect.position.x, docs_rect.end.x - card.size.x)
	var max_y := maxf(docs_rect.position.y, docs_rect.end.y - card.size.y)
	return Vector2(clampf(pos.x, docs_rect.position.x, max_x), clampf(pos.y, docs_rect.position.y, max_y))


## Sürüklerken: alan içinde fareyi birebir izler, dışında direnerek (EDGE_GIVE oranında) izler. Sert duvar yok,
## böylece tezgâh->masa geçişinde belge takılmaz; bırakınca end_drag alan içine kaydırır.
func _soft_clamp(card: DocumentCard, pos: Vector2) -> Vector2:
	var c := _clamp_to_docs(card, pos)
	return c + (pos - c) * EDGE_GIVE


# ---------------------------------------------------------------- Sürükleme

## Yarım kalmış sürüklemeyi bırakır (duraklatma): kart olduğu yerde kalır, yerleşim düzelir.
func cancel_drag() -> void:
	if _drag_card == null:
		return
	var card := _drag_card
	card.cancel_drag()
	end_drag(card)


## Fare kartı tuttu (mouse_global: ekran koordinatı). Kart öne gelir.
func begin_drag(card: DocumentCard, mouse_global: Vector2) -> void:
	_kill_tween(card)
	_drag_card = card
	_grab_offset = mouse_global - card.global_position
	move_child(card, get_child_count() - 1)


## Fare sürüklenirken: kart fareyi izler; fare hangi bölgedeyse kart ona göre açılır/kapanır.
func drag_to(card: DocumentCard, mouse_global: Vector2) -> void:
	if _drag_card != card:
		return
	var local_mouse := mouse_global - global_position
	var want_open := card.is_open
	if desk_zone.has_point(local_mouse):
		want_open = true
	elif tray_rect.has_point(local_mouse):
		want_open = false
	if want_open != card.is_open:
		var old_size := card.size
		card.set_open(want_open)
		var gx := _grab_offset.x * card.size.x / maxf(old_size.x, 1.0)
		if want_open:
			gx = minf(gx, OPEN_GRAB_MAX_X)
		_grab_offset = Vector2(gx, minf(_grab_offset.y, card.size.y - 6.0))
		if want_open:
			card_opened.emit(card)
		else:
			card_closed.emit(card)
		layout_tray(true)
	var pos := local_mouse - _grab_offset
	card.position = _soft_clamp(card, pos) if card.is_open else pos


## Fare bırakıldı: açık kart alan içine oturur, kapalı kart tepsideki yerine döner.
func end_drag(card: DocumentCard) -> void:
	if _drag_card != card:
		return
	_drag_card = null
	Sfx.play("paper")
	if card.is_open:
		var target := _clamp_to_docs(card, card.position)
		if target.distance_to(card.position) > 0.5:
			_slide(card, target, 0.0, DROP_SETTLE_SECONDS)
		else:
			card.position = target
	layout_tray(true)


func _on_grabbed(card: DocumentCard, mouse_global: Vector2) -> void:
	begin_drag(card, mouse_global)


func _on_dragged(card: DocumentCard, mouse_global: Vector2) -> void:
	drag_to(card, mouse_global)


func _on_dropped(card: DocumentCard) -> void:
	end_drag(card)
