extends RefCounted
## Kuşbakışı (üstten) gümrük sahası: yard_td/ground (480x80), booth, bariyer kareleri, şerit lambaları,
## ve kuşbakışı araçlar vehicle_td/* (SAĞA bakar). Aydınlık gün ışığı; ışık sol-üstten, gölge sağ-alt (1 px, yarı saydam siyah).
## Boyutlar mantıksal piksel (×4 gösterilir).
##
## YERLEŞİM SÖZLEŞMESİ (yard_td/ground koordinatları, mantıksal px):
##   GİRİŞ şeridi merkezi y = LANE_IN_Y (30), şerit satırları 23..37.  Araçlar soldan sağa.
##   DÖNÜŞ şeridi merkezi y = LANE_OUT_Y (54), şerit satırları 47..61.  Ret alan araçlar sola (flip_h).
##   Refüj (çim) y 38..46.
##   Kulübe: yard_td/booth sol-üst (BOOTH_POS) = (64, 4)  -> merkez x = 76, alt kenar y = 24 (şerit üstü).
##   Bariyer: yard_td/barrier_N sol-üst (BARRIER_POS) = (92, 18); direk merkezi x = 96, kol y 24..37'yi kaplar.
##   DUR çizgisi: x 90..91 (2 px), y 23..37.  "DUR" yazısı x 70..86 (araç yokken görünür).
##   Lambalar 4x4: kulübe ile bariyer arasında örn. (88, 19) civarı; yerleşim ajanı serbest.
##   Araç hizası: araç sprite sol-üst y = şerit merkezi - yükseklik/2 (car 25, truck 24, tır 24).

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")
const EnvArt := preload("res://tools/sprite_gen/env_art.gd")

const GROUND_W := 480
const GROUND_H := 80
const LANE_IN_Y := 30
const LANE_OUT_Y := 54
const LANE_HALF := 7  # şerit satırları merkez +-7
const BOOTH_POS := Vector2i(64, 4)
const BARRIER_POS := Vector2i(92, 18)
const STOP_LINE_X := 90
const BARRIER_ARM_LENS := [14, 9, 5, 3]


static func generate() -> void:
	D.save(_ground(), "yard_td/ground")
	D.save(_booth(), "yard_td/booth")
	for i in 4:
		D.save(_barrier(BARRIER_ARM_LENS[i]), "yard_td/barrier_%d" % i)
	D.save(_lamp(true), "yard_td/lamp_green")
	D.save(_lamp(false), "yard_td/lamp_red")
	D.save(_car(), "vehicle_td/car")
	D.save(_truck(), "vehicle_td/truck")
	D.save(_trailer(), "vehicle_td/trailer_truck")


# ---------------------------------------------------------------- Yardımcılar

static func _shade(img: Image, x: int, y: int, w: int, h: int) -> void:
	D.rect(img, x, y, w, h, Pal.BLACK, 0.3)


static func _grass(img: Image, x0: int, y0: int, w: int, h: int, seed_v: int) -> void:
	D.rect(img, x0, y0, w, h, Pal.GREEN)
	for yy in range(y0, y0 + h):
		for xx in range(x0, x0 + w):
			var r := D.hash2(xx, yy, seed_v, 14)
			if r == 0:
				D.px(img, xx, yy, Pal.GREEN_DARK)
			elif r == 1:
				D.px(img, xx, yy, Pal.GREEN_LIGHT)


static func _concrete(img: Image, x0: int, y0: int, w: int, h: int, seed_v: int) -> void:
	D.rect(img, x0, y0, w, h, Pal.CREAM)
	for yy in range(y0, y0 + h):
		for xx in range(x0, x0 + w):
			if D.hash2(xx, yy, seed_v, 11) == 0:
				D.px(img, xx, yy, Pal.TAN)
	# plaka derz çizgileri
	for xx in range(x0, x0 + w):
		if (xx - x0) % 24 == 23:
			D.vline(img, xx, y0, h, Pal.TAN)
	for yy in range(y0, y0 + h):
		if (yy - y0) % 20 == 19:
			D.hline(img, x0, yy, w, Pal.TAN)


