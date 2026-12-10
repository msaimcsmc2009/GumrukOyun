extends RefCounted
## Arayüz dokuları: çerçeveler, panolar, belge kâğıdı, tepsi/masa, mühür etiketi, düğmeler, damgalar.
## 9-slice ve döşeme dokuları ×4 büyütülmüş yazılır (StyleBoxTexture kenarları ölçeklemez); damgalar ×1 yazılır.

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")

const S := 4  # PIXEL_SCALE (GameData.PIXEL_SCALE ile aynı)

## Düğme tonları: [dış hat, gölge, ana, vurgu]
const BUTTON_TONES := {
	"green": [Pal.TEAL_DARK, Pal.GREEN_DARK, Pal.GREEN, Pal.GREEN_LIGHT],
	"red": [Pal.BROWN_DARK, Pal.RED_DARK, Pal.RED, Pal.PINK],
	"blue": [Pal.BLACK, Pal.NAVY, Pal.BLUE_DARK, Pal.BLUE],
	"purple": [Pal.BLACK, Pal.BROWN_DARK, Pal.PURPLE, Pal.MAGENTA],
	"amber": [Pal.BROWN_DARK, Pal.BROWN, Pal.AMBER, Pal.YELLOW],
	"gray": [Pal.BLACK, Pal.NAVY, Pal.SLATE_DARK, Pal.SLATE],
}

const GLYPHS := {
	"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
	"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
	"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
	"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
}


static func generate() -> void:
	# Çerçeve (pencere + cam), pano, belge kâğıdı, tepsi, masa matı: 16x16 mantıksal, kenar 4 (kâğıt 3)
	D.save(D.bevel_panel(16, 16, [Pal.BLACK, Pal.BROWN_LIGHT, Pal.BROWN, Pal.BLACK],
		[Pal.BLACK, Pal.BROWN, Pal.BROWN_DARK, Pal.BLACK], -1, false), "ui/frame_wood", S)
	D.save(D.bevel_panel(16, 16, [Pal.BLACK, Pal.BROWN_LIGHT, Pal.BROWN, Pal.BLACK],
		[Pal.BLACK, Pal.BROWN, Pal.BROWN_DARK, Pal.BLACK], Pal.TEAL_DARK), "ui/board", S)
	D.save(D.bevel_panel(16, 16, [Pal.BROWN_DARK, Pal.CREAM, Pal.CREAM], [Pal.BROWN_DARK, Pal.TAN, Pal.CREAM], Pal.CREAM),
		"ui/paper", S)
	D.save(D.bevel_panel(16, 16, [Pal.BLACK, Pal.BROWN_LIGHT, Pal.BROWN, Pal.BLACK],
		[Pal.BLACK, Pal.BROWN, Pal.BROWN_DARK, Pal.BLACK], Pal.BROWN_DARK), "ui/tray", S)
	D.save(D.bevel_panel(16, 16, [Pal.BLACK, Pal.GREEN, Pal.GREEN_DARK, Pal.BLACK],
		[Pal.BLACK, Pal.GREEN_DARK, Pal.GREEN_DARK, Pal.BLACK], Pal.GREEN_DARK), "ui/desk_mat", S)
	D.save(D.bevel_panel(44, 8, [Pal.BROWN_DARK, Pal.YELLOW], [Pal.BROWN_DARK, Pal.AMBER], Pal.YELLOW), "ui/seal_label", S)
	D.save(_table(), "ui/table", S)
	D.save(_desk(), "ui/desk", S)
	D.save(D.bevel_panel(24, 24, [Pal.BROWN_DARK, Pal.TAN, Pal.TAN, Pal.ORANGE_BROWN, Pal.BROWN_LIGHT, Pal.BROWN],
		[Pal.BROWN_DARK, Pal.BROWN_LIGHT, Pal.BROWN_LIGHT, Pal.BROWN, Pal.BROWN, Pal.BROWN_DARK], -1, false), "ui/desk_edge", S)
	for tone in BUTTON_TONES:
		for state in ["normal", "hover", "pressed"]:
			D.save(_button(BUTTON_TONES[tone], state), "ui/btn_%s_%s" % [tone, state], S)
	D.save(_stamp("pass", false), "ui/stamp_pass")
	D.save(_stamp("reject", false), "ui/stamp_reject")
	D.save(_stamp("pass", true), "ui/stamp_pass_ink")
	D.save(_stamp("reject", true), "ui/stamp_reject_ink")
	D.save(_stamp_tool("pass"), "ui/stamp_tool_pass")
	D.save(_stamp_tool("reject"), "ui/stamp_tool_reject")
	D.save(_seal_tag(), "ui/seal_tag")


