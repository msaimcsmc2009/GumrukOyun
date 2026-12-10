extends RefCounted
## Gümrük sahası görselleri.
##  - Sol pencere (yakın plan, 168x115 mantıksal = 672x460 px): env/close_sky, env/close_hills (bina+çit+zemin), env/close_road
##  - Sağ cam arkası (gümrük sahası, 312x115 = 1248x460 px): yard/bg, yard/barrier_N (kol kareleri), yard/lamp_*
##  - Tartı platformu ve cam yansıma katmanı.
## Boyutlar mantıksal piksel (×4 gösterilir).

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")
const UiArt := preload("res://tools/sprite_gen/ui_art.gd")

const YARD_W := 312
const YARD_H := 115
const BARRIER_FRAMES := 7          # 0 (kapalı, yatay) ... 6 (açık, dik): 15 derecelik adımlar
const BARRIER_PIVOT := Vector2i(204, 95)  # kolun mafsalı (yard/bg içinde)
const BARRIER_CANVAS := 64
const BARRIER_ARM := 46
const GLASS_W := 152
const GLASS_H := 110

## Cihaz şeridi (ui/device_strip 152x16) ekran iç alanları Rect2i(x, y, w, h); düz koyu (BLACK), bezel 1 px. Metni kod yazar.
const DEVICE_SCREENS := {
	"datetime": Rect2i(4, 4, 54, 8),
	"day_vehicle": Rect2i(63, 4, 38, 8),
	"money_errors": Rect2i(106, 4, 42, 8),
}

const EXTRA_GLYPHS := {
	"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
	"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
}


static func generate() -> void:
	D.save(_close_sky(), "env/close_sky")
	D.save(_close_hills(), "env/close_hills")
	D.save(_close_road(), "env/close_road")
	D.save(_platform(), "env/scale_platform")
	D.save(_window_glass(), "ui/window_glass")
	D.save(_counter_ledge(), "ui/counter_ledge")
	D.save(_close_bg(), "env/close_bg")
	D.save(_device_strip(), "ui/device_strip")
	D.save(_glass_overlay(), "ui/glass_overlay")
	D.save(_yard_bg(), "yard/bg")
	for i in BARRIER_FRAMES:
		D.save(_barrier(i * 15.0), "yard/barrier_%d" % i)
	D.save(_lamp(true, true), "yard/lamp_green_on")
	D.save(_lamp(true, false), "yard/lamp_green_off")
	D.save(_lamp(false, true), "yard/lamp_red_on")
	D.save(_lamp(false, false), "yard/lamp_red_off")


static func _sky_rows(img: Image, y0: int, y1: int) -> void:
	var n := y1 - y0
	for y in range(y0, y1):
		var f := float(y - y0) / n
		var ci := Pal.BLUE
		if f >= 0.38 and f < 0.72:
			ci = Pal.CYAN
		elif f >= 0.72:
			ci = Pal.GRAY_LIGHT
		D.hline(img, 0, y, img.get_width(), ci)
	for x in img.get_width():
		D.px(img, x, y0 + int(n * 0.38) + (x % 2), Pal.CYAN if x % 2 == 0 else Pal.BLUE)
		D.px(img, x, y0 + int(n * 0.72) + (x % 2), Pal.GRAY_LIGHT if x % 2 == 0 else Pal.CYAN)


static func _cloud(img: Image, cx: int, cy: int) -> void:
	for p in [[0, 0, 4], [5, 1, 3], [-5, 1, 3], [9, 2, 2], [-9, 2, 2]]:
		D.disc(img, cx + p[0], cy + p[1], p[2], Pal.WHITE)
	for x in range(cx - 11, cx + 12):
		if img.get_pixel(x, cy + 3).a > 0.0:
			D.px(img, x, cy + 3, Pal.GRAY_LIGHT)


static func _column(img: Image, x: int, y0: int, y1: int, w: int) -> void:
	D.rect(img, x, y0, w, y1 - y0, Pal.SLATE)
	D.vline(img, x, y0, y1 - y0, Pal.GRAY_LIGHT)
	D.vline(img, x + w - 1, y0, y1 - y0, Pal.SLATE_DARK)
	D.rect(img, x - 1, y1 - 3, w + 2, 3, Pal.SLATE_DARK)