static func _road(img: Image, x0: int, y0: int, w: int, h: int, seed_v: int) -> void:
	D.rect(img, x0, y0, w, h, Pal.GRAY)
	for yy in range(y0, y0 + h):
		for xx in range(x0, x0 + w):
			var r := D.hash2(xx, yy, seed_v, 26)
			if r == 0:
				D.px(img, xx, yy, Pal.SLATE)
			elif r == 1:
				D.px(img, xx, yy, Pal.GRAY_LIGHT)


static func _arrow(img: Image, x: int, y: int, right: bool) -> void:
	# 8 px gövde + 5 px uç (toplam 13)
	var sx := x if right else x + 5
	D.rect(img, sx, y - 1, 8, 3, Pal.WHITE)
	for k in 5:
		var hx := x + 8 + k if right else x + 4 - k
		D.vline(img, hx, y - 3 + k, 7 - 2 * k, Pal.WHITE)


static func _tree(img: Image, cx: int, cy: int, r: int) -> void:
	for yy in range(cy - r, cy + r + 4):
		for xx in range(cx - r, cx + r + 4):
			var dx := xx + 0.5 - (cx + 2)
			var dy := yy + 0.5 - (cy + 2)
			if dx * dx + dy * dy <= r * r:
				D.px(img, xx, yy, Pal.BLACK, 0.3)
	D.disc(img, cx, cy, r, Pal.GREEN_DARK)
	D.disc(img, cx - 1, cy - 1, r - 1.2, Pal.GREEN)
	D.disc(img, cx - 2, cy - 2, r * 0.4, Pal.GREEN_LIGHT)


static func _pot(img: Image, cx: int, cy: int) -> void:
	_shade(img, cx, cy + 1, 3, 3)
	D.disc(img, cx, cy, 2.4, Pal.BRICK)
	D.disc(img, cx, cy, 1.8, Pal.GREEN_DARK)
	D.px(img, cx - 1, cy - 1, Pal.GREEN_LIGHT)
	D.px(img, cx, cy, Pal.GREEN)


static func _roof(img: Image, x0: int, y0: int, w: int, h: int) -> void:
	D.rect(img, x0 + 2, y0 + h, w, 2, Pal.BLACK, 0.3)  # saçak gölgesi (alt-sağ)
	D.rect(img, x0 + w, y0 + 2, 2, h, Pal.BLACK, 0.3)
	D.rect(img, x0, y0, w, h, Pal.BROWN_DARK)
	var ridge := y0 + h / 2
	for yy in range(y0 + 1, y0 + h - 1):
		var upper := yy < ridge
		var base := Pal.ORANGE_BROWN if upper else Pal.BRICK
		D.hline(img, x0 + 1, yy, w - 2, base)
		if (yy - y0) % 3 == 0:
			D.hline(img, x0 + 1, yy, w - 2, Pal.BRICK if upper else Pal.RED_DARK)
	D.hline(img, x0 + 1, ridge, w - 2, Pal.TAN)
	D.hline(img, x0 + 1, y0 + 1, w - 2, Pal.TAN)
	# kiremit derzleri
	for yy in range(y0 + 1, y0 + h - 1):
		for xx in range(x0 + 1, x0 + w - 1):
			if (xx + (yy / 3) * 3) % 6 == 0 and (yy - y0) % 3 != 0:
				D.px(img, xx, yy, Pal.RED_DARK if yy >= ridge else Pal.BRICK)


