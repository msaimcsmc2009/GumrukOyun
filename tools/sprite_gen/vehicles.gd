extends RefCounted
## Araç sprite'ları (yandan görünüş, sağa bakar). Tek ışık yönü: sol-üst, 3-4 ton + siyah dış hat.
##  - vehicle/*          : kulübe penceresindeki YAKIN PLAN (kabin/kapı/cam bölgesi büyük; sprite pencereden geniştir,
##                         ekranda ×4; tür, kapı/kabin/teker biçimiyle ayırt edilir). Sürücü yok, cam karanlık + yansıma.
##  - yard/*_mid, *_far  : gümrük sahasındaki (cam arkası) küçük araçlar: _mid = bariyerden geçen, _far = bekleyen kuyruk.

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")

const CAR_SIZE := Vector2i(200, 84)
const TRUCK_SIZE := Vector2i(236, 100)
const TRAILER_SIZE := Vector2i(270, 100)


static func generate() -> void:
	D.save(_car(), "vehicle/car")
	D.save(_truck(), "vehicle/truck")
	D.save(_trailer_truck(), "vehicle/trailer_truck")
	D.save(_mini_car(30, 14, 2.6), "yard/car_mid")
	D.save(_mini_truck(44, 18, 3.0), "yard/truck_mid")
	D.save(_mini_trailer(76, 20, 3.0), "yard/trailer_truck_mid")
	D.save(_mini_car(20, 10, 1.8), "yard/car_far")
	D.save(_mini_truck(30, 13, 2.2), "yard/truck_far")
	D.save(_mini_trailer(52, 14, 2.2), "yard/trailer_truck_far")


# ---------------------------------------------------------------- Yakın plan parçaları

## Büyük tekerlek: çamurluk boşluğu, lastik, jant, yarım piksel jant ışığı, vida noktaları.
static func _big_wheel(img: Image, cx: int, cy: int, r: int) -> void:
	for y in range(cy - r - 5, cy + 1):
		for x in range(cx - r - 5, cx + r + 6):
			var dx := x + 0.5 - cx
			var dy := y + 0.5 - cy
			if dx * dx + dy * dy <= (r + 3.6) * (r + 3.6) and x >= 0 and y >= 0 and x < img.get_width() \
					and img.get_pixel(x, y).a > 0.0:
				D.px(img, x, y, Pal.BLACK)
	D.disc(img, cx, cy, r, Pal.SLATE_DARK)
	D.disc(img, cx, cy, r * 0.62, Pal.GRAY)
	D.disc(img, cx, cy, r * 0.48, Pal.SLATE)
	D.disc(img, cx, cy, r * 0.22, Pal.GRAY_LIGHT)
	# jant ışığı (sol-üst) ve vidalar
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		D.px(img, cx + int(round(cos(a) * r * 0.36)), cy + int(round(sin(a) * r * 0.36)), Pal.SLATE_DARK)
	for k in 6:
		D.px(img, cx - int(r * 0.5) + k, cy - int(r * 0.5) + (6 - k) / 2, Pal.WHITE if k < 2 else Pal.GRAY_LIGHT)


## Karanlık yansımalı cam: koyu zemin, çapraz yansıma şeritleri. Sürücü yok.
static func _glass(img: Image, x0: int, x1: int, y0: int, y1: int) -> void:
	for y in range(y0, y1):
		for x in range(x0, x1):
			var v := (x + y * 2) % 16
			var ci := Pal.NAVY
			if v < 3:
				ci = Pal.SLATE_DARK
			elif v == 3:
				ci = Pal.SLATE
			elif y < y0 + 2:
				ci = Pal.SLATE_DARK
			D.px(img, x, y, ci)