static func _asphalt(img: Image, y0: int, y1: int, seed_v: int) -> void:
	var w := img.get_width()
	D.rect(img, 0, y0, w, y1 - y0, Pal.SLATE_DARK)
	for i in w * (y1 - y0) / 30:
		var x := D.hash2(i, 9, seed_v, w)
		var y := y0 + D.hash2(i, 4, seed_v + 1, y1 - y0)
		D.px(img, x, y, Pal.NAVY if i % 3 else Pal.SLATE)


# ---------------------------------------------------------------- Sol pencere (yakın plan)

## Kanopi alt yüzü (aydınlatma şeritleri) + dışarıdaki gökyüzü.
static func _close_sky() -> Image:
	var img := D.new_img(168, 98)
	_sky_rows(img, 0, 98)
	D.rect(img, 0, 0, 168, 9, Pal.NAVY)
	D.hline(img, 0, 8, 168, Pal.SLATE_DARK)
	for x in range(8, 168, 44):
		D.rect(img, x, 3, 22, 2, Pal.GRAY_LIGHT)
		D.rect(img, x + 1, 3, 20, 1, Pal.WHITE)
	_cloud(img, 40, 24)
	_cloud(img, 128, 18)
	return img


## Arkadaki gümrük binası, tel çit, kolonlar ve sahanın asfaltı (üstü şeffaf).
static func _close_hills() -> Image:
	var w := 168
	var img := D.new_img(w, 98)
	# bina
	D.rect(img, 0, 38, w, 36, Pal.CREAM)
	D.rect(img, 0, 36, w, 3, Pal.SLATE_DARK)
	D.hline(img, 0, 36, w, Pal.GRAY)
	D.rect(img, 0, 70, w, 4, Pal.BROWN_LIGHT)
	for x in range(18, w - 16, 34):
		D.rect(img, x, 46, 16, 12, Pal.NAVY)
		D.hline(img, x, 46, 16, Pal.SLATE)
		D.rect(img, x, 58, 16, 2, Pal.TAN)
		D.vline(img, x + 8, 46, 12, Pal.GRAY_LIGHT)
		D.px(img, x + 2, 48, Pal.WHITE)
	D.rect(img, 76, 52, 18, 22, Pal.BLUE_DARK)
	D.rect(img, 78, 54, 14, 20, Pal.NAVY)
	D.vline(img, 85, 54, 20, Pal.BLUE_DARK)
	# asfalt
	_asphalt(img, 74, 98, 5)
	D.hline(img, 0, 74, w, Pal.BLACK)
	# tel çit (şeffaf örgü)
	for y in range(62, 80):
		for x in w:
			if (x + y) % 4 == 0 or (x - y + 400) % 4 == 0:
				D.px(img, x, y, Pal.GRAY)
	D.hline(img, 0, 62, w, Pal.GRAY_LIGHT)
	for x in range(2, w, 24):
		D.rect(img, x, 60, 2, 21, Pal.SLATE)
	# kolonlar (pencere iç kenarları)
	_column(img, 0, 0, 98, 9)
	_column(img, 159, 0, 98, 9)
	return img


static func _close_road() -> Image:
	var img := D.new_img(168, 17)
	D.rect(img, 0, 0, 168, 17, Pal.SLATE)
	D.hline(img, 0, 0, 168, Pal.GRAY)
	D.rect(img, 0, 13, 168, 4, Pal.SLATE_DARK)
	for x in range(0, 168, 42):
		D.vline(img, x, 1, 12, Pal.SLATE_DARK)
	for i in 120:
		D.px(img, D.hash2(i, 1, 3, 168), 1 + D.hash2(i, 2, 4, 12), Pal.SLATE_DARK if i % 2 else Pal.GRAY)
	D.hline(img, 0, 16, 168, Pal.BLACK)
	return img


## Tartı platformu: 164x4 (656x16 px). Üst yüzey açık, ön yüzde sarı-siyah ikaz şeridi.
static func _platform() -> Image:
	var img := D.new_img(164, 4)
	D.hline(img, 0, 0, 164, Pal.GRAY_LIGHT)
	for x in 164:
		D.px(img, x, 1, Pal.YELLOW if (x / 4) % 2 == 0 else Pal.BLACK)
	D.hline(img, 0, 2, 164, Pal.SLATE)
	D.hline(img, 0, 3, 164, Pal.BLACK)
	D.px(img, 0, 0, Pal.GRAY)
	D.px(img, 163, 0, Pal.GRAY)
	return img