static func _flag(img: Image, x: int, y: int) -> void:
	_shade(img, x + 2, y + 2, 4, 2)
	D.rect(img, x + 1, y - 1, 7, 4, Pal.RED)
	D.hline(img, x + 1, y - 1, 7, Pal.HOT_RED)
	D.px(img, x + 3, y, Pal.WHITE)
	D.px(img, x + 4, y + 1, Pal.WHITE)
	D.px(img, x + 3, y + 1, Pal.WHITE)
	D.px(img, x + 5, y, Pal.WHITE)
	D.px(img, x, y, Pal.WHITE)
	D.px(img, x, y + 1, Pal.GRAY)


static func _floodlight(img: Image, x: int, y: int) -> void:
	for k in 6:
		D.px(img, x + 2 + k, y + 2 + k / 2, Pal.BLACK, 0.3)
	D.disc(img, x, y, 2.0, Pal.SLATE_DARK)
	D.rect(img, x - 1, y - 1, 3, 3, Pal.SLATE)
	D.px(img, x - 1, y - 1, Pal.YELLOW)
	D.px(img, x, y - 1, Pal.YELLOW)
	D.px(img, x - 1, y, Pal.WHITE)


static func _fence(img: Image, x0: int, x1: int, y: int) -> void:
	D.rect(img, x0, y + 1, x1 - x0, 1, Pal.BLACK, 0.3)
	D.hline(img, x0, y, x1 - x0, Pal.GRAY_LIGHT)
	D.hline(img, x0, y + 2, x1 - x0, Pal.GRAY)
	for xx in range(x0, x1, 8):
		D.rect(img, xx, y - 1, 1, 4, Pal.SLATE_DARK)
		D.px(img, xx, y - 1, Pal.WHITE)
		D.px(img, xx + 1, y + 3, Pal.BLACK, 0.3)


# ---------------------------------------------------------------- Zemin