static func _car() -> Image:
	var img := D.new_img(CAR_SIZE.x, CAR_SIZE.y)
	var hi := Pal.BLUE
	var base := Pal.BLUE_DARK
	var shade := Pal.NAVY
	# kabin: yamuk, ön direk daha yatık
	for y in range(8, 39):
		var t := (y - 8) / 30.0
		var l := int(round(66.0 - 32.0 * t))
		var r := int(round(132.0 + 36.0 * t))
		D.hline(img, l, y, r - l, base)
	D.hline(img, 66, 8, 66, hi)
	D.hline(img, 62, 9, 72, hi)
	# gövde
	D.rect(img, 4, 38, 192, 31, base)
	D.rect(img, 4, 38, 192, 3, hi)
	D.hline(img, 4, 48, 192, hi)
	D.rect(img, 4, 63, 192, 6, shade)
	D.round_corners(img, 4, 38, 192, 31)
	# camlar: orta direk (B) x 94..101
	for y in range(13, 37):
		var t := (y - 8) / 30.0
		var l := int(round(66.0 - 32.0 * t)) + 6
		var r := int(round(132.0 + 36.0 * t)) - 6
		_glass(img, l, r, y, y + 1)
	D.rect(img, 94, 13, 7, 24, base)
	D.vline(img, 94, 13, 24, hi)
	# kapı çizgileri, kollar, ayna, yakıt kapağı
	D.vline(img, 60, 41, 23, shade)
	D.vline(img, 94, 41, 23, shade)
	D.vline(img, 150, 41, 23, shade)
	D.rect(img, 104, 50, 10, 3, Pal.GRAY_LIGHT)
	D.hline(img, 104, 53, 10, Pal.SLATE)
	D.rect(img, 66, 50, 10, 3, Pal.GRAY_LIGHT)
	D.hline(img, 66, 53, 10, Pal.SLATE)
	D.rect(img, 150, 32, 12, 8, base)
	D.rect(img, 152, 33, 9, 5, Pal.SLATE)
	D.hline(img, 150, 32, 12, hi)
	# ışıklar, tamponlar
	D.rect(img, 188, 42, 9, 8, Pal.YELLOW)
	D.rect(img, 188, 42, 9, 2, Pal.WHITE)
	D.rect(img, 3, 42, 5, 8, Pal.RED)
	D.rect(img, 191, 56, 7, 8, Pal.GRAY)
	D.rect(img, 2, 56, 7, 8, Pal.GRAY)
	_big_wheel(img, 38, 66, 15)
	_big_wheel(img, 160, 66, 15)
	D.outline(img, Pal.BLACK)
	return img


static func _truck() -> Image:
	var img := D.new_img(TRUCK_SIZE.x, TRUCK_SIZE.y)
	# şasi
	D.rect(img, 1, 66, 232, 6, Pal.SLATE_DARK)
	# kasa (tahta paneller)
	D.rect(img, 1, 8, 118, 58, Pal.TAN)
	D.rect(img, 1, 8, 118, 4, Pal.CREAM)
	D.rect(img, 1, 62, 118, 4, Pal.BROWN_LIGHT)
	for k in range(0, 15):
		D.vline(img, 1 + k * 8, 12, 50, Pal.BROWN_LIGHT)
	D.rect(img, 1, 34, 118, 4, Pal.ORANGE_BROWN)
	D.vline(img, 1, 8, 58, Pal.BROWN_LIGHT)
	D.vline(img, 118, 8, 58, Pal.BROWN_LIGHT)
	# yakıt deposu
	D.rect(img, 70, 72, 40, 12, Pal.GRAY)
	D.hline(img, 70, 72, 40, Pal.GRAY_LIGHT)
	D.hline(img, 70, 83, 40, Pal.SLATE)
	# kabin + kaput
	D.rect(img, 122, 18, 82, 52, Pal.ORANGE)
	D.rect(img, 122, 18, 82, 4, Pal.AMBER)
	D.rect(img, 204, 40, 28, 30, Pal.ORANGE)
	D.rect(img, 204, 40, 28, 3, Pal.AMBER)
	D.rect(img, 122, 64, 110, 6, Pal.BRICK)
	D.round_corners(img, 122, 18, 82, 52)
	# kapı camı (ön direk eğik)
	for y in range(25, 49):
		var l := 134
		var r := 192 + (y - 25) / 4
		_glass(img, l, r, y, y + 1)
	D.vline(img, 130, 24, 40, Pal.BRICK)
	D.vline(img, 200, 24, 40, Pal.BRICK)
	D.rect(img, 134, 54, 9, 3, Pal.GRAY_LIGHT)
	D.hline(img, 134, 57, 9, Pal.SLATE)
	# ayna
	D.rect(img, 196, 26, 8, 16, Pal.SLATE_DARK)
	D.rect(img, 197, 27, 6, 13, Pal.SLATE)
	# basamaklar
	D.rect(img, 132, 72, 28, 3, Pal.GRAY)
	D.rect(img, 132, 82, 28, 3, Pal.GRAY)
	D.rect(img, 132, 72, 3, 13, Pal.SLATE_DARK)
	D.rect(img, 157, 72, 3, 13, Pal.SLATE_DARK)
	# ışık, tampon
	D.rect(img, 224, 50, 8, 8, Pal.YELLOW)
	D.rect(img, 224, 50, 8, 2, Pal.WHITE)
	D.rect(img, 220, 62, 12, 8, Pal.GRAY)
	D.rect(img, 1, 54, 3, 8, Pal.RED)
	_big_wheel(img, 40, 80, 17)
	_big_wheel(img, 78, 80, 17)
	_big_wheel(img, 206, 80, 17)
	D.outline(img, Pal.BLACK)
	return img