## Sağ üst cam (312x115 = 1248x460): hafif cam tonu + 3 grup çapraz yansıma şeridi. Palet rengi + alfa.
static func _glass_overlay() -> Image:
	var w := 312
	var h := 115
	var img := D.new_img(w, h)
	D.rect(img, 0, 0, w, h, Pal.BLUE, 0.10)
	for g in [[45, 4], [140, 5], [250, 3]]:
		for i in int(g[1]):
			var x0: int = g[0] + i * 10
			var sw := 2 + (i % 3)
			var y0 := 36 + (i % 2) * 5
			var y1 := 104 - (i % 2) * 10
			for y in range(y0, y1):
				var x := x0 + (y1 - y) * 6 / 10
				D.rect(img, x, y, sw, 1, Pal.WHITE, 0.22)
	return img


# ---------------------------------------------------------------- Gümrük sahası (cam arkası)

static func _text(img: Image, text: String, x0: int, y0: int, ci: int) -> void:
	var glyphs: Dictionary = UiArt.GLYPHS.duplicate()
	glyphs.merge(EXTRA_GLYPHS)
	var k := 0
	for ch in text:
		var umlaut := ch == "Ü"
		var key := "U" if umlaut else ch
		var gl: Array = glyphs[key]
		for gy in 7:
			for gx in 5:
				if gl[gy][gx] == "#":
					D.px(img, x0 + k * 6 + gx, y0 + gy, ci)
		if umlaut:
			D.px(img, x0 + k * 6 + 1, y0 - 2, ci)
			D.px(img, x0 + k * 6 + 3, y0 - 2, ci)
		k += 1


static func _yard_bg() -> Image:
	var img := D.new_img(YARD_W, YARD_H)
	_sky_rows(img, 0, 56)
	_cloud(img, 232, 14)
	_cloud(img, 290, 26)
	# projektör direkleri
	for mx in [8, 300]:
		D.rect(img, mx, 8, 2, 66, Pal.SLATE_DARK)
		D.vline(img, mx, 8, 66, Pal.SLATE)
		D.rect(img, mx - 5, 4, 12, 5, Pal.NAVY)
		D.hline(img, mx - 5, 4, 12, Pal.SLATE)
		for k in 3:
			D.rect(img, mx - 4 + k * 4, 6, 3, 2, Pal.YELLOW)
	# bayrak direkleri + bayraklar (kırmızı zemin, hilal, yıldız)
	for fx in [262, 280]:
		D.vline(img, fx, 12, 48, Pal.GRAY_LIGHT)
		D.px(img, fx, 11, Pal.YELLOW)
		D.rect(img, fx + 1, 13, 17, 11, Pal.RED)
		D.hline(img, fx + 1, 13, 17, Pal.HOT_RED)
		D.disc(img, fx + 7, 18.5, 3.0, Pal.WHITE)
		D.disc(img, fx + 8, 18.5, 2.4, Pal.RED)
		D.px(img, fx + 12, 18, Pal.WHITE)
		D.px(img, fx + 12, 19, Pal.WHITE)
	# bina cephesi (kanopinin altında)
	D.rect(img, 0, 55, YARD_W, 19, Pal.TAN)
	D.rect(img, 0, 55, YARD_W, 3, Pal.BROWN)
	D.rect(img, 0, 70, YARD_W, 4, Pal.BROWN_LIGHT)
	for x in range(12, YARD_W - 20, 36):
		D.rect(img, x, 60, 14, 8, Pal.NAVY)
		D.hline(img, x, 60, 14, Pal.SLATE)
		D.vline(img, x + 7, 60, 8, Pal.SLATE_DARK)
	for dx in [124, 248]:
		D.rect(img, dx, 58, 14, 16, Pal.BLUE_DARK)
		D.rect(img, dx + 2, 60, 10, 14, Pal.NAVY)
	# asfalt zemin
	_asphalt(img, 74, YARD_H, 17)
	D.hline(img, 0, 74, YARD_W, Pal.BLACK)
	# tel çit
	for y in range(70, 83):
		for x in YARD_W:
			if (x + y) % 4 == 0 or (x - y + 400) % 4 == 0:
				D.px(img, x, y, Pal.GRAY)
	D.hline(img, 0, 70, YARD_W, Pal.GRAY_LIGHT)
	D.hline(img, 0, 82, YARD_W, Pal.SLATE)
	for x in range(2, YARD_W, 24):
		D.rect(img, x, 68, 2, 15, Pal.SLATE)
	# şerit boyaları: bekleme şeridi ile bizim şerit arası kesik beyaz, kenarda sarı çizgi
	for x in range(0, YARD_W, 12):
		D.hline(img, x, 100, 7, Pal.GRAY_LIGHT)
	D.hline(img, 0, 96, YARD_W, Pal.SLATE)
	D.hline(img, 0, 112, YARD_W, Pal.YELLOW)
	D.rect(img, 0, 113, YARD_W, 2, Pal.GRAY)
	# kolonlar (kanopi taşıyıcı)
	for cx in [20, 106, 192, 278]:
		_column(img, cx, 53, 100, 6)
	# kanopi: çatı + alın bandı + saçak altı gölgesi
	D.rect(img, 0, 38, YARD_W, 3, Pal.GRAY_LIGHT)
	D.hline(img, 0, 38, YARD_W, Pal.WHITE)
	D.rect(img, 0, 41, YARD_W, 12, Pal.BLUE_DARK)
	D.hline(img, 0, 41, YARD_W, Pal.BLUE)
	D.hline(img, 0, 50, YARD_W, Pal.YELLOW)
	D.hline(img, 0, 51, YARD_W, Pal.BROWN_DARK)
	D.rect(img, 0, 53, YARD_W, 3, Pal.NAVY)
	_text(img, "GÜMRÜK", 62, 44, Pal.WHITE)
	_text(img, "GÜMRÜK", 232, 44, Pal.WHITE)
	# bariyer direği (kol ayrı karelerle çizilir; mafsal BARRIER_PIVOT)
	D.rect(img, 200, 92, 9, 17, Pal.GRAY_LIGHT)
	D.rect(img, 200, 96, 9, 3, Pal.RED)
	D.rect(img, 200, 102, 9, 3, Pal.RED)
	D.vline(img, 208, 92, 17, Pal.GRAY)
	D.rect(img, 198, 108, 13, 2, Pal.SLATE_DARK)
	return img