static func _ground() -> Image:
	var img := D.new_img(GROUND_W, GROUND_H)
	var in_y0 := LANE_IN_Y - LANE_HALF   # 23
	var in_y1 := LANE_IN_Y + LANE_HALF   # 37
	var out_y0 := LANE_OUT_Y - LANE_HALF  # 47
	var out_y1 := LANE_OUT_Y + LANE_HALF  # 61
	_concrete(img, 0, 0, GROUND_W, GROUND_H, 3)
	# sol bölge çim (kuyruk yolunun kenarları)
	_grass(img, 0, 0, 60, in_y0 - 1, 5)
	_grass(img, 0, out_y1 + 2, 60, GROUND_H - out_y1 - 2, 6)
	# yollar
	_road(img, 0, in_y0, GROUND_W, 15, 11)
	_road(img, 0, out_y0, GROUND_W, 15, 12)
	# refüj: açık kenar taşı + çim + ara sıra çiçek
	D.hline(img, 0, in_y1 + 1, GROUND_W, Pal.WHITE)
	_grass(img, 0, in_y1 + 2, GROUND_W, 7, 7)
	D.hline(img, 0, out_y0 - 1, GROUND_W, Pal.TAN)
	for i in 40:
		var fx := D.hash2(i, 1, 8, GROUND_W)
		var fy := in_y1 + 2 + D.hash2(i, 2, 9, 7)
		D.px(img, fx, fy, Pal.YELLOW if i % 2 == 0 else Pal.PINK)
	# yol kenar taşları (üst/alt)
	D.hline(img, 0, in_y0 - 1, GROUND_W, Pal.TAN)
	D.hline(img, 0, out_y1 + 1, GROUND_W, Pal.TAN)
	# şerit kenar çizgileri
	for yy in [in_y0, in_y1, out_y0, out_y1]:
		D.hline(img, 0, yy, GROUND_W, Pal.WHITE)
	# yön okları
	_arrow(img, 396, LANE_IN_Y, true)
	_arrow(img, 150, LANE_OUT_Y, false)
	_arrow(img, 330, LANE_OUT_Y, false)
	# DUR çizgisi + yazı, bariyer öncesi
	D.rect(img, STOP_LINE_X, in_y0, 2, 15, Pal.WHITE)
	EnvArt._text(img, "DUR", 70, LANE_IN_Y - 3, Pal.WHITE)
	# GÜMRÜK yazısı (yola boyalı, okunur)
	EnvArt._text(img, "GÜMRÜK", 248, LANE_IN_Y - 3, Pal.WHITE)
	# kuyruk çiti
	_fence(img, 0, 60, 3)
	_fence(img, 0, 60, GROUND_H - 4)
	# kulübe tabanı / yaya yolu
	D.rect(img, 62, 8, 30, in_y0 - 9, Pal.CREAM)
	D.hline(img, 62, 8, 30, Pal.TAN)
	D.vline(img, 62, 8, in_y0 - 9, Pal.TAN)
	# gümrük binaları (çatılar)
	_roof(img, 130, 0, 168, 17)
	_roof(img, 346, 0, 100, 14)
	D.rect(img, 160, 4, 10, 5, Pal.CYAN)   # çatı penceresi
	D.rect(img, 160, 4, 10, 1, Pal.WHITE)
	D.rect(img, 160, 4, 1, 5, Pal.WHITE)
	D.rect(img, 250, 3, 4, 4, Pal.SLATE_DARK)  # baca
	D.rect(img, 250, 3, 4, 1, Pal.GRAY_LIGHT)
	D.rect(img, 400, 3, 10, 5, Pal.CYAN)
	D.rect(img, 400, 3, 10, 1, Pal.WHITE)
	D.rect(img, 400, 3, 1, 5, Pal.WHITE)
	# saksılar
	for px_x in [140, 172, 204, 236, 268, 360, 392, 424]:
		_pot(img, px_x, 20)
	# bayraklar + projektörler
	_flag(img, 308, 12)
	_flag(img, 322, 12)
	_floodlight(img, 112, 13)
	_floodlight(img, 468, 13)
	_floodlight(img, 300, 72)
	# park alanı
	_road(img, 110, out_y1 + 2, 190, GROUND_H - out_y1 - 2, 13)
	for xx in range(112, 300, 14):
		D.vline(img, xx, out_y1 + 4, 14, Pal.WHITE)
	D.hline(img, 110, out_y1 + 3, 190, Pal.WHITE)
	_grass(img, 60, out_y1 + 2, 50, GROUND_H - out_y1 - 2, 15)
	_grass(img, 310, out_y1 + 2, GROUND_W - 310, GROUND_H - out_y1 - 2, 16)
	for tx in [330, 362, 394, 426, 458]:
		_tree(img, tx, 71, 5)
	# alt sınırda hafif zemin kaplaması: çit ve çim kenarı
	D.hline(img, 0, GROUND_H - 1, GROUND_W, Pal.GREEN_DARK)
	return img


# ---------------------------------------------------------------- Kulübe çatısı

## 24x20: çatı x 0..21, y 0..16 (+ gölge sağ-alt), alt kenarda giriş şeridine bakan pencere çıkıntısı (y 17..19).
static func _booth() -> Image:
	var img := D.new_img(24, 20)
	_shade(img, 2, 2, 21, 17)  # gölge (sağ-alt)
	# pencere çıkıntısı (şeride bakan)
	D.rect(img, 5, 16, 13, 4, Pal.BROWN_DARK)
	D.rect(img, 6, 17, 11, 2, Pal.CYAN)
	D.hline(img, 6, 17, 11, Pal.WHITE)
	D.vline(img, 11, 17, 2, Pal.BROWN_DARK)
	# çatı
	D.rect(img, 0, 0, 22, 17, Pal.BROWN_DARK)
	for yy in range(1, 16):
		var upper := yy < 8
		D.hline(img, 1, yy, 20, Pal.ORANGE_BROWN if upper else Pal.BRICK)
		if yy % 3 == 1:
			D.hline(img, 1, yy, 20, Pal.BRICK if upper else Pal.RED_DARK)
	D.hline(img, 1, 8, 20, Pal.TAN)
	D.hline(img, 1, 1, 20, Pal.TAN)
	D.vline(img, 1, 1, 15, Pal.TAN)
	# havalandırma
	D.rect(img, 15, 3, 4, 4, Pal.SLATE_DARK)
	D.rect(img, 15, 3, 4, 1, Pal.GRAY_LIGHT)
	D.px(img, 16, 5, Pal.BLACK)
	D.px(img, 17, 5, Pal.BLACK)
	for c in [Vector2i(0, 0), Vector2i(21, 0), Vector2i(0, 16), Vector2i(21, 16)]:
		D.px(img, c.x, c.y, -1)
	return img