static func _trailer_truck() -> Image:
	var img := D.new_img(TRAILER_SIZE.x, TRAILER_SIZE.y)
	# şasi
	D.rect(img, 1, 66, 266, 6, Pal.SLATE_DARK)
	# konteyner (oluklu sac)
	D.rect(img, 1, 6, 150, 60, Pal.GRAY_LIGHT)
	for x in range(1, 151):
		if x % 4 == 0:
			D.vline(img, x, 6, 60, Pal.GRAY)
		elif x % 4 == 1:
			D.vline(img, x, 6, 60, Pal.WHITE)
	D.rect(img, 1, 6, 150, 3, Pal.WHITE)
	D.rect(img, 1, 62, 150, 4, Pal.SLATE)
	D.rect(img, 1, 28, 150, 16, Pal.PURPLE)
	D.hline(img, 1, 28, 150, Pal.MAGENTA)
	D.hline(img, 1, 29, 150, Pal.MAGENTA)
	D.hline(img, 1, 43, 150, Pal.BROWN_DARK)
	# bağlantı plakası
	D.rect(img, 146, 60, 28, 8, Pal.SLATE_DARK)
	# egzoz
	D.rect(img, 150, 0, 4, 62, Pal.GRAY)
	D.vline(img, 150, 0, 62, Pal.GRAY_LIGHT)
	# yakıt deposu
	D.rect(img, 170, 74, 44, 14, Pal.GRAY)
	D.hline(img, 170, 74, 44, Pal.GRAY_LIGHT)
	D.hline(img, 170, 87, 44, Pal.SLATE)
	# kabin (yatak bölümü yüksek) + kaput
	D.rect(img, 156, 6, 80, 64, Pal.RED_DARK)
	D.rect(img, 156, 6, 80, 4, Pal.RED)
	D.rect(img, 156, 6, 3, 60, Pal.RED)
	D.rect(img, 236, 38, 32, 32, Pal.RED_DARK)
	D.rect(img, 236, 38, 32, 3, Pal.RED)
	D.rect(img, 156, 64, 112, 6, Pal.BROWN)
	D.round_corners(img, 156, 6, 80, 64)
	# yatak camı (küçük) + kapı camı
	_glass(img, 164, 186, 22, 38)
	for y in range(18, 46):
		_glass(img, 192, 232 + (y - 18) / 6, y, y + 1)
	D.vline(img, 189, 16, 48, Pal.BROWN)
	D.vline(img, 234, 16, 48, Pal.BROWN)
	D.rect(img, 194, 52, 10, 3, Pal.GRAY_LIGHT)
	D.hline(img, 194, 55, 10, Pal.SLATE)
	# ayna
	D.rect(img, 238, 16, 9, 20, Pal.SLATE_DARK)
	D.rect(img, 239, 17, 7, 17, Pal.SLATE)
	# basamaklar
	D.rect(img, 196, 72, 24, 3, Pal.GRAY)
	D.rect(img, 196, 82, 24, 3, Pal.GRAY)
	D.rect(img, 196, 72, 3, 13, Pal.SLATE_DARK)
	D.rect(img, 217, 72, 3, 13, Pal.SLATE_DARK)
	# ışık, tampon
	D.rect(img, 260, 46, 8, 8, Pal.YELLOW)
	D.rect(img, 260, 46, 8, 2, Pal.WHITE)
	D.rect(img, 256, 62, 12, 8, Pal.GRAY)
	_big_wheel(img, 40, 80, 17)
	_big_wheel(img, 78, 80, 17)
	_big_wheel(img, 184, 80, 17)
	_big_wheel(img, 248, 80, 17)
	D.outline(img, Pal.BLACK)
	return img


# ---------------------------------------------------------------- Saha (uzak) araçları

static func _mini_wheel(img: Image, cx: float, cy: float, r: float) -> void:
	D.disc(img, cx, cy, r, Pal.SLATE_DARK)
	if r >= 2.2:
		D.disc(img, cx, cy, r * 0.5, Pal.GRAY)