## Bariyer kolu karesi: mafsal (59,59), açı derece (0 = sola yatay, 90 = dik yukarı). Kırmızı-beyaz çizgili.
static func _barrier(deg: float) -> Image:
	var img := D.new_img(BARRIER_CANVAS, BARRIER_CANVAS)
	var pivot := Vector2(59, 59)
	var dir := Vector2(-cos(deg_to_rad(deg)), -sin(deg_to_rad(deg)))
	var perp := Vector2(-dir.y, dir.x)
	for s in range(0, BARRIER_ARM * 2):
		var d := s * 0.5
		for t: float in [-1.0, 0.0, 1.0]:
			var p: Vector2 = pivot + dir * d + perp * t
			D.px(img, int(floor(p.x)), int(floor(p.y)), Pal.RED if (int(d) / 6) % 2 == 0 else Pal.WHITE)
	D.disc(img, 59, 59, 3.0, Pal.SLATE)
	D.px(img, 58, 58, Pal.GRAY_LIGHT)
	D.outline(img, Pal.BLACK)
	return img


## Şerit lambası 12x12: yeşil ok (geç) / kırmızı X (dur); on = yanık, off = sönük.
static func _lamp(green: bool, on: bool) -> Image:
	var img := D.new_img(12, 12)
	D.rect(img, 0, 0, 12, 12, Pal.BLACK)
	D.rect(img, 1, 1, 10, 10, Pal.NAVY)
	if green:
		var col := Pal.GREEN_LIGHT if on else Pal.GREEN_DARK
		D.rect(img, 2, 5, 5, 2, col)
		for k in 3:
			D.vline(img, 7 + k, 3 + k, 6 - 2 * k, col)
	else:
		var col := Pal.HOT_RED if on else Pal.BROWN_DARK
		for k in 7:
			D.px(img, 2 + k, 2 + k, col)
			D.px(img, 8 - k, 2 + k, col)
	return img


# ---------------------------------------------------------------- Gişe: sol pencere camı ve belge geçiş tezgâhı

## Sol pencere camı (152x110 = 608x440): hafif cam tonu + iki grup yansıma şeridi.
static func _window_glass() -> Image:
	var w := GLASS_W
	var h := GLASS_H
	var img := D.new_img(w, h)
	D.rect(img, 0, 0, w, h, Pal.BLUE, 0.08)
	for g in [[22, 3], [92, 3]]:
		for i in int(g[1]):
			var x0: int = g[0] + i * 11
			var sw := 2 + (i % 2) * 2
			var y0 := 20 + (i % 2) * 6
			var y1 := 92 - (i % 2) * 8
			for y in range(y0, y1):
				D.rect(img, x0 + (y1 - y) * 6 / 10, y, sw, 1, Pal.WHITE, 0.20)
	return img


