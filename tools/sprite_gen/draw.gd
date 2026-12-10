extends RefCounted
## Sprite üretici çizim yardımcıları (hepsi static). Renkler palette.gd indeksleridir; -1 = şeffaf.
## Görüntüler mantıksal çözünürlükte çizilir; save() tam sayı ölçekle (nearest) PNG'ye yazar.

const Pal := preload("res://tools/sprite_gen/palette.gd")
const OUT_DIR := "res://assets/generated/"
const CLEAR := Color(0, 0, 0, 0)


static func new_img(w: int, h: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(CLEAR)
	return img


static func px(img: Image, x: int, y: int, ci: int, alpha: float = 1.0) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if ci < 0:
		img.set_pixel(x, y, CLEAR)
		return
	var col := Pal.c(ci)
	col.a = alpha
	img.set_pixel(x, y, col)


## Dolu dikdörtgen (x, y sol-üst; w, h boyut).
static func rect(img: Image, x: int, y: int, w: int, h: int, ci: int, alpha: float = 1.0) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			px(img, xx, yy, ci, alpha)


static func hline(img: Image, x: int, y: int, w: int, ci: int) -> void:
	rect(img, x, y, w, 1, ci)


static func vline(img: Image, x: int, y: int, h: int, ci: int) -> void:
	rect(img, x, y, 1, h, ci)


## Dolu daire (merkez cx, cy; yarıçap r, yarım piksel desteğiyle).
static func disc(img: Image, cx: float, cy: float, r: float, ci: int) -> void:
	for y in range(int(floor(cy - r)) - 1, int(ceil(cy + r)) + 2):
		for x in range(int(floor(cx - r)) - 1, int(ceil(cx + r)) + 2):
			var dx := x + 0.5 - cx
			var dy := y + 0.5 - cy
			if dx * dx + dy * dy <= r * r:
				px(img, x, y, ci)


## Dikdörtgenin dört köşesini keser (yuvarlatma): köşe pikseli şeffaf olur.
static func round_corners(img: Image, x: int, y: int, w: int, h: int) -> void:
	px(img, x, y, -1)
	px(img, x + w - 1, y, -1)
	px(img, x, y + h - 1, -1)
	px(img, x + w - 1, y + h - 1, -1)


## Tüm opak piksellerin dışına (4 komşuluk) tek piksellik dış hat çizer. Kenar boşluğu bırakılmış olmalı.
static func outline(img: Image, ci: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			var near := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + d.x
				var ny: int = y + d.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.0:
					near = true
					break
			if near:
				px(img, x, y, ci)


## Basit deterministik karma (0..n-1) — rastgelelik gerektiren dokular için sabit tohumlu.
static func hash2(x: int, y: int, seed_v: int, n: int) -> int:
	var h: int = (x * 73856093) ^ (y * 19349663) ^ (seed_v * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return absi(h) % n


## Yuvarlak üst/alt ışıklı panel: halka renkleri en dıştan içe. tl: üst/sol kenar, br: alt/sağ kenar.
## fill < 0 ise merkez şeffaf (çerçeve). round: köşe pikselini kes.
static func bevel_panel(w: int, h: int, tl: Array, br: Array, fill: int, round_corner: bool = true) -> Image:
	var img := new_img(w, h)
	for y in h:
		for x in w:
			var d_top := y
			var d_left := x
			var d_bot := h - 1 - y
			var d_right := w - 1 - x
			var d := mini(mini(d_top, d_left), mini(d_bot, d_right))
			var ci := fill
			if d < tl.size():
				if d_top == d or d_left == d:
					ci = tl[d]
				else:
					ci = br[d]
			px(img, x, y, ci)
	if round_corner:
		round_corners(img, 0, 0, w, h)
	return img


## PNG olarak kaydeder. scale > 1: tam sayı nearest büyütme (9-slice / döşeme dokuları ×4 yazılır).
static func save(img: Image, id: String, scale: int = 1) -> void:
	var out := img
	if scale > 1:
		out = img.duplicate() as Image
		out.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
	var path := OUT_DIR + id + ".png"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err := out.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("PNG yazılamadı: %s (%d)" % [path, err])
