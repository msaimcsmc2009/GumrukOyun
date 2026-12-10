extends RefCounted
## Araç sprite'ları (yandan görünüş, sağa bakar). Tek ışık yönü: sol-üst. Her araç 3-4 ton + siyah dış hat.
## Boyutlar mantıksal piksel; oyunda ×4 gösterilir. Alt kenar tekerlek altı = zemin.

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")

const CAR_SIZE := Vector2i(64, 28)
const TRUCK_SIZE := Vector2i(84, 35)
const TRAILER_SIZE := Vector2i(150, 40)


static func generate() -> void:
	D.save(_car(), "vehicle/car")
	D.save(_truck(), "vehicle/truck")
	D.save(_trailer_truck(), "vehicle/trailer_truck")


## Tekerlek: kaporta içinde çamurluk boşluğu (siyah), lastik, jant.
static func _wheel(img: Image, cx: int, cy: int) -> void:
	for y in range(cy - 7, cy + 1):
		for x in range(cx - 7, cx + 8):
			var dx := x + 0.5 - cx
			var dy := y + 0.5 - cy
			if dx * dx + dy * dy <= 6.6 * 6.6 and img.get_pixel(x, y).a > 0.0:
				D.px(img, x, y, Pal.BLACK)
	D.disc(img, cx, cy, 5.0, Pal.SLATE_DARK)
	D.disc(img, cx, cy, 3.0, Pal.GRAY)
	D.disc(img, cx, cy, 1.4, Pal.SLATE)


static func _window_poly(img: Image, x0: int, x1: int, y0: int, y1: int) -> void:
	D.rect(img, x0, y0, x1 - x0, y1 - y0, Pal.GRAY_LIGHT)
	# cam parlaması: sol-üstten çapraz iki çizgi
	for y in range(y0, y1):
		for x in range(x0, x1):
			if (x + y) % 6 == 0:
				D.px(img, x, y, Pal.WHITE)


static func _car() -> Image:
	var img := D.new_img(CAR_SIZE.x, CAR_SIZE.y)
	var hi := Pal.BLUE
	var base := Pal.BLUE_DARK
	var shade := Pal.NAVY
	# kabin (yamuk)
	for y in range(3, 12):
		var t := (y - 3) / 8.0
		var l := int(round(22.0 - 6.0 * t))
		var r := int(round(44.0 + 9.0 * t))
		D.hline(img, l, y, r - l, base)
	D.hline(img, 22, 3, 22, hi)
	D.hline(img, 21, 4, 24, hi)
	# gövde
	D.rect(img, 2, 11, 60, 11, base)
	D.hline(img, 3, 11, 58, hi)
	D.hline(img, 2, 12, 60, hi)
	D.hline(img, 2, 21, 60, shade)
	D.round_corners(img, 2, 11, 60, 11)
	# camlar (orta direk x 32..34)
	for y in range(5, 11):
		var t := (y - 3) / 8.0
		var l := int(round(22.0 - 6.0 * t)) + 3
		var r := int(round(44.0 + 9.0 * t)) - 3
		for x in range(l, r):
			if x >= 32 and x < 35:
				continue
			D.px(img, x, y, Pal.GRAY_LIGHT)
			if (x + y) % 6 == 0:
				D.px(img, x, y, Pal.WHITE)
	# kapı çizgisi, kol
	D.vline(img, 33, 13, 7, shade)
	D.hline(img, 36, 14, 3, Pal.GRAY_LIGHT)
	D.vline(img, 20, 13, 7, shade)
	# tamponlar, farlar
	D.rect(img, 60, 17, 3, 4, Pal.GRAY)
	D.rect(img, 1, 17, 3, 4, Pal.GRAY)
	D.rect(img, 58, 13, 4, 3, Pal.YELLOW)
	D.rect(img, 2, 13, 3, 3, Pal.RED)
	_wheel(img, 14, 22)
	_wheel(img, 49, 22)
	D.outline(img, Pal.BLACK)
	return img