## Camın altındaki tezgâh kenarı (152x20 = 608x80): açık ahşap dudak, sıcak metal ön plaka, belge geçiş yuvası (x 24..127),
## solda konuşma ızgarası, sağda pirinç plaka. Belgeler yuvanın altından (plakanın alt kenarından) tezgâha kayar.
static func _counter_ledge() -> Image:
	var w := 152
	var h := 20
	var img := D.new_img(w, h)
	# ahşap dudak (açık)
	D.hline(img, 0, 0, w, Pal.BROWN_DARK)
	D.hline(img, 0, 1, w, Pal.TAN)
	D.hline(img, 0, 2, w, Pal.BROWN_LIGHT)
	# metal ön plaka (açık, sıcak)
	D.hline(img, 0, 3, w, Pal.WHITE)
	D.hline(img, 0, 4, w, Pal.GRAY_LIGHT)
	D.rect(img, 0, 5, w, 12, Pal.GRAY_LIGHT)
	D.hline(img, 0, 5, w, Pal.WHITE)
	D.hline(img, 0, 16, w, Pal.GRAY)
	D.hline(img, 0, 17, w, Pal.SLATE)
	D.hline(img, 0, 18, w, Pal.BROWN_DARK)
	D.vline(img, 0, 3, 16, Pal.GRAY)
	D.vline(img, w - 1, 3, 16, Pal.GRAY)
	for sx in [21, 130]:
		D.vline(img, sx, 5, 11, Pal.GRAY)
		D.vline(img, sx + 1, 5, 11, Pal.WHITE)
	# belge geçiş yuvası
	D.rect(img, 24, 9, 104, 8, Pal.WHITE)
	D.rect(img, 25, 10, 102, 6, Pal.BLACK)
	D.hline(img, 25, 10, 102, Pal.NAVY)
	D.hline(img, 24, 16, 104, Pal.GRAY)
	# konuşma ızgarası
	D.disc(img, 11.5, 11.0, 6.0, Pal.GRAY)
	D.disc(img, 11.5, 11.0, 5.0, Pal.SLATE)
	for y in range(7, 16):
		for x in range(6, 18):
			if (x + y) % 2 == 0 and (x - 11.5) * (x - 11.5) + (y - 11.0) * (y - 11.0) < 20.0:
				D.px(img, x, y, Pal.SLATE_DARK)
	# pirinç plaka
	D.rect(img, 134, 7, 14, 9, Pal.AMBER)
	D.hline(img, 134, 7, 14, Pal.YELLOW)
	D.hline(img, 134, 15, 14, Pal.BROWN)
	D.hline(img, 137, 10, 8, Pal.BROWN)
	D.hline(img, 137, 12, 6, Pal.BROWN)
	# perçinler
	for p in [[3, 6], [148, 6], [3, 15], [148, 15]]:
		D.px(img, p[0], p[1], Pal.SLATE)
	# tezgâha düşen gölge (yarı saydam)
	D.rect(img, 1, 19, w - 2, 1, Pal.BLACK, 0.25)
	return img


## Cihaz şeridi 152x16: açık ahşap zemin üzerinde 3 koyu dijital ekran yuvası (DEVICE_SCREENS iç alanları, bezel 1 px).
static func _device_strip() -> Image:
	var img := D.new_img(152, 16)
	D.rect(img, 0, 0, 152, 16, Pal.BROWN_LIGHT)
	D.hline(img, 0, 0, 152, Pal.TAN)
	D.hline(img, 0, 1, 152, Pal.ORANGE_BROWN)
	D.hline(img, 0, 14, 152, Pal.BROWN)
	D.hline(img, 0, 15, 152, Pal.BROWN_DARK)
	for i in 40:
		D.px(img, D.hash2(i, 1, 41, 152), 2 + D.hash2(i, 2, 42, 2), Pal.BROWN if i % 2 else Pal.SKIN_DARK)
		D.px(img, D.hash2(i, 3, 43, 152), 13, Pal.BROWN if i % 2 else Pal.SKIN_DARK)
	for key in DEVICE_SCREENS:
		var r: Rect2i = DEVICE_SCREENS[key]
		D.rect(img, r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2, Pal.BROWN_DARK)
		D.hline(img, r.position.x - 1, r.position.y + r.size.y, r.size.x + 2, Pal.BROWN)
		D.rect(img, r.position.x, r.position.y, r.size.x, r.size.y, Pal.BLACK)
	return img


