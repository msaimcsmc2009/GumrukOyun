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
		assert_true(ledge.position.y < main.WORK_Y and ledge.position.y + ledge.size.y > main.WORK_Y, "pencere ile tezgâhı birleştirir")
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
		assert_true(card.position.y < wa.desk.tray_rect.position.y + 64.0, "tezgâh yüzeyinin üstünden başlar")
	await_free_tweens(wa.desk)
	for card in cards:
		assert_true(card.position.y >= wa.desk.tray_rect.position.y + 64.0 - 0.01, "tezgâhta yerine oturdu: %s" % card.name)
	main._kill_tween()
	main.free()


## Belge kaydırma tween'lerini bitirir (testler kare beklemez).
func await_free_tweens(desk: DocumentDesk) -> void:
	for card in desk.cards:
		if desk._tweens.has(card):
			var tw: Tween = desk._tweens[card]
			if tw != null and tw.is_valid():
				tw.custom_step(5.0)
