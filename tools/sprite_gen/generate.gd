extends SceneTree
## Sprite üretici. Komut (proje kökünden):
##   GODOT --headless --path . --script res://tools/sprite_gen/generate.gd
## Çıktı: assets/generated/**.png (+ assets/palette.png). Deterministiktir; aynı betik aynı PNG'leri üretir.

const Pal := preload("res://tools/sprite_gen/palette.gd")
const D := preload("res://tools/sprite_gen/draw.gd")
const Vehicles := preload("res://tools/sprite_gen/vehicles.gd")
const EnvArt := preload("res://tools/sprite_gen/env_art.gd")
const UiArt := preload("res://tools/sprite_gen/ui_art.gd")
const TopdownArt := preload("res://tools/sprite_gen/topdown_art.gd")
const DocArt := preload("res://tools/sprite_gen/doc_art.gd")


func _init() -> void:
	_palette()
	Vehicles.generate()
	EnvArt.generate()
	UiArt.generate()
	TopdownArt.generate()
	DocArt.generate()
	print("Sprite'lar üretildi: ", D.OUT_DIR)
	quit()


func _palette() -> void:
	var img := D.new_img(Pal.ALL.size(), 1)
	for i in Pal.ALL.size():
		D.px(img, i, 0, i)
	img.save_png(ProjectSettings.globalize_path("res://assets/palette.png"))
