extends "res://tests/base_test.gd"
## Belge görselleri: her türün kapalı nesnesi ve açık evrakı, kapalı boyut = tıklama alanı, açık belge alanları masada.

const MAIN_SCENE := "res://scenes/main.tscn"
const KINDS := ["permit", "bill", "slip", "reg", "rules", "xray"]


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func test_every_document_kind_has_closed_and_open_art() -> void:
	for k in KINDS:
		assert_true(Art.tex("doc/closed_%s" % k) != null, "kapalı nesne: %s" % k)
		assert_true(Art.tex("doc/open_%s" % k) != null, "açık zemin: %s" % k)
	for tone in ["navy", "brown", "red", "green"]:
		assert_true(Art.tex("doc/band_%s" % tone) != null, "başlık bandı: %s" % tone)
	for id in ["stamp_box", "vehicle_box", "icon_car", "icon_truck", "icon_trailer", "barcode", "chip", "holo", "zigzag", "spine"]:
		assert_true(Art.tex("doc/%s" % id) != null, id)


func test_closed_object_size_equals_hit_area() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	main.career.day_number = 7
	main._start_day()
	wa.show_case(main.day.current_case(), main.day.rules, main.day.today, "08:00")
	wa.scan()
	var cards := wa.desk.tray_cards()
	assert_true(cards.size() >= 5, "yedi gün: çok belge")
	for c in cards:
		assert_true(c.has_object_art(), "nesne sprite'ı: %s" % c.name)
		var tex_size: Vector2 = Art.tex("doc/closed_%s" % c.kind).get_size() * GameData.PIXEL_SCALE
		assert_eq(c.size, tex_size, "kart boyutu = nesne boyutu: %s" % c.name)
		assert_eq(c.object_size(), tex_size)
		assert_true(c.size.x <= 160.0 and c.size.y <= 152.0, "nesne küçük: %s" % c.name)
		assert_eq(c.mouse_filter, Control.MOUSE_FILTER_STOP)
	main._kill_tween()
	main.free()


func test_open_documents_fit_desk_and_fields_are_inside() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	main.career.day_number = 7
	main._start_day()
	var c: VehicleCase = main.day.current_case()
	c.vehicle_type = "Tır"
	wa.show_case(c, main.day.rules, main.day.today, "08:00")
	wa.scan()
	wa.desk.open_all()
	var open := wa.desk.open_cards()
	assert_true(open.size() >= 5)
	for card in open:
		assert_true(wa.desk.docs_rect.encloses(Rect2(card.position, card.size)), "masada: %s" % card.name)
		assert_true(card.size.x <= 560.0 and card.size.y <= 440.0, "makul boyut: %s" % card.name)
		var rect := Rect2(Vector2.ZERO, card.size)
		for field in card.get_field_controls():
			var v: Control = card.get_field_controls()[field]
			assert_true(rect.encloses(Rect2(v.global_position - card.global_position, v.size)), "alan kartın içinde: %s/%s" % [card.name, field])
			assert_true(v.is_visible_in_tree(), "alan görünür: %s" % field)
	assert_true(wa.permit_card.vehicle_icon_node() != null, "araç kutusu ikonu")
	assert_eq(wa.permit_card.vehicle_icon_node().texture, Art.tex("doc/icon_trailer"), "tır ikonu")
	main._kill_tween()
	main.free()


func test_vehicle_icon_follows_type() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	for t in [["Araba", "doc/icon_car"], ["Kamyon", "doc/icon_truck"], ["Tır", "doc/icon_trailer"]]:
		var c: VehicleCase = main.day.current_case()
		c.vehicle_type = t[0]
		wa.show_case(c, main.day.rules, main.day.today)
		wa.desk.open_all()
		assert_eq(wa.permit_card.vehicle_icon_node().texture, Art.tex(t[1]), t[0])
		wa.clear_cards()
	main._kill_tween()
	main.free()


func test_closed_objects_stay_on_counter_without_rotation() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	main.career.day_number = 7
	main._start_day()
	wa.show_case(main.day.current_case(), main.day.rules, main.day.today, "08:00")
	for card in wa.desk.tray_cards():
		wa.desk._kill_tween(card)
	wa.desk.layout_tray(false)
	for card in wa.desk.tray_cards():
		assert_eq(card.rotation, 0.0, "döndürme yok")
		assert_true(wa.desk.tray_rect.encloses(Rect2(card.position, card.size)), "tezgâhta: %s" % card.name)
	main._kill_tween()
	main.free()


func test_decision_stamps_open_permit_then_clears() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	for pass_it in [true, false]:
		main._start_day()
		wa.hide_bulletin()
		var c: VehicleCase = main.day.current_case()
		wa.show_case(c, main.day.rules, main.day.today, "08:00")
		wa.set_stamps_enabled(true)
		wa.desk.open_all()
		assert_false(wa.permit_card.has_stamp(), "karar öncesi kaşe yok")
		assert_true(wa.stamp_card(wa.permit_card, pass_it), "kaşe basıldı")
		if wa.is_awaiting_seal():  # kamyon/tır GEÇ: plomba da takılır
			wa.attach_seal(wa.seal_series())
		assert_true(wa.permit_card.has_stamp(), "kaşe izi var")
		var ink: TextureRect = wa.permit_card.find_child("StampInk", true, false)
		assert_true(ink != null)
		var want := Art.tex("ui/stamp_pass_ink" if pass_it else "ui/stamp_reject_ink")
		assert_eq(ink.texture, want, "doğru kaşe")
		assert_true(Rect2(Vector2.ZERO, wa.permit_card.size).encloses(Rect2(ink.position, ink.size)), "kaşe belgenin içinde")
		assert_true(wa.desk.present_count() > 0, "belgeler kaşe süresince masada")
		main._stamp_timer.custom_step(1.0)
		assert_eq(wa.desk.present_count(), 0, "sonra toplandı")
		assert_false(wa.permit_card.has_stamp(), "kaşe temizlendi")
		main._kill_tween()
		main._leaving = false
		main.career.new_game()
	main._kill_tween()
	main.free()


func test_closed_permit_gets_no_stamp() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	main._start_day()
	wa.show_case(main.day.current_case(), main.day.rules, main.day.today, "08:00")
	assert_false(wa.permit_card.show_stamp(true), "tezgâhta kapalıyken kaşe basılmaz")
	main._kill_tween()
	main.free()
