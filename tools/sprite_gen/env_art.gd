extends RefCounted
## Dış görünüm (pencerenin arkası): gökyüzü, tepeler, yol; tartı platformu; cam yansıma katmanı.
## Boyutlar mantıksal piksel (×4 gösterilir): dış görünüm şeridi 480x115 = gökyüzü 62 + tepeler 36 + yol 17 satır.

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")

const W := 480


static func generate() -> void:
	D.save(_sky(), "env/sky")
	D.save(_hills(), "env/hills")
	D.save(_road(), "env/road")
	D.save(_platform(), "env/scale_platform")
	D.save(_glass_overlay(), "ui/glass_overlay")


static func _cloud(img: Image, cx: int, cy: int, s: int) -> void:
	for p in [[0, 0, 5], [6, 1, 4], [-6, 1, 4], [11, 3, 3], [-11, 3, 3]]:
		D.disc(img, cx + p[0] * s / 2.0, cy + p[1] * s / 2.0, p[2] * s / 2.0, Pal.WHITE)
	# alt gölge: bulutun alt iki satırı
	for x in range(cx - 14 * s / 2, cx + 14 * s / 2):
		for y in range(cy, cy + 6 * s / 2):
			if img.get_pixel(x, y) == Pal.c(Pal.WHITE) and not _above_white(img, x, y + 1):
				D.px(img, x, y, Pal.GRAY_LIGHT)
				if y > 0 and img.get_pixel(x, y - 1) == Pal.c(Pal.WHITE):
					D.px(img, x, y - 1, Pal.GRAY_LIGHT)


static func _above_white(img: Image, x: int, y: int) -> bool:
	if y >= img.get_height():
		return false
	return img.get_pixel(x, y) == Pal.c(Pal.WHITE) or img.get_pixel(x, y) == Pal.c(Pal.GRAY_LIGHT)


static func _sky() -> Image:
	var img := D.new_img(W, 62)
	for y in 62:
		var ci := Pal.BLUE
		if y >= 24 and y < 48:
			ci = Pal.CYAN
		elif y >= 48:
			ci = Pal.GRAY_LIGHT
		D.hline(img, 0, y, W, ci)
	# bantlar arası 2 satır sıralı geçiş
	for x in W:
		D.px(img, x, 24 + (x % 2), Pal.CYAN if x % 2 == 0 else Pal.BLUE)
		D.px(img, x, 48 + (x % 2), Pal.GRAY_LIGHT if x % 2 == 0 else Pal.CYAN)
	for c in [[40, 14, 2], [150, 30, 2], [250, 12, 2], [345, 26, 2], [430, 10, 2], [95, 40, 2], [300, 42, 2]]:
		_cloud(img, c[0], c[1], c[2])
	return img


static func _hills() -> Image:
	var h := 36
	var img := D.new_img(W, h)
	for x in W:
		var far := int(round(10.0 + 5.0 * sin(x / 23.0) + 3.0 * sin(x / 9.0 + 1.0)))
		D.rect(img, x, far, 1, h - far, Pal.GREEN_DARK)
		D.px(img, x, far, Pal.TEAL_DARK)
	for x in W:
		var near_y := int(round(21.0 + 3.0 * sin(x / 31.0 + 2.0) + 2.0 * sin(x / 13.0)))
		D.rect(img, x, near_y, 1, h - near_y, Pal.GREEN)
		D.px(img, x, near_y, Pal.GREEN_LIGHT)
		if near_y + 1 < h:
			D.px(img, x, near_y + 1, Pal.GREEN_LIGHT if D.hash2(x, 1, 7, 3) == 0 else Pal.GREEN)
	# çimen lekeleri
	for i in 140:
		var x := D.hash2(i, 3, 11, W)
		var y := 26 + D.hash2(i, 5, 13, 9)
		D.px(img, x, y, Pal.GREEN_DARK if i % 2 == 0 else Pal.GREEN_LIGHT)
	# çamlar
	for i in 16:
		var x := 8 + i * 30 + D.hash2(i, 2, 3, 14)
		var base_y := int(round(21.0 + 3.0 * sin(x / 31.0 + 2.0) + 2.0 * sin(x / 13.0))) + 3
		_pine(img, x, base_y)
	return img


static func _pine(img: Image, cx: int, base_y: int) -> void:
	D.rect(img, cx, base_y - 2, 1, 3, Pal.BROWN)
	for k in 3:
		var w := 2 + k
		var y := base_y - 3 - k * 3
		for dy in 3:
			var half := dy + (1 if k > 0 else 0) + (0 if k == 0 else 0)
			D.hline(img, cx - half, y - 2 + dy, half * 2 + 1, Pal.GREEN_DARK)
		D.px(img, cx - 1, y - 1, Pal.GREEN)
	D.px(img, cx, base_y - 12, Pal.GREEN_DARK)
	# dış hat için siyah yerine koyu teal: yalnız çam kenarı
	var src := img.duplicate() as Image
	for y in range(base_y - 14, base_y + 1):
		for x in range(cx - 6, cx + 7):
			if x < 0 or x >= img.get_width() or y < 0:
				continue
			if src.get_pixel(x, y) == Pal.c(Pal.GREEN_DARK):
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and nx < img.get_width() and ny >= 0 and src.get_pixel(nx, ny) != Pal.c(Pal.GREEN_DARK) \
							and src.get_pixel(nx, ny) != Pal.c(Pal.BROWN):
						D.px(img, nx, ny, Pal.TEAL_DARK)


static func _road() -> Image:
	var img := D.new_img(W, 17)
	D.hline(img, 0, 0, W, Pal.GRAY)
	D.hline(img, 0, 1, W, Pal.SLATE)
	D.rect(img, 0, 2, W, 13, Pal.SLATE_DARK)
	for i in 220:
		var x := D.hash2(i, 9, 5, W)
		var y := 2 + D.hash2(i, 4, 6, 13)
		D.px(img, x, y, Pal.NAVY if i % 3 else Pal.SLATE)
	# kesik orta şerit
	for x in range(0, W, 24):
		D.rect(img, x + 4, 8, 12, 1, Pal.YELLOW)
	D.hline(img, 0, 15, W, Pal.SLATE)
	D.hline(img, 0, 16, W, Pal.BLACK)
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
	var n := 0
	for g in [[45, 4], [140, 5], [250, 3]]:
		for i in int(g[1]):
			var x0: int = g[0] + i * 10
			var sw := 2 + (i % 3)
			var y0 := 36 + (i % 2) * 5
			var y1 := 104 - (i % 2) * 10
			for y in range(y0, y1):
				var x := x0 + (y1 - y) * 6 / 10
				D.rect(img, x, y, sw, 1, Pal.WHITE, 0.22)
			n += 1
	return img
