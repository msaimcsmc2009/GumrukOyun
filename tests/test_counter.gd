extends "res://tests/base_test.gd"
## Faz 4c: gişe kompozisyonu — belgeler tezgâh kenarındaki yuvadan çıkıp tezgâha kayar.

const MAIN_SCENE := "res://scenes/main.tscn"


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func test_counter_ledge_sits_between_window_and_counter() -> void:
	var main := _new_main()
	var ledge := main.get_node_or_null("CounterLedge") as TextureRect
	assert_true(ledge != null, "tezgâh kenarı sprite'ı")
	if ledge != null:
		assert_eq(ledge.size.x, main.WINDOW_SIZE.x, "sol sütunun tam genişliği")
		assert_eq(ledge.position.y, main.WINDOW_POS.y + main.WINDOW_SIZE.y, "pencerenin hemen altında")
		assert_eq(ledge.position.y + ledge.size.y, main.WORK_Y + wa_emerge(main), "alt kenarı belge çıkış çizgisi")
		assert_eq(ledge.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	main._kill_tween()
	main.free()


func test_documents_emerge_from_slot_then_settle_on_counter() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	var c: VehicleCase = main.day.current_case()
	wa.show_case(c, main.day.rules, main.day.today)
	var cards := wa.desk.tray_cards()
	assert_true(cards.size() >= 2)
	for card in cards:
		assert_true(card.position.y + card.size.y <= wa.desk.emerge_y + 0.01, "belge yuvanın arkasında (gizli) başlar: %s" % card.name)
		assert_true(card.position.y < wa.desk.tray_rect.position.y, "tezgâh yüzeyinin üstünden başlar")
	await_free_tweens(wa.desk)
	for card in cards:
		assert_true(card.position.y >= wa.desk.tray_rect.position.y + 20.0 - 0.01 and wa.desk.tray_rect.encloses(Rect2(card.position, card.size).intersection(wa.desk.tray_rect)) and card.position.x >= 0.0 and card.position.x + card.size.x <= wa.desk.tray_rect.end.x, "tezgâhta yerine oturdu: %s" % card.name)
	main._kill_tween()
	main.free()

func wa_emerge(main: Control) -> float:
	return main.work_area.desk.emerge_y



## Belge kaydırma tween'lerini bitirir (testler kare beklemez).
func await_free_tweens(desk: DocumentDesk) -> void:
	for card in desk.cards:
		if desk._tweens.has(card):
			var tw: Tween = desk._tweens[card]
			if tw != null and tw.is_valid():
				tw.custom_step(5.0)


func test_closed_documents_fit_on_counter_above_device_strip() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	wa.show_case(main.day.current_case(), main.day.rules, main.day.today)
	await_free_tweens(wa.desk)
	var strip_top: float = main.STRIP_POS.y - wa.position.y
	for card in wa.desk.tray_cards():
		assert_true(card.position.x >= 0.0 and card.position.x + card.size.x <= 608.0, "tezgâh genişliğinde: %s" % card.name)
		assert_true(card.position.y >= wa.desk.tray_rect.position.y, card.name)
		assert_true(card.position.y + card.size.y <= wa.desk.tray_rect.end.y, "tezgâhın dışına taşmaz: %s" % card.name)
	assert_true(strip_top >= wa.desk.tray_rect.end.y - 64.0 - 0.01)
	main._kill_tween()
	main.free()


func test_device_strip_shows_info() -> void:
	var main := _new_main()
	var ds: DeviceStrip = main.device_strip
	assert_true(ds != null)
	assert_true(ds.time_label.text.contains(":"), "tarih/saat ekranı")
	assert_true(ds.day_label.text.contains("G1/7") and ds.day_label.text.contains("A1/"), "gün/araç ekranı")
	assert_true(ds.money_label.text.contains("₺%d" % main.day.money), "para")
	assert_true(ds.money_label.text.contains("H%d" % main.day.wrong_count), "hata")
	assert_true(ds.money_label.text.contains("U0/2"), "uyarı")
	assert_eq(ds.position, main.STRIP_POS)
	for i in DeviceStrip.SCREEN_BOXES.size():
		var b: Rect2 = DeviceStrip.SCREEN_BOXES[i]
		assert_true(Rect2(0, 0, 152, 16).encloses(b), "ekran kutusu şerit içinde %d" % i)
	main._kill_tween()
	main.free()