## Yakın plan fon 152x110: kanopi alt yüzü, gök şeridi + bulut, uzakta bina/çit/çim, ön planda güneşli beton, kanopi kolonu.
static func _close_bg() -> Image:
	var w := 152
	var h := 110
	var img := D.new_img(w, h)
	_sky_rows(img, 9, 42)
	_cloud(img, 40, 24)
	_cloud(img, 100, 20)
	# kanopi alt yüzü + alın bandı
	D.rect(img, 0, 0, w, 7, Pal.GRAY_LIGHT)
	D.hline(img, 0, 0, w, Pal.WHITE)
	D.rect(img, 0, 7, w, 2, Pal.BLUE_DARK)
	D.hline(img, 0, 7, w, Pal.BLUE)
	for x in range(8, w, 40):
		D.rect(img, x, 3, 20, 2, Pal.WHITE)
		D.rect(img, x, 5, 20, 1, Pal.GRAY)
	# uzak bina (krem duvar + kiremit çatı)
	D.rect(img, 14, 36, 62, 12, Pal.CREAM)
	D.rect(img, 12, 33, 66, 4, Pal.BRICK)
	D.hline(img, 12, 33, 66, Pal.ORANGE_BROWN)
	D.hline(img, 12, 36, 66, Pal.RED_DARK)
	for x in range(18, 72, 14):
		D.rect(img, x, 39, 8, 6, Pal.BLUE_DARK)
		D.hline(img, x, 39, 8, Pal.BLUE)
		D.px(img, x + 1, 40, Pal.WHITE)
	D.hline(img, 14, 47, 62, Pal.TAN)
	# çim bandı + çit
	_grass_rows(img, 48, 56)
	for y in range(48, 56):
		for x in w:
			if (x + y) % 4 == 0 or (x - y + 400) % 4 == 0:
				D.px(img, x, y, Pal.GRAY_LIGHT)
	D.hline(img, 0, 48, w, Pal.WHITE)
	D.hline(img, 0, 55, w, Pal.GRAY)
	for x in range(3, w, 22):
		D.rect(img, x, 46, 2, 11, Pal.SLATE)
		D.px(img, x, 46, Pal.WHITE)
	# güneşli beton zemin
	D.rect(img, 0, 57, w, h - 57, Pal.CREAM)
	for i in 260:
		D.px(img, D.hash2(i, 1, 51, w), 57 + D.hash2(i, 2, 52, h - 57), Pal.TAN if i % 3 else Pal.WHITE)
	D.hline(img, 0, 56, w, Pal.TAN)
	for y in [66, 80, 98]:
		D.hline(img, 0, y, w, Pal.TAN)
	for x in range(-20, w + 20, 34):
		for y in range(57, h):
			D.px(img, x + (y - 57) * (x - 76) / 90, y, Pal.TAN)
	D.hline(img, 0, 90, w, Pal.YELLOW)
	D.hline(img, 0, 91, w, Pal.AMBER)
	# kanopi kolonu (sağda)
	D.rect(img, 120, 9, 9, h - 9, Pal.GRAY_LIGHT)
	D.vline(img, 120, 9, h - 9, Pal.WHITE)
	D.vline(img, 128, 9, h - 9, Pal.GRAY)
	D.rect(img, 118, 100, 13, 4, Pal.SLATE)
	for x in range(118, 131, 4):
		D.rect(img, x, 100, 2, 4, Pal.YELLOW)
	D.hline(img, 118, 104, 13, Pal.SLATE_DARK)
	D.hline(img, 0, 109, w, Pal.TAN)
	return img


static func _grass_rows(img: Image, y0: int, y1: int) -> void:
	D.rect(img, 0, y0, img.get_width(), y1 - y0, Pal.GREEN)
	for y in range(y0, y1):
		for x in img.get_width():
			var r := D.hash2(x, y, 61, 9)
			if r == 0:
				D.px(img, x, y, Pal.GREEN_DARK)
			elif r == 1:
				D.px(img, x, y, Pal.GREEN_LIGHT)
