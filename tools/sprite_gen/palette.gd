extends RefCounted
## Oyunun tek paleti: Endesga 32 (Lospec, https://lospec.com/palette-list/endesga-32, Endesga; serbestçe kullanılabilir).
## Üretici (generate.gd) yalnızca bu renkleri kullanır; hazır paket sprite'ları remap.gd ile buna eşlenir.
## İndeks sırası Lospec'teki sıradır.

const ALL: Array[Color] = [
	Color("be4a2f"), Color("d77643"), Color("ead4aa"), Color("e4a672"),  # 0-3
	Color("b86f50"), Color("733e39"), Color("3e2731"), Color("a22633"),  # 4-7
	Color("e43b44"), Color("f77622"), Color("feae34"), Color("fee761"),  # 8-11
	Color("63c74d"), Color("3e8948"), Color("265c42"), Color("193c3e"),  # 12-15
	Color("124e89"), Color("0099db"), Color("2ce8f5"), Color("ffffff"),  # 16-19
	Color("c0cbdc"), Color("8b9bb4"), Color("5a6988"), Color("3a4466"),  # 20-23
	Color("262b44"), Color("181425"), Color("ff0044"), Color("68386c"),  # 24-27
	Color("b55088"), Color("f6757a"), Color("e8b796"), Color("c28569"),  # 28-31
]

const BRICK := 0
const ORANGE_BROWN := 1
const CREAM := 2
const TAN := 3
const BROWN_LIGHT := 4
const BROWN := 5
const BROWN_DARK := 6
const RED_DARK := 7
const RED := 8
const ORANGE := 9
const AMBER := 10
const YELLOW := 11
const GREEN_LIGHT := 12
const GREEN := 13
const GREEN_DARK := 14
const TEAL_DARK := 15
const BLUE_DARK := 16
const BLUE := 17
const CYAN := 18
const WHITE := 19
const GRAY_LIGHT := 20
const GRAY := 21
const SLATE := 22
const SLATE_DARK := 23
const NAVY := 24
const BLACK := 25
const HOT_RED := 26
const PURPLE := 27
const MAGENTA := 28
const PINK := 29
const SKIN := 30
const SKIN_DARK := 31


static func c(i: int) -> Color:
	return ALL[i]


## Verilen rengin (alfa yok sayılır) palette en yakın rengini döndürür.
static func nearest(col: Color) -> Color:
	var best := ALL[0]
	var best_d := 1e9
	for p in ALL:
		var d := (p.r - col.r) * (p.r - col.r) + (p.g - col.g) * (p.g - col.g) + (p.b - col.b) * (p.b - col.b)
		if d < best_d:
			best_d = d
			best = p
	return best


static func contains(col: Color) -> bool:
	for p in ALL:
		if p.r8 == col.r8 and p.g8 == col.g8 and p.b8 == col.b8:
			return true
	return false
