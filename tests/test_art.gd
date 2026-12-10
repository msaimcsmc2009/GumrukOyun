extends "res://tests/base_test.gd"
## Faz 4a: Art yardımcısı, araç türü -> sprite tablosu, font glyph'leri, üretilen PNG'lerin palet uyumu.

const Pal := preload("res://tools/sprite_gen/palette.gd")


func test_missing_texture_is_null() -> void:
	assert_true(Art.tex("yok/boyle_bir_asset") == null)
	assert_true(Art.sprite("yok/boyle_bir_asset", "X") == null)
	assert_true(Art.box("yok/boyle_bir_asset", 8.0) == null)
	assert_true(Art.tiled("yok/boyle_bir_asset", "X", Vector2(10, 10)) == null)
	assert_true(Art.button_boxes("yok").is_empty())


func test_every_vehicle_type_has_sprite() -> void:
	for t in GameData.VEHICLE_TYPES:
		assert_true(GameData.VEHICLE_SPRITES.has(t["name"]), "sprite eşlemesi yok: %s" % t["name"])
		var tex := Art.tex(GameData.VEHICLE_SPRITES[t["name"]])
		assert_true(tex != null, "sprite yüklenemedi: %s" % t["name"])


func test_sprite_is_scaled_by_pixel_scale() -> void:
	var s := Art.sprite("vehicle/car", "Sprite")
	assert_true(s != null)
	assert_eq(s.size, s.texture.get_size() * GameData.PIXEL_SCALE)
	assert_eq(s.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	s.free()


func test_font_has_turkish_glyphs() -> void:
	var font := load("res://assets/fonts/game_font.tres") as Font
	assert_true(font != null)
	for ch in "ĞŞİığşçöüÇÖÜ₺":
		assert_true(font.has_char(ch.unicode_at(0)), "glyph eksik: %s" % ch)


func test_generated_pngs_use_only_palette_colors() -> void:
	var files := _png_files("res://assets/generated")
	assert_true(files.size() > 10, "üretilmiş PNG bulunamadı")
	for path in files:
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		assert_true(img != null, path)
		if img == null:
			continue
		var bad := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.0 and not Pal.contains(c):
					bad += 1
		assert_eq(bad, 0, "palet dışı piksel: %s" % path)


func _png_files(dir_path: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(dir_path):
		out.append_array(_png_files(dir_path + "/" + d))
	for f in DirAccess.get_files_at(dir_path):
		if f.ends_with(".png"):
			out.append(dir_path + "/" + f)
	return out


## Okunurluk: plaka/sayı/tarih/ağırlık/mühür değerlerinin çizildiği font tüm karakterleri içermeli.
func test_value_font_has_plate_chars_and_digits() -> void:
	var font := Art.value_font()
	assert_true(font != null)
	for ch in GameData.PLATE_LETTERS + "0123456789 :.-/%₺ĞŞİığşçöüÇÖÜ":
		if ch == " ":
			continue
		assert_true(font.has_char(ch.unicode_at(0)), "değer fontunda eksik: %s" % ch)


func test_value_font_scale_is_applied() -> void:
	var l := Label.new()
	Art.use_value_font(l, 30)
	assert_eq(l.get_theme_font_size("font_size"), Art.value_size(30))
	assert_true(l.get_theme_font("font") == Art.value_font())
	l.free()
