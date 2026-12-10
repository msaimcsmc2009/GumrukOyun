extends RefCounted
## Belge görselleri (metin İÇERMEZ; başlık/etiket/değerleri kod yazar).
##  - Kapalı hâl (tezgâh nesneleri): doc/closed_{permit,bill,slip,reg,rules,xray}, ×1 yazılır (ekranda ×4).
##  - Açık hâl arka planı: doc/open_<tür> 16x16 mantıksal, ×4 yazılır, 9-slice (köşe süsleri köşelerde pişmiş).
##  - Süs parçaları: doc/band_<ton> (9-slice, ×4), doc/stamp_box, doc/vehicle_box, doc/icon_{car,truck,trailer},
##    doc/barcode, doc/chip, doc/holo (×1); doc/zigzag, doc/spine (döşeme, ×4).
## Amblem: bariyer kolu + mühür halkası (gerçek bir devlet amblemi değildir).

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")

const S := 4

## Açık belge türü -> [arka plan dolgu, dış hat, iç hat, köşe süsü]
const OPEN_STYLES := {
	"permit": [Pal.CREAM, Pal.BLUE_DARK, Pal.TAN, Pal.BLUE],
	"bill": [Pal.CREAM, Pal.BROWN_LIGHT, Pal.ORANGE_BROWN, Pal.ORANGE_BROWN],
	"slip": [Pal.WHITE, Pal.GRAY, Pal.GRAY_LIGHT, -1],
	"reg": [Pal.GRAY_LIGHT, Pal.SLATE_DARK, Pal.WHITE, Pal.GREEN_DARK],
	"rules": [Pal.CREAM, Pal.RED_DARK, Pal.TAN, Pal.RED],
	"xray": [Pal.NAVY, Pal.BLACK, Pal.SLATE_DARK, Pal.BLUE],
}
## Başlık bandı tonları: [dış hat, gölge, ana, vurgu]
const BAND_TONES := {
	"navy": [Pal.BLACK, Pal.NAVY, Pal.BLUE_DARK, Pal.BLUE],
	"brown": [Pal.BROWN_DARK, Pal.BROWN, Pal.BROWN_LIGHT, Pal.TAN],
	"red": [Pal.BROWN_DARK, Pal.RED_DARK, Pal.RED, Pal.PINK],
	"green": [Pal.TEAL_DARK, Pal.GREEN_DARK, Pal.GREEN, Pal.GREEN_LIGHT],
}


static func generate() -> void:
	D.save(_closed_permit(), "doc/closed_permit")
	D.save(_closed_bill(), "doc/closed_bill")
	D.save(_closed_slip(), "doc/closed_slip")
	D.save(_closed_reg(), "doc/closed_reg")
	D.save(_closed_rules(), "doc/closed_rules")
	D.save(_closed_xray(), "doc/closed_xray")
	for kind in OPEN_STYLES:
		D.save(_open_bg(OPEN_STYLES[kind], kind == "reg"), "doc/open_%s" % kind, S)
	for tone in BAND_TONES:
		var t: Array = BAND_TONES[tone]
		D.save(D.bevel_panel(8, 8, [t[0], t[3], t[2]], [t[0], t[1], t[1]], t[2], false), "doc/band_%s" % tone, S)
	D.save(_stamp_box(), "doc/stamp_box")
	D.save(_vehicle_box(), "doc/vehicle_box")
	D.save(_icon_car(), "doc/icon_car")
	D.save(_icon_truck(), "doc/icon_truck")
	D.save(_icon_trailer(), "doc/icon_trailer")
	D.save(_barcode(), "doc/barcode")
	D.save(_chip(), "doc/chip")
	D.save(_holo(), "doc/holo")
	D.save(_zigzag(), "doc/zigzag", S)
	D.save(_spine(), "doc/spine", S)


## Gövdenin sağ-altına 1 px yumuşak gölge düşürür (gövdeden önce çağrılır).
static func _shadow(img: Image, x: int, y: int, w: int, h: int) -> void:
	D.rect(img, x + 1, y + 1, w, h, Pal.BLACK, 0.28)


## Amblem: mühür halkası + bariyer kolu (10x10) — (x, y) sol-üst.
static func _emblem(img: Image, x: int, y: int, ring: int, fill: int, arm: int) -> void:
	D.disc(img, x + 5.0, y + 5.0, 5.0, ring)
	D.disc(img, x + 5.0, y + 5.0, 3.6, fill)
	D.rect(img, x + 1, y + 4, 8, 2, arm)          # bariyer kolu
	D.px(img, x + 3, y + 4, fill)                 # kol şeritleri
	D.px(img, x + 6, y + 4, fill)
	D.rect(img, x + 1, y + 3, 1, 4, ring)         # direk