static func _mini_car(w: int, h: int, r: float) -> Image:
	var img := D.new_img(w, h)
	var cy := h - 1 - r
	var body_top := int(cy - r * 1.1)
	D.rect(img, 1, body_top, w - 2, int(h - 1 - body_top - r * 0.6), Pal.BLUE_DARK)
	D.hline(img, 1, body_top, w - 2, Pal.BLUE)
	D.round_corners(img, 1, body_top, w - 2, int(h - 1 - body_top - r * 0.6))
	for y in range(1, body_top):
		var inset := int(round((body_top - y) * 0.6))
		D.hline(img, int(w * 0.28) + inset, y, int(w * 0.46) - inset * 2 + int(w * 0.1), Pal.BLUE_DARK)
		if y > 1:
			D.hline(img, int(w * 0.28) + inset + 1, y, int(w * 0.46) - inset * 2 + int(w * 0.1) - 2, Pal.NAVY)
	D.hline(img, int(w * 0.28) + 1, 1, int(w * 0.46), Pal.BLUE)
	D.px(img, w - 2, body_top + 1, Pal.YELLOW)
	D.px(img, 1, body_top + 1, Pal.RED)
	_mini_wheel(img, w * 0.24, cy, r)
	_mini_wheel(img, w * 0.76, cy, r)
	D.outline(img, Pal.BLACK)
	return img


static func _mini_truck(w: int, h: int, r: float) -> Image:
	var img := D.new_img(w, h)
	var cy := h - 1 - r
	var chassis_y := int(cy - r * 0.4)
	var box_w := int(w * 0.6)
	D.rect(img, 1, chassis_y, w - 2, 2, Pal.SLATE_DARK)
	D.rect(img, 1, 1, box_w, chassis_y - 1, Pal.TAN)
	D.hline(img, 1, 1, box_w, Pal.CREAM)
	D.hline(img, 1, chassis_y - 1, box_w, Pal.BROWN_LIGHT)
	for x in range(5, box_w, 5):
		D.vline(img, x, 2, chassis_y - 3, Pal.BROWN_LIGHT)
	var cab_x := box_w + 2
	D.rect(img, cab_x, int(h * 0.3), w - 1 - cab_x, chassis_y + 2 - int(h * 0.3), Pal.ORANGE)
	D.hline(img, cab_x, int(h * 0.3), w - 1 - cab_x, Pal.AMBER)
	D.rect(img, cab_x + 2, int(h * 0.3) + 2, int((w - cab_x) * 0.4), int(h * 0.2), Pal.NAVY)
	D.px(img, w - 2, chassis_y - 1, Pal.YELLOW)
	_mini_wheel(img, w * 0.18, cy, r)
	_mini_wheel(img, w * 0.36, cy, r)
	_mini_wheel(img, w * 0.84, cy, r)
	D.outline(img, Pal.BLACK)
	return img


static func _mini_trailer(w: int, h: int, r: float) -> Image:
	var img := D.new_img(w, h)
	var cy := h - 1 - r
	var chassis_y := int(cy - r * 0.4)
	var box_w := int(w * 0.72)
	D.rect(img, 1, chassis_y, w - 2, 2, Pal.SLATE_DARK)
	D.rect(img, 1, 1, box_w, chassis_y - 1, Pal.GRAY_LIGHT)
	for x in range(1, box_w, 3):
		D.vline(img, x, 2, chassis_y - 3, Pal.GRAY)
	D.hline(img, 1, 1, box_w, Pal.WHITE)
	D.rect(img, 1, int(h * 0.33), box_w, int(h * 0.2), Pal.PURPLE)
	var cab_x := box_w + 2
	D.rect(img, cab_x, int(h * 0.2), w - 1 - cab_x, chassis_y + 2 - int(h * 0.2), Pal.RED_DARK)
	D.hline(img, cab_x, int(h * 0.2), w - 1 - cab_x, Pal.RED)
	D.rect(img, cab_x + 2, int(h * 0.3), int((w - cab_x) * 0.4), int(h * 0.18), Pal.NAVY)
	D.px(img, w - 2, chassis_y - 1, Pal.YELLOW)
	_mini_wheel(img, w * 0.12, cy, r)
	_mini_wheel(img, w * 0.22, cy, r)
	_mini_wheel(img, w * 0.32, cy, r)
	_mini_wheel(img, w * 0.82, cy, r)
	_mini_wheel(img, w * 0.93, cy, r)
	D.outline(img, Pal.BLACK)
	return img
