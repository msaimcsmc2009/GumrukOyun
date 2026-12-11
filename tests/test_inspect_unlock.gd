extends "res://tests/base_test.gd"
## İNCELE'nin parayla satın alınması: kilitli başlangıç, kilitliyken işaretsiz GEÇME, satın alma, özet düğmesi.

const MAIN_SCENE := "res://scenes/main.tscn"


func _new_main() -> Control:
	load("res://scripts/logic/save_system.gd").delete()  # önceki main'in gün sonu kaydı yeni oyunu etkilemesin
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


func _arrive(main: Control) -> void:
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main._on_vehicle_arrived()


## Mevcut aracı bilerek ihlalli (plaka uyuşmaz) ya da temiz yapar.
func _force_case(main: Control, faulty: bool) -> void:
	var c: VehicleCase = main.day.current_case()
	c.bill_plate = c.permit_plate if not faulty else "99 ZZZ 999"


func test_career_starts_locked_and_buy_rules() -> void:
	var c := CareerState.new()
	c.new_game()
	assert_false(c.inspect_unlocked)
	c.money = GameData.INSPECT_PRICE - 1
	assert_false(c.can_buy_inspect())
	assert_false(c.buy_inspect())
	assert_eq(c.money, GameData.INSPECT_PRICE - 1)
	c.money = GameData.INSPECT_PRICE + 25
	assert_true(c.can_buy_inspect())
	assert_true(c.buy_inspect())
	assert_eq(c.money, 25)
	assert_true(c.inspect_unlocked)
	assert_false(c.buy_inspect(), "ikinci kez alınmaz")
	assert_eq(c.money, 25)
	c.next_day()
	assert_true(c.inspect_unlocked, "kilit kariyer boyunca açık kalır")
	c.new_game()
	assert_false(c.inspect_unlocked, "yeni oyun kilidi sıfırlar")
	assert_eq(c.inspect_bought_day, 0)


func test_cannot_buy_when_game_over() -> void:
	var c := CareerState.new()
	c.new_game()
	c.money = 500
	c.game_over = true
	assert_false(c.buy_inspect())


func test_locked_inspect_button_and_space() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	assert_false(main.career.inspect_unlocked)
	_arrive(main)
	assert_true(wa.inspect_button.disabled)
	assert_eq(wa.inspect_button.text, "İNCELE (kilitli)")
	wa.toggle_inspect()
	assert_false(wa.inspect.inspect_on, "kilitliyken Space çalışmaz")
	wa.set_inspect(true)
	assert_false(wa.inspect.inspect_on)
	assert_eq(wa.hint_label.text, "", "kilitliyken GEÇME ipucu yazısı yok")
	assert_true(wa.reject_stamp.enabled, "GEÇME doğrudan verilebilir")
	_free_main(main)


func test_locked_reject_faulty_is_correct() -> void:
	var main := _new_main()
	_arrive(main)
	_force_case(main, true)
	main.work_area.decide_by_stamps(false)
	assert_eq(main.day.correct_count, 1)
	assert_eq(main.day.wrong_count, 0)
	_free_main(main)


func test_locked_reject_clean_is_wrong() -> void:
	var main := _new_main()
	_arrive(main)
	_force_case(main, false)
	main.work_area.decide_by_stamps(false)
	assert_eq(main.day.wrong_count, 1)
	assert_eq(main.day.warning_count, 1)
	_free_main(main)


func test_unlocked_keeps_old_behavior() -> void:
	var main := _new_main()
	main.career.inspect_unlocked = true
	main._start_day()
	var wa: WorkArea = main.work_area
	_arrive(main)
	assert_false(wa.inspect_button.disabled)
	assert_false(wa.reject_stamp.enabled, "açıkken GEÇME işaret ister")
	assert_eq(wa.hint_label.text, WorkArea.HINT_REJECT)
	wa.toggle_inspect()
	assert_true(wa.inspect.inspect_on)
	_free_main(main)


func _finish_day_with_money(main: Control, money_before_end: int) -> void:
	main.career.money = money_before_end
	main.day.minutes = GameData.DAY_END_MINUTES
	main.day.tick(1.0)
	main._show_summary()


func test_summary_buy_button_states_and_purchase() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	# yetersiz para: gün sonu geliri 0, gider 40 düşer -> 0 + (50-40) = 10 ₺
	_finish_day_with_money(main, 50)
	assert_true(wa.is_summary_visible())
	assert_true(wa.buy_button.disabled)
	assert_true(wa.buy_label.text.contains("eksik"))
	assert_true(wa.buy_label.text.contains(str(GameData.INSPECT_PRICE - main.career.money)))
	wa.buy_button.pressed.emit()
	assert_false(main.career.inspect_unlocked, "devre dışı düğme satın aldırmaz")
	_free_main(main)

	main = _new_main()
	wa = main.work_area
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	_finish_day_with_money(main, GameData.INSPECT_PRICE + 80)
	var after_expense: int = main.career.money
	assert_false(wa.buy_button.disabled)
	wa.buy_button.pressed.emit()
	assert_true(main.career.inspect_unlocked)
	assert_eq(main.career.money, after_expense - GameData.INSPECT_PRICE)
	assert_true(wa.buy_button.disabled)
	assert_eq(wa.buy_button.text, "İNCELE alındı")
	assert_true(wa.career_label.text.contains("Toplam para: %d" % main.career.money))
	assert_true(wa.inspect_unlocked)
	# sonraki gün: açık, bültende kurulum notu
	wa.restart_button.pressed.emit()
	assert_true(main.career.day_number == 2)
	assert_true(wa.inspect_unlocked)
	assert_true(wa.bulletin_body.text.contains("kuruldu"))
	_free_main(main)


func test_bulletin_announces_purchase_when_locked() -> void:
	var main := _new_main()
	assert_true(main.work_area.bulletin_body.text.contains("satın alınabilir"))
	_free_main(main)


func test_no_buy_on_end_screen() -> void:
	var main := _new_main()
	main.career.money = -100
	main.career.consecutive_negative_days = 1
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main.day.minutes = GameData.DAY_END_MINUTES
	main.day.tick(1.0)
	main._show_summary()
	assert_true(main.work_area.is_end_visible())
	assert_false(main.work_area.is_summary_visible())
	assert_false(main.career.buy_inspect())
	_free_main(main)