# ---------------------------------------------------------------- Bariyer

## 8x20: direk kutusu (x 1..6, y 0..5) sabit; kol x 2..5, y 6..(5+len). len 14 = kapalı, 3 = açık (kalkmış, kısalmış).
static func _barrier(arm_len: int) -> Image:
	var img := D.new_img(8, 20)
	_shade(img, 7, 1, 1, 6)
	_shade(img, 6, 7, 1, arm_len)
	# direk kutusu
	D.rect(img, 1, 0, 6, 6, Pal.BLACK)
	D.rect(img, 2, 1, 4, 4, Pal.SLATE)
	D.hline(img, 2, 1, 4, Pal.GRAY_LIGHT)
	D.vline(img, 2, 1, 4, Pal.GRAY_LIGHT)
	D.px(img, 5, 4, Pal.SLATE_DARK)
	D.px(img, 4, 2, Pal.RED)
	# kol
	for k in arm_len:
		var yy := 6 + k
		var last := k == arm_len - 1
		var stripe := Pal.RED if (k / 3) % 2 == 0 else Pal.WHITE
		D.px(img, 2, yy, Pal.BLACK)
		D.px(img, 5, yy, Pal.BLACK)
		D.px(img, 3, yy, Pal.BLACK if last else stripe)
		D.px(img, 4, yy, Pal.BLACK if last else (Pal.HOT_RED if stripe == Pal.RED else Pal.GRAY_LIGHT))
	return img


static func _lamp(green: bool) -> Image:
	var img := D.new_img(4, 4)
	var core := Pal.GREEN_LIGHT if green else Pal.HOT_RED
	var dark := Pal.TEAL_DARK if green else Pal.RED_DARK
	D.rect(img, 0, 0, 4, 4, dark)
	D.rect(img, 1, 1, 2, 2, core)
	D.px(img, 1, 1, Pal.WHITE if green else Pal.PINK)
	for c in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]:
		D.px(img, c.x, c.y, -1)
	return img


# ---------------------------------------------------------------- Araçlar (kuşbakışı, sağa bakar)

## Kutu: dış hat + dolgu + üst vurgu + alt gölge tonu; köşeler kesik (gölge bölgesindeyse yarı saydam gölge).
static func _hull(img: Image, x: int, y: int, w: int, h: int, outline: int, fill: int, hi: int, shade: int) -> void:
	D.rect(img, x, y, w, h, outline)
	D.rect(img, x + 1, y + 1, w - 2, h - 2, fill)
	D.hline(img, x + 2, y + 1, w - 4, hi)
	D.hline(img, x + 1, y + h - 2, w - 2, shade)
	D.px(img, x + 1, y + 1, hi)
	for c in [Vector2i(x, y), Vector2i(x + w - 1, y), Vector2i(x, y + h - 1), Vector2i(x + w - 1, y + h - 1)]:
		D.px(img, c.x, c.y, -1)


static func _wheels(img: Image, xs: Array, y_top: int, y_bot: int) -> void:
	for x in xs:
		D.rect(img, x, y_top, 3, 1, Pal.BLACK)
		D.rect(img, x, y_bot, 3, 1, Pal.BLACK)


static func _glass_px(img: Image, x: int, y: int, w: int, h: int) -> void:
	D.rect(img, x, y, w, h, Pal.NAVY)
	D.px(img, x, y, Pal.CYAN)
	D.px(img, x + 1, y + 1 if h > 2 else y, Pal.SLATE)