static func _closed_permit() -> Image:
	var w := 26
	var h := 34
	var img := D.new_img(w + 1, h + 1)
	_shadow(img, 0, 0, w, h)
	D.rect(img, 0, 0, w, h, Pal.BLACK)
	D.rect(img, 1, 1, w - 2, h - 2, Pal.BLUE_DARK)
	D.rect(img, 1, 1, 2, h - 2, Pal.NAVY)                    # sırt
	D.vline(img, 3, 1, h - 2, Pal.BLUE)
	D.hline(img, 4, 1, w - 5, Pal.BLUE)                      # üst parlama
	D.rect(img, 5, 4, w - 8, 1, Pal.AMBER)                   # altın çerçeve
	D.rect(img, 5, h - 5, w - 8, 1, Pal.AMBER)
	D.vline(img, 5, 4, h - 8, Pal.AMBER)
	D.vline(img, w - 4, 4, h - 8, Pal.AMBER)
	_emblem(img, 9, 9, Pal.YELLOW, Pal.BLUE_DARK, Pal.AMBER)
	D.rect(img, 9, 22, 11, 1, Pal.AMBER)                     # yazı çizgileri (altın)
	D.rect(img, 11, 25, 7, 1, Pal.AMBER)
	D.round_corners(img, 0, 0, w, h)
	return img


static func _closed_bill() -> Image:
	var w := 38
	var h := 26
	var img := D.new_img(w + 1, h + 1)
	_shadow(img, 0, 0, w, h)
	D.rect(img, 0, 0, w, h, Pal.BROWN_DARK)
	D.rect(img, 1, 1, w - 2, h - 2, Pal.TAN)
	for i in 12:                                             # kraft damarları
		D.px(img, D.hash2(i, 1, 61, w - 4) + 2, D.hash2(i, 2, 62, h - 4) + 2, Pal.SKIN)
	# kapak (üçgen): kenar çizgileri ortada birleşir
	for x in range(1, w - 1):
		var d := mini(x - 1, w - 2 - x)
		var yy := 1 + int(round(d * (float(h) * 0.5 - 1.0) / (float(w) * 0.5 - 1.0)))
		D.px(img, x, yy, Pal.BROWN_LIGHT)
		if yy + 1 < h - 1:
			D.px(img, x, yy + 1, Pal.ORANGE_BROWN)
	D.rect(img, 12, 14, 14, 8, Pal.CREAM)                    # etiket
	D.rect(img, 12, 14, 14, 1, Pal.BROWN_LIGHT)
	D.rect(img, 14, 17, 10, 1, Pal.GRAY)
	D.rect(img, 14, 19, 7, 1, Pal.GRAY)
	D.px(img, 3, 3, Pal.RED)                                 # kırmızı sicil noktası
	D.round_corners(img, 0, 0, w, h)
	return img


static func _closed_slip() -> Image:
	var w := 14
	var h := 36
	var img := D.new_img(w + 1, h + 1)
	_shadow(img, 0, 2, w, h - 2)
	D.rect(img, 0, 2, w, h - 4, Pal.GRAY_LIGHT)
	D.rect(img, 1, 2, w - 2, h - 4, Pal.WHITE)
	for x in w:                                              # tırtıklı üst kenar
		if x % 2 == 0:
			D.px(img, x, 2, -1)
			D.px(img, x, 3, Pal.GRAY_LIGHT if x > 0 and x < w - 1 else -1)
	for y in range(6, h - 8, 3):                             # baskı satırları
		D.rect(img, 2, y, 6 + D.hash2(y, 3, 63, 5), 1, Pal.GRAY_LIGHT)
	D.rect(img, 2, h - 10, 10, 2, Pal.SLATE)                 # kalın toplam satırı
	# kıvrık alt uç: sağa dönen kıvrım
	D.rect(img, 0, h - 5, w, 3, Pal.GRAY_LIGHT)
	D.rect(img, 1, h - 5, w - 3, 2, Pal.WHITE)
	D.rect(img, w - 4, h - 3, 4, 2, Pal.GRAY)
	D.px(img, 0, h - 3, -1)
	return img