## Açık, sıcak (bal/meşe) tezgâh döşemesi: yatay tahtalar (her biri 8 satır), uzun damarlar, tahta araları koyu. 64x16. Tile edilir.
static func _table() -> Image:
	var img := D.new_img(64, 16)
	D.rect(img, 0, 0, 64, 16, Pal.TAN)
	for i in 10:
		var x := D.hash2(i, 1, 21, 56)
		var y := D.hash2(i, 2, 22, 7) + (i % 2) * 8
		D.rect(img, x, y, 6 + D.hash2(i, 3, 23, 6), 1, Pal.SKIN_DARK if i % 3 else Pal.SKIN)
	for y in [0, 8]:
		D.hline(img, 0, y, 64, Pal.BROWN_LIGHT)
		D.hline(img, 0, y + 1, 64, Pal.SKIN)
	return img


## Büyük masa yüzeyi: sakin, orta-açık sıcak ceviz/bal. 128x32, 4 uzun tahta (8 satır), derz yalnız yatay 1 px (yumuşak ton),
## düşük kontrastlı uzun damarlar (x'te sarmalanır -> yatayda kesintisiz tile). Kâğıttan (krem) belirgin koyu.
static func _desk() -> Image:
	var img := D.new_img(128, 32)
	D.rect(img, 0, 0, 128, 32, Pal.SKIN_DARK)
	for p in 4:
		var y0 := p * 8
		D.hline(img, 0, y0, 128, Pal.BROWN_LIGHT)
		# tahta başına hafif ton farkı
		if p % 2 == 1:
			for x in 128:
				for y in range(y0 + 1, y0 + 8):
					if D.hash2(x, y, 90 + p, 5) == 0:
						D.px(img, x, y, Pal.BROWN_LIGHT)
		for i in 5:
			var y := y0 + 1 + D.hash2(i, p, 81, 7)
			var x := D.hash2(i, p, 82, 128)
			var len := 18 + D.hash2(i, p, 83, 40)
			var col := Pal.BROWN_LIGHT if (i + p) % 2 == 0 else Pal.TAN
			for k in len:
				D.px(img, (x + k) % 128, y, col)
	return img


## 3D düğme: tl vurgu, br gölge. state: normal / hover (parlak dış hat) / pressed (içe basık).
static func _button(t: Array, state: String) -> Image:
	var outline: int = t[0]
	var shade: int = t[1]
	var base: int = t[2]
	var light: int = t[3]
	match state:
		"hover":
			return D.bevel_panel(16, 16, [light, light, base], [light, shade, shade], base)
		"pressed":
			return D.bevel_panel(16, 16, [outline, shade, shade], [outline, base, base], shade)
		_:
			return D.bevel_panel(16, 16, [outline, light, base], [outline, shade, shade], base)


static func _stamp(kind: String, worn: bool) -> Image:
	var w := 48
	var h := 16
	var img := D.new_img(w, h)
	var col := Pal.GREEN if kind == "pass" else Pal.RED_DARK
	var text := "GEC" if kind == "pass" else "GECME"
	for i in 2:
		D.rect(img, i, i, w - 2 * i, 1, col)
		D.rect(img, i, h - 1 - i, w - 2 * i, 1, col)
		D.rect(img, i, i, 1, h - 2 * i, col)
		D.rect(img, w - 1 - i, i, 1, h - 2 * i, col)
	var total := text.length() * 6 - 1
	var x0 := (w - total) / 2
	for k in text.length():
		var gl: Array = GLYPHS[text[k]]
		for gy in 7:
			for gx in 5:
				if gl[gy][gx] == "#":
					D.px(img, x0 + k * 6 + gx, 4 + gy, col)
		if text[k] == "C" and k == 2:  # GEÇ: cedilla
			D.px(img, x0 + k * 6 + 2, 11, col)
			D.px(img, x0 + k * 6 + 1, 12, col)
	if worn:
		for y in h:
			for x in w:
				if img.get_pixel(x, y).a > 0.0 and D.hash2(x, y, 31, 100) < 9:
					D.px(img, x, y, -1)
	return img