static func _truck() -> Image:
	var img := D.new_img(TRUCK_SIZE.x, TRUCK_SIZE.y)
	# şasi
	D.rect(img, 2, 25, 80, 3, Pal.SLATE_DARK)
	# kasa (tahta paneller)
	D.rect(img, 2, 3, 54, 22, Pal.TAN)
	D.hline(img, 2, 3, 54, Pal.CREAM)
	D.hline(img, 2, 4, 54, Pal.CREAM)
	D.hline(img, 2, 24, 54, Pal.BROWN_LIGHT)
	for k in range(0, 10):
		D.vline(img, 2 + k * 6, 5, 19, Pal.BROWN_LIGHT)
	D.rect(img, 2, 15, 54, 2, Pal.ORANGE_BROWN)
	D.vline(img, 2, 3, 22, Pal.BROWN_LIGHT)
	D.vline(img, 55, 3, 22, Pal.BROWN_LIGHT)
	# egzoz
	D.rect(img, 58, 3, 2, 8, Pal.GRAY)
	D.vline(img, 58, 3, 8, Pal.GRAY_LIGHT)
	# kabin + kaput
	D.rect(img, 57, 10, 16, 16, Pal.ORANGE)
	D.hline(img, 57, 10, 16, Pal.AMBER)
	D.hline(img, 57, 11, 16, Pal.AMBER)
	D.rect(img, 73, 17, 10, 9, Pal.ORANGE)
	D.hline(img, 73, 17, 10, Pal.AMBER)
	D.hline(img, 57, 25, 26, Pal.BRICK)
	D.round_corners(img, 57, 10, 16, 16)
	# cam (ön camın üst-sağı eğik)
	for y in range(12, 19):
		var r := 72 - maxi(0, y - 12) * 0
		var l := 62
		var rr := 71 - (1 if y == 12 else 0)
		D.hline(img, l, y, rr - l, Pal.GRAY_LIGHT)
		for x in range(l, rr):
			if (x + y) % 6 == 0:
				D.px(img, x, y, Pal.WHITE)
	D.vline(img, 60, 12, 12, Pal.BRICK)
	D.hline(img, 78, 19, 3, Pal.BRICK)
	# ışık, tampon
	D.rect(img, 80, 19, 3, 3, Pal.YELLOW)
	D.rect(img, 80, 23, 3, 3, Pal.GRAY)
	D.rect(img, 1, 21, 2, 3, Pal.RED)
	_wheel(img, 13, 29)
	_wheel(img, 25, 29)
	_wheel(img, 70, 29)
	D.outline(img, Pal.BLACK)
	return img


static func _trailer_truck() -> Image:
	var img := D.new_img(TRAILER_SIZE.x, TRAILER_SIZE.y)
	# şasi kirişi
	D.rect(img, 2, 29, 108, 3, Pal.SLATE_DARK)
	D.rect(img, 106, 29, 42, 3, Pal.SLATE_DARK)
	# konteyner (oluklu sac)
	D.rect(img, 2, 3, 106, 26, Pal.GRAY_LIGHT)
	for x in range(2, 108):
		if x % 4 == 0:
			D.vline(img, x, 3, 26, Pal.GRAY)
		elif x % 4 == 1:
			D.vline(img, x, 3, 26, Pal.WHITE)
	D.hline(img, 2, 3, 106, Pal.WHITE)
	D.hline(img, 2, 28, 106, Pal.SLATE)
	# mor bant
	D.rect(img, 2, 12, 106, 8, Pal.PURPLE)
	D.hline(img, 2, 12, 106, Pal.MAGENTA)
	D.hline(img, 2, 19, 106, Pal.BROWN_DARK)
	# arka kapı kilit çubukları
	D.rect(img, 2, 3, 3, 26, Pal.SLATE)
	D.vline(img, 3, 5, 22, Pal.GRAY)
	# destek ayağı + bağlantı
	D.rect(img, 82, 32, 2, 7, Pal.GRAY)
	D.rect(img, 100, 32, 12, 2, Pal.SLATE)
	D.rect(img, 108, 15, 4, 16, Pal.SLATE_DARK)
	# egzoz
	D.rect(img, 113, 1, 2, 8, Pal.GRAY)
	D.vline(img, 113, 1, 8, Pal.GRAY_LIGHT)
	# kabin
	D.rect(img, 112, 7, 24, 24, Pal.RED_DARK)
	D.hline(img, 112, 7, 24, Pal.RED)
	D.hline(img, 112, 8, 24, Pal.RED)
	D.vline(img, 112, 9, 22, Pal.RED)
	D.hline(img, 112, 30, 24, Pal.BROWN)
	D.round_corners(img, 112, 7, 24, 24)
	# kaput
	D.rect(img, 136, 17, 12, 14, Pal.RED_DARK)
	D.hline(img, 136, 17, 12, Pal.RED)
	D.hline(img, 136, 30, 12, Pal.BROWN)
	# camlar
	for y in range(10, 20):
		var l := 124
		var r := 135 - (1 if y == 10 else 0)
		D.hline(img, l, y, r - l, Pal.GRAY_LIGHT)
		for x in range(l, r):
			if (x + y) % 6 == 0:
				D.px(img, x, y, Pal.WHITE)
	D.vline(img, 120, 10, 20, Pal.BROWN)
	D.hline(img, 115, 21, 4, Pal.RED)
	# yakıt deposu
	D.rect(img, 114, 27, 12, 5, Pal.GRAY)
	D.hline(img, 114, 27, 12, Pal.GRAY_LIGHT)
	# ışık, tampon
	D.rect(img, 146, 20, 3, 3, Pal.YELLOW)
	D.rect(img, 146, 26, 3, 5, Pal.GRAY)
	D.rect(img, 1, 30, 3, 3, Pal.RED)
	_wheel(img, 14, 34)
	_wheel(img, 26, 34)
	_wheel(img, 38, 34)
	_wheel(img, 125, 34)
	_wheel(img, 139, 34)
	D.outline(img, Pal.BLACK)
	return img