static func _closed_reg() -> Image:
	var w := 32
	var h := 22
	var img := D.new_img(w + 1, h + 1)
	_shadow(img, 0, 0, w, h)
	D.rect(img, 0, 0, w, h, Pal.GREEN_DARK)
	D.rect(img, 1, 1, w - 2, h - 2, Pal.GREEN_LIGHT)
	D.rect(img, 1, 1, w - 2, 5, Pal.GREEN)                   # üst şerit
	D.hline(img, 1, 1, w - 2, Pal.WHITE)                     # laminasyon parlaması (üst/sol)
	D.vline(img, 1, 1, h - 2, Pal.WHITE)
	D.rect(img, 3, 9, 7, 6, Pal.YELLOW)                      # çip
	D.rect(img, 3, 9, 7, 1, Pal.AMBER)
	D.vline(img, 6, 9, 6, Pal.AMBER)
	D.hline(img, 3, 12, 7, Pal.AMBER)
	D.rect(img, 13, 9, 14, 1, Pal.GREEN_DARK)                # yazı çizgileri
	D.rect(img, 13, 12, 10, 1, Pal.GREEN_DARK)
	D.rect(img, 13, 15, 12, 1, Pal.GREEN_DARK)
	for i in 5:                                              # çapraz parlama
		D.px(img, 18 + i * 2, 2 + (4 - i) * 3 % 5, Pal.WHITE, 0.55)
	D.round_corners(img, 0, 0, w, h)
	return img


static func _closed_rules() -> Image:
	var w := 28
	var h := 36
	var img := D.new_img(w + 1, h + 1)
	_shadow(img, 1, 0, w - 1, h)
	D.rect(img, 2, 0, w - 2, h, Pal.BROWN_DARK)
	D.rect(img, 3, 1, w - 4, h - 2, Pal.RED)
	D.vline(img, 3, 1, h - 2, Pal.PINK)
	D.rect(img, 4, h - 4, w - 6, 3, Pal.RED_DARK)
	D.rect(img, 9, 6, 15, 12, Pal.CREAM)                     # etiket
	D.rect(img, 9, 6, 15, 1, Pal.TAN)
	D.rect(img, 11, 9, 11, 1, Pal.RED_DARK)
	D.rect(img, 11, 12, 8, 1, Pal.GRAY)
	D.rect(img, 11, 15, 10, 1, Pal.GRAY)
	for y in range(2, h - 2, 4):                             # spiral halkalar (sol kenar dışına taşar)
		D.rect(img, 0, y, 6, 2, Pal.GRAY_LIGHT)
		D.px(img, 0, y + 1, Pal.GRAY)
		D.px(img, 5, y, Pal.BLACK)
		D.px(img, 3, y + 1, Pal.SLATE_DARK)
	return img


static func _closed_xray() -> Image:
	var w := 36
	var h := 28
	var img := D.new_img(w + 1, h + 1)
	_shadow(img, 0, 0, w, h)
	D.rect(img, 0, 0, w, h, Pal.BLACK)
	D.rect(img, 1, 1, w - 2, h - 2, Pal.NAVY)
	D.rect(img, 3, 3, w - 6, h - 6, Pal.SLATE_DARK)
	D.rect(img, 4, 4, w - 8, h - 8, Pal.NAVY)
	for y in range(3, h - 3, 4):                             # film delikleri (sol)
		D.px(img, 1, y, Pal.SLATE)
	# silik kaburga/kemik çizgileri
	for i in 4:
		D.hline(img, 10 + i, 8 + i * 4, 16 - i * 2, Pal.SLATE)
	D.vline(img, w / 2, 6, h - 12, Pal.SLATE)
	for i in 6:                                              # çapraz parlama
		D.px(img, 24 + i, 4 + i, Pal.BLUE_DARK)
		D.px(img, 26 + i, 4 + i, Pal.BLUE_DARK)
	D.round_corners(img, 0, 0, w, h)
	return img


## Açık belge 9-slice zemini (16x16): dış hat, iç hat, köşe süsü (L biçimli). reg: yuvarlak köşe.
static func _open_bg(st: Array, round_corner: bool) -> Image:
	var img := D.bevel_panel(16, 16, [st[1], st[2], st[0]], [st[1], st[2], st[0]], st[0], round_corner)
	if st[3] >= 0:
		for c in [Vector2i(3, 3), Vector2i(12, 3), Vector2i(3, 12), Vector2i(12, 12)]:
			var sx: int = 1 if c.x < 8 else -1
			var sy: int = 1 if c.y < 8 else -1
			D.px(img, c.x, c.y, st[3])
			D.px(img, c.x + sx, c.y, st[3])
			D.px(img, c.x, c.y + sy, st[3])
	return img


## Damga alanı: noktalı çerçeve (18x12), içi şeffaf.
static func _stamp_box() -> Image:
	var w := 18
	var h := 12
	var img := D.new_img(w, h)
	for x in w:
		if x % 2 == 0:
			D.px(img, x, 0, Pal.BLUE_DARK)
			D.px(img, x, h - 1, Pal.BLUE_DARK)
	for y in h:
		if y % 2 == 0:
			D.px(img, 0, y, Pal.BLUE_DARK)
			D.px(img, w - 1, y, Pal.BLUE_DARK)
	return img


