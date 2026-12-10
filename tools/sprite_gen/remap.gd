extends SceneTree
## Hazır paket sprite'ını palete eşler (her piksel en yakın palet rengine; şeffaflık korunur).
## Kullanım: GODOT --headless --path . --script res://tools/sprite_gen/remap.gd -- <girdi.png> <çıktı.png> [tam sayı ölçek]
## Girdi/çıktı yolları mutlak ya da proje köküne göre verilir.

const Pal := preload("res://tools/sprite_gen/palette.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("Kullanım: remap.gd -- <girdi.png> <çıktı.png> [ölçek]")
		quit(1)
		return
	var img := Image.load_from_file(args[0])
	if img == null:
		printerr("Girdi okunamadı: ", args[0])
		quit(1)
		return
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var n := Pal.nearest(c)
			n.a = 1.0 if c.a >= 0.5 else 0.0
			img.set_pixel(x, y, n if n.a > 0.0 else Color(0, 0, 0, 0))
	if args.size() > 2 and int(args[2]) > 1:
		img.resize(img.get_width() * int(args[2]), img.get_height() * int(args[2]), Image.INTERPOLATE_NEAREST)
	img.save_png(args[1])
	quit()
