extends SceneTree
## Basit test çalıştırıcı. Kullanım:
##   Godot_console.exe --headless --path <proje> --script res://tests/run_tests.gd
## tests/ altındaki test_*.gd dosyalarını bulur, test_ ile başlayan metotları çalıştırır.


func _initialize() -> void:
	# Bir kare bekle: UI testleri sahneyi ağaca ekler, _ready çağrıları ancak ağaç hazır olunca çalışır
	await process_frame
	# Testler gerçek kayda (user://save.cfg) dokunmaz; her test temiz (kayıtsız) başlar
	var save_system = load("res://scripts/logic/save_system.gd")
	save_system.save_path = "user://test_save.cfg"
	var files: Array[String] = []
	var dir := DirAccess.open("res://tests")
	if dir == null:
		printerr("tests/ klasörü açılamadı")
		quit(1)
		return
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			files.append(f)
	files.sort()

	var total := 0
	var passed := 0
	var failed_names: Array[String] = []
	var all_failures: Array[String] = []
	var asserts := 0

	for f in files:
		var script = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			all_failures.append("%s: yüklenemedi (parse hatası?)" % f)
			failed_names.append(f)
			total += 1
			continue
		print("== %s" % f)
		var methods: Array[String] = []
		for m in script.get_script_method_list():
			if String(m["name"]).begins_with("test_"):
				methods.append(m["name"])
		methods.sort()
		if methods.is_empty():
			failed_names.append(f)
			total += 1
			print("  FAIL (test metodu yok / script yüklenemedi)")
		for mname in methods:
			save_system.delete()
			var inst = script.new()
			inst.current_test = "%s::%s" % [f, mname]
			inst.call(mname)
			total += 1
			asserts += inst.assert_count
			if inst.failures.is_empty():
				passed += 1
				print("  PASS %s" % mname)
			else:
				failed_names.append(inst.current_test)
				print("  FAIL %s" % mname)
				for msg in inst.failures:
					all_failures.append(msg)
					print("       " + msg)

	save_system.delete()
	print("")
	print("==== ÖZET: %d test, %d geçti, %d kaldı (%d assert) ====" % [total, passed, total - passed, asserts])
	for n in failed_names:
		print("  KALAN: %s" % n)
	quit(0 if failed_names.is_empty() else 1)