## 20x10 mavi araba.
static func _car() -> Image:
	var img := D.new_img(20, 10)
	_shade(img, 2, 2, 18, 8)
	_wheels(img, [3, 13], 0, 9)
	_hull(img, 1, 1, 18, 8, Pal.NAVY, Pal.BLUE_DARK, Pal.BLUE, Pal.NAVY)
	# kaput/bagaj çizgisi
	D.vline(img, 14, 3, 4, Pal.NAVY)
	D.vline(img, 5, 3, 4, Pal.NAVY)
	# tavan + camlar
	D.rect(img, 6, 3, 6, 4, Pal.BLUE)
	D.hline(img, 6, 3, 6, Pal.CYAN)
	_glass_px(img, 12, 3, 2, 4)  # ön cam
	_glass_px(img, 4, 3, 1, 4)   # arka cam
	# farlar, stoplar
	D.px(img, 18, 2, Pal.YELLOW)
	D.px(img, 18, 7, Pal.YELLOW)
	D.px(img, 1, 2, Pal.RED)
	D.px(img, 1, 7, Pal.RED)
	return img


## 28x12 turuncu kamyon (kasa + kabin).
static func _truck() -> Image:
	var img := D.new_img(28, 12)
	_shade(img, 2, 2, 18, 10)
	_shade(img, 20, 3, 8, 8)
	_wheels(img, [4, 13, 21], 0, 11)
	# kasa
	_hull(img, 1, 1, 18, 10, Pal.BROWN_DARK, Pal.TAN, Pal.CREAM, Pal.BROWN_LIGHT)
	for x in [5, 8, 11, 14, 17]:
		D.vline(img, x, 3, 6, Pal.BROWN_LIGHT)
	D.rect(img, 2, 3, 15, 1, Pal.CREAM)
	# kabin
	_hull(img, 19, 2, 8, 8, Pal.BROWN_DARK, Pal.ORANGE, Pal.YELLOW, Pal.ORANGE_BROWN)
	D.rect(img, 21, 4, 3, 4, Pal.AMBER)
	D.hline(img, 21, 4, 3, Pal.YELLOW)
	_glass_px(img, 24, 3, 2, 6)
	D.px(img, 26, 3, Pal.YELLOW)
	D.px(img, 26, 8, Pal.YELLOW)
	D.px(img, 1, 2, Pal.RED)
	D.px(img, 1, 9, Pal.RED)
	return img


## 44x12 tır: gri/beyaz konteyner + kırmızı kabin.
static func _trailer() -> Image:
	var img := D.new_img(44, 12)
	_shade(img, 2, 2, 29, 10)
	_shade(img, 33, 3, 10, 8)
	_wheels(img, [4, 24, 36], 0, 11)
	# konteyner
	_hull(img, 1, 1, 29, 10, Pal.SLATE_DARK, Pal.WHITE, Pal.WHITE, Pal.GRAY_LIGHT)
	for x in range(4, 29, 3):
		D.vline(img, x, 3, 6, Pal.GRAY_LIGHT)
	D.rect(img, 2, 2, 27, 1, Pal.WHITE)
	D.rect(img, 2, 9, 27, 1, Pal.GRAY)
	# bağlantı
	D.rect(img, 30, 4, 3, 4, Pal.SLATE_DARK)
	# kabin
	_hull(img, 33, 2, 10, 8, Pal.BROWN_DARK, Pal.RED, Pal.HOT_RED, Pal.RED_DARK)
	D.rect(img, 35, 4, 4, 4, Pal.RED_DARK)
	D.hline(img, 35, 4, 4, Pal.RED)
	_glass_px(img, 40, 3, 2, 6)
	D.px(img, 42, 3, Pal.YELLOW)
	D.px(img, 42, 8, Pal.YELLOW)
	D.px(img, 1, 2, Pal.RED)
	D.px(img, 1, 9, Pal.RED)
	return img