## Araç ikonu kutusu (fotoğraf yerine): 20x14, çerçeveli, açık gri zemin.
static func _vehicle_box() -> Image:
	var img := D.bevel_panel(20, 14, [Pal.BLUE_DARK, Pal.WHITE], [Pal.BLUE_DARK, Pal.GRAY_LIGHT], Pal.GRAY_LIGHT, false)
	D.hline(img, 2, 10, 16, Pal.GRAY)                       # yer çizgisi
	return img


static func _wheel(img: Image, cx: int, cy: int) -> void:
	D.rect(img, cx - 1, cy - 1, 3, 3, Pal.BLACK)
	D.px(img, cx, cy, Pal.GRAY)


static func _icon_car() -> Image:
	var img := D.new_img(14, 7)
	D.rect(img, 0, 3, 14, 3, Pal.BLUE_DARK)
	D.rect(img, 3, 1, 7, 3, Pal.BLUE_DARK)
	D.rect(img, 4, 2, 2, 1, Pal.CYAN)
	D.rect(img, 7, 2, 2, 1, Pal.CYAN)
	D.px(img, 13, 4, Pal.YELLOW)
	_wheel(img, 3, 5)
	_wheel(img, 10, 5)
	return img


static func _icon_truck() -> Image:
	var img := D.new_img(16, 8)
	D.rect(img, 0, 1, 10, 5, Pal.ORANGE)
	D.rect(img, 10, 3, 5, 3, Pal.BRICK)
	D.rect(img, 11, 3, 2, 1, Pal.CYAN)
	D.rect(img, 0, 6, 15, 1, Pal.BLACK)
	D.px(img, 15, 5, Pal.YELLOW)
	_wheel(img, 3, 6)
	_wheel(img, 12, 6)
	return img


static func _icon_trailer() -> Image:
	var img := D.new_img(18, 8)
	D.rect(img, 0, 0, 12, 6, Pal.WHITE)
	for x in range(2, 12, 2):
		D.vline(img, x, 0, 6, Pal.GRAY_LIGHT)
	D.rect(img, 13, 2, 4, 4, Pal.RED)
	D.rect(img, 14, 2, 2, 1, Pal.CYAN)
	D.rect(img, 0, 6, 17, 1, Pal.BLACK)
	_wheel(img, 3, 6)
	_wheel(img, 6, 6)
	_wheel(img, 14, 6)
	return img


static func _barcode() -> Image:
	var img := D.new_img(24, 6)
	var x := 0
	var i := 0
	while x < 24:
		var wbar := 1 + D.hash2(i, 5, 71, 2)
		if i % 2 == 0:
			D.rect(img, x, 0, mini(wbar, 24 - x), 6, Pal.BLACK)
		x += wbar
		i += 1
	return img


static func _chip() -> Image:
	var img := D.new_img(6, 5)
	D.rect(img, 0, 0, 6, 5, Pal.AMBER)
	D.hline(img, 0, 0, 6, Pal.YELLOW)
	D.vline(img, 3, 0, 5, Pal.BROWN_LIGHT)
	D.hline(img, 0, 2, 6, Pal.BROWN_LIGHT)
	return img


static func _holo() -> Image:
	var img := D.new_img(6, 6)
	D.disc(img, 3.0, 3.0, 3.0, Pal.CYAN)
	for i in 3:
		D.px(img, 1 + i, 4 - i, Pal.MAGENTA)
		D.px(img, 2 + i, 4 - i, Pal.WHITE)
	return img


## Tırtıklı kenar döşemesi: 4x2 mantıksal (üst kenar: dişler aşağı bakar).
static func _zigzag() -> Image:
	var img := D.new_img(4, 2)
	D.rect(img, 0, 0, 4, 2, Pal.WHITE)
	D.px(img, 0, 0, -1)
	D.px(img, 1, 0, -1)
	D.px(img, 0, 1, Pal.GRAY_LIGHT)
	D.px(img, 3, 1, Pal.GRAY_LIGHT)
	return img


## Kitapçık ortası: dikey dikiş/spiral döşemesi 6x6 (iki sayfa ayrımı).
static func _spine() -> Image:
	var img := D.new_img(6, 6)
	D.vline(img, 2, 0, 6, Pal.TAN)
	D.vline(img, 3, 0, 6, Pal.TAN)
	D.rect(img, 1, 1, 4, 2, Pal.GRAY_LIGHT)
	D.rect(img, 2, 1, 2, 1, Pal.SLATE_DARK)
	D.px(img, 1, 1, Pal.WHITE)
	return img