## Masadaki kaşe nesnesi (20x28): tutma sapı, metal yaka, renkli gövde, lastik taban + ince mürekkep izi, alt gölge.
## tone: "pass" (yeşil) / "reject" (kırmızı). Basma noktası (lastik yüzü) alt-orta: y 22..26.
static func _stamp_tool(tone: String) -> Image:
	var img := D.new_img(20, 28)
	var dark: int = Pal.TEAL_DARK if tone == "pass" else Pal.BROWN_DARK
	var shade: int = Pal.GREEN_DARK if tone == "pass" else Pal.RED_DARK
	var base: int = Pal.GREEN if tone == "pass" else Pal.RED
	var light: int = Pal.GREEN_LIGHT if tone == "pass" else Pal.PINK
	# gölge (masaya düşen)
	D.rect(img, 2, 27, 17, 1, Pal.BROWN_DARK, 0.45)
	# sap: üst top + gövde (ahşap)
	D.rect(img, 6, 0, 8, 4, Pal.BROWN_DARK)
	D.rect(img, 7, 1, 6, 3, Pal.BROWN)
	D.rect(img, 7, 1, 2, 1, Pal.BROWN_LIGHT)
	D.round_corners(img, 6, 0, 8, 4)
	D.rect(img, 8, 4, 4, 8, Pal.BROWN_DARK)
	D.rect(img, 9, 4, 2, 8, Pal.BROWN)
	D.rect(img, 9, 4, 1, 8, Pal.BROWN_LIGHT)
	# metal yaka
	D.rect(img, 3, 12, 14, 3, Pal.BLACK)
	D.rect(img, 4, 12, 12, 1, Pal.GRAY_LIGHT)
	D.rect(img, 4, 13, 12, 1, Pal.GRAY)
	D.rect(img, 4, 14, 12, 1, Pal.SLATE)
	# renkli gövde
	D.rect(img, 2, 15, 16, 7, dark)
	D.rect(img, 3, 15, 14, 6, base)
	D.rect(img, 3, 15, 14, 1, light)
	D.rect(img, 3, 15, 1, 6, light)
	D.rect(img, 3, 20, 14, 1, shade)
	D.rect(img, 16, 16, 1, 5, shade)
	# lastik taban
	D.rect(img, 1, 22, 18, 4, Pal.BLACK)
	D.rect(img, 2, 22, 16, 3, Pal.SLATE_DARK)
	D.rect(img, 2, 22, 16, 1, Pal.SLATE)
	# mürekkep kenarı
	D.rect(img, 2, 25, 16, 1, base)
	return img


## Plomba (gümrük mührü, 12x15): turuncu plastik etiket + üstte tel halka. Seri numarası kodla (VT323) altına yazılır.
static func _seal_tag() -> Image:
	var img := D.new_img(12, 15)
	# tel halka
	D.rect(img, 3, 0, 6, 1, Pal.GRAY_LIGHT)
	D.rect(img, 3, 1, 1, 4, Pal.GRAY)
	D.rect(img, 8, 1, 1, 4, Pal.SLATE)
	# etiket gövdesi
	D.rect(img, 0, 4, 12, 11, Pal.BLACK)
	D.rect(img, 1, 5, 10, 9, Pal.ORANGE)
	D.rect(img, 1, 5, 10, 1, Pal.YELLOW)
	D.rect(img, 1, 5, 1, 9, Pal.YELLOW)
	D.rect(img, 1, 13, 10, 1, Pal.BROWN)
	D.rect(img, 10, 6, 1, 7, Pal.BROWN)
	D.round_corners(img, 0, 4, 12, 11)
	# delik + okunur şerit
	D.rect(img, 5, 6, 2, 2, Pal.BLACK)
	D.rect(img, 2, 9, 8, 3, Pal.CREAM)
	D.rect(img, 2, 11, 8, 1, Pal.TAN)
	return img
