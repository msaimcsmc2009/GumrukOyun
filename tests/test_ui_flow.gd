extends "res://tests/base_test.gd"
## Arayüz akışı (headless): bülten -> mesai -> alan hedefleri -> kararlar -> gün sonu -> oyun sonu.
## Ana sahne ağaca eklenir; animasyonlar atlanır (tween öldürülüp doğrudan çağrılar yapılır).

const MAIN_SCENE := "res://scenes/main.tscn"

const FIELDS_BY_RULE := {
	VehicleCase.REASON_PLATE: [RuleChecker.FIELD_PERMIT_PLATE, RuleChecker.FIELD_BILL_PLATE],
	VehicleCase.REASON_EXPIRED: [RuleChecker.FIELD_PERMIT_EXPIRY, RuleChecker.FIELD_RULES_DATE],
	VehicleCase.REASON_BANNED: [RuleChecker.FIELD_BILL_CARGO, RuleChecker.FIELD_RULES_BANNED],
	VehicleCase.REASON_WEIGHT: [RuleChecker.FIELD_BILL_WEIGHT, RuleChecker.FIELD_SCENE_SCALE],
	VehicleCase.REASON_HIDDEN: [RuleChecker.FIELD_XRAY_CONTENT],
	VehicleCase.REASON_SEAL: [RuleChecker.FIELD_BILL_SEAL, RuleChecker.FIELD_SCENE_SEAL],
	VehicleCase.REASON_REGISTRATION: [
		RuleChecker.FIELD_REG_PLATE, RuleChecker.FIELD_REG_TYPE, RuleChecker.FIELD_SCENE_VEHICLE],
}


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	# eski davranış testleri İNCELE'nin açık olduğunu varsayar
	main.career.inspect_unlocked = true
	main.work_area.set_inspect_unlocked(true)
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


func _targets(main: Control) -> Array:
	return main.work_area.inspect._targets.keys()


## Bülten kapanır, ilk araç durur (animasyon atlanır).
func _begin_shift_and_arrive(main: Control) -> void:
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main._on_vehicle_arrived()


func test_bulletin_blocks_clock_and_vehicle() -> void:
	var main := _new_main()
	assert_true(main.work_area.is_bulletin_visible(), "gün başında bülten açık")
	assert_false(main.vehicle.visible, "bülten açıkken araç yok")
	var t0: float = main.day.minutes
	main._process(30.0)
	assert_eq(main.day.minutes, t0, "bülten açıkken saat akmaz")
	main.work_area.bulletin_button.pressed.emit()
	assert_false(main.work_area.is_bulletin_visible())
	assert_true(main.vehicle.visible)
	main._process(30.0)
	assert_true(main.day.minutes > t0, "mesai başlayınca saat akar")
	_free_main(main)


func test_day_targets_match_active_rules() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var main := _new_main()
		main.career.day_number = n
		main._start_day()
		_begin_shift_and_arrive(main)
		var expected: Array = []
		for r in main.day.rules:
			for f in FIELDS_BY_RULE[r]:
				expected.append(f)
		if VehicleCase.REASON_HIDDEN in main.day.rules:
			assert_false(main.work_area.xray_card.visible, "gün %d: X-Ray TARA'dan önce kapalı" % n)
			main.work_area.scan()
			assert_true(main.work_area.xray_card.visible)
		# belgeler tepside kapalıyken yalnız pencere öğeleri hedeftir; açılınca belge alanları eklenir
		for t in _targets(main):
			assert_true(t in [RuleChecker.FIELD_SCENE_SEAL, RuleChecker.FIELD_SCENE_VEHICLE], "gün %d: kapalı belge alanı hedef olmamalı: %s" % [n, t])
		main.work_area.open_all_documents()
		var got := _targets(main)
		got.sort()
		expected.sort()
		assert_eq(got, expected, "gün %d alan hedefleri" % n)
		if n == 1:
			assert_eq(got.size(), 2, "1. gün yalnız iki plaka")
			assert_false(main.work_area.rules_card.visible)
			assert_false(main.work_area.scan_button.visible)
		if n == 7:
			assert_eq(got.size(), 14, "7. gün hepsi")
		_free_main(main)


func test_scan_closes_on_next_vehicle() -> void:
	var main := _new_main()
	main.career.day_number = 5
	main._start_day()
	_begin_shift_and_arrive(main)
	main.work_area.scan()
	assert_true(main.work_area.is_scanned())
	main.work_area.decide_by_stamps(true)
	flush_stamp_hold(main)
	assert_false(main.work_area.xray_card.visible, "karar sonrası X-Ray kartı kapanır")
	assert_false(main.work_area.is_scanned())
	_free_main(main)


## Bir aracı doğru karara bağlar (gerekirse İNCELE ile tutarsızlık işaretleyip GEÇME).
func _decide_correctly(main: Control) -> void:
	var wa: WorkArea = main.work_area
	var c: VehicleCase = main.day.current_case()
	var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
	if verdict["pass"]:
		wa.decide_by_stamps(true)
		return
	var reason: String = verdict["reasons"][0]
	if reason == VehicleCase.REASON_HIDDEN:
		wa.scan()
	wa.open_all_documents()
	wa.set_inspect(true)
	for pair in RuleChecker.PAIRS:
		if pair[2] == reason:
			wa.inspect.click_field(pair[0])
			wa.inspect.click_field(pair[1])
			if wa.inspect.has_flags():
				break
	assert_true(wa.inspect.has_flags(), "neden %s işaretlenebilmeli" % reason)
	wa.decide_by_stamps(false)


func test_full_career_via_ui() -> void:
	var main := _new_main()
	for n in range(1, GameData.LAST_DAY + 1):
		assert_eq(main.career.day_number, n)
		assert_true(main.work_area.is_bulletin_visible(), "gün %d bülteni" % n)
		main.work_area.bulletin_button.pressed.emit()
		for i in GameData.VEHICLES_PER_DAY:
			main._kill_tween()
			main._on_vehicle_arrived()
			_decide_correctly(main)
			main._kill_tween()
			main._on_vehicle_left()
		assert_true(main.day.is_finished(), "gün %d bitti" % n)
		assert_eq(main.day.wrong_count, 0, "gün %d hatasız" % n)
		if n < GameData.LAST_DAY:
			assert_true(main.work_area.is_summary_visible(), "gün %d özeti" % n)
			main.work_area.restart_button.pressed.emit()
	assert_true(main.work_area.is_end_visible(), "7. gün sonunda oyun tamamlandı ekranı")
	assert_true(main.career.completed)
	assert_eq(main.career.total_correct, 56)
	assert_eq(main.career.total_wrong, 0)
	assert_eq(main.career.money, 7 * (80 - GameData.DAILY_EXPENSE))
	main.work_area.end_button.pressed.emit()
	assert_eq(main.career.day_number, 1, "yeni oyun 1. günden başlar")
	assert_true(main.work_area.is_bulletin_visible())
	_free_main(main)


func test_bankruptcy_screen() -> void:
	var main := _new_main()
	main.career.money = -100
	main.career.consecutive_negative_days = 1
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main.day.finished = true
	main._show_summary()
	assert_true(main.career.game_over)
	assert_true(main.work_area.is_end_visible())
	assert_true(main.work_area.end_title.text.begins_with("İflas"))
	main.work_area.end_button.pressed.emit()
	assert_eq(main.career.money, 0)
	assert_false(main.career.game_over)
	_free_main(main)


# ------------------------------------------------------------------ Yeni yerleşim: tepsi, sürükle-bırak, Tartı Fişi



func test_documents_arrive_in_tray_closed() -> void:
	var main := _new_main()
	_begin_shift_and_arrive(main)
	var wa: WorkArea = main.work_area
	assert_true(wa.permit_card.visible and wa.bill_card.visible, "belgeler tepside")
	assert_false(wa.permit_card.is_open, "tepside kapalı")
	assert_eq(wa.desk.tray_cards().size(), 2)
	assert_eq(wa.desk.open_cards().size(), 0)
	assert_false(wa.tray_hint.visible, "belge varken 'Dosyalar gelecek' gizli")
	assert_false(wa.slip_card.visible, "ağırlık kuralı yok: Tartı Fişi gelmez")
	assert_eq(_targets(main).size(), 0, "tepsideki belge alanları hedef değil")
	main.work_area.decide_by_stamps(true)
	flush_stamp_hold(main)
	assert_eq(wa.desk.present_count(), 0, "karar sonrası belgeler temizlenir")
	assert_true(wa.tray_hint.visible)
	_free_main(main)


func test_drag_drop_between_tray_and_desk() -> void:
	var main := _new_main()
	_begin_shift_and_arrive(main)
	var wa: WorkArea = main.work_area
	var desk: DocumentDesk = wa.desk
	var card: DocumentCard = wa.permit_card
	var origin := desk.global_position
	# kartı tepsiden tut, İşlem Alanı'na sürükle, bırak
	desk.begin_drag(card, card.global_position + Vector2(20, 10))
	desk.drag_to(card, origin + Vector2(1000, 250))
	assert_true(card.is_open, "İşlem Alanı üzerinde açılır")
	assert_true(wa.inspect._targets.has(RuleChecker.FIELD_PERMIT_PLATE), "açılınca alanı hedef olur")
	desk.end_drag(card)
	_settle(desk)
	assert_true(desk.docs_rect.encloses(Rect2(card.position, card.size)), "belge alan içinde kalır")
	assert_false(desk.tray_cards().has(card))
	# uç noktaya bırakılırsa kenarlara sıkıştırılır
	desk.begin_drag(card, card.global_position + Vector2(5, 5))
	desk.drag_to(card, origin + Vector2(1900, 600))
	desk.end_drag(card)
	_settle(desk)  # bırakınca alan içine yumuşakça kayar
	assert_true(desk.docs_rect.encloses(Rect2(card.position, card.size)), "sağ-alt köşede de alan içinde")
	assert_true(card.position.x + card.size.x <= 1660.0 + 0.01, "düğme sütununa taşmaz")
	# geri tepsiye
	desk.begin_drag(card, card.global_position + Vector2(5, 5))
	desk.drag_to(card, origin + Vector2(300, 640))
	desk.end_drag(card)
	assert_false(card.is_open, "tepsiye dönünce kapanır")
	assert_false(wa.inspect._targets.has(RuleChecker.FIELD_PERMIT_PLATE), "kapanınca alan hedef değil")
	assert_true(desk.tray_cards().has(card))
	_free_main(main)


func test_clicked_document_comes_to_front_and_real_mouse_events_drag() -> void:
	var main := _new_main()
	_begin_shift_and_arrive(main)
	var wa: WorkArea = main.work_area
	wa.open_all_documents()
	var desk: DocumentDesk = wa.desk
	var first: DocumentCard = wa.permit_card
	# gerçek fare olaylarıyla (kart _gui_input) öne getirme + taşıma
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	first._gui_input(press)
	assert_eq(desk.get_child(desk.get_child_count() - 1), first, "tıklanan belge öne gelir")
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	first._gui_input(rel)
	assert_true(first.is_open)
	_free_main(main)


func test_return_to_tray_removes_flags() -> void:
	var main := _new_main()
	_begin_shift_and_arrive(main)
	var wa: WorkArea = main.work_area
	# plakaları farklı bir vaka kur: iki belge de açık, işaretle
	main.day.current_case().bill_plate = "99 ZZ 999"
	wa.show_case(main.day.current_case(), main.day.rules, main.day.today)
	wa.open_all_documents()
	wa.set_inspect(true)
	wa.inspect.click_field(RuleChecker.FIELD_PERMIT_PLATE)
	wa.inspect.click_field(RuleChecker.FIELD_BILL_PLATE)
	assert_true(wa.inspect.has_flags())
	assert_true(wa.reject_stamp.enabled)
	wa.desk.move_to_tray(wa.bill_card)
	assert_false(wa.inspect.has_flags(), "belge tepsiye dönünce o alana bağlı işaret silinir")
	assert_false(wa.reject_stamp.enabled)
	_free_main(main)


func test_weight_slip_only_on_weight_days() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var main := _new_main()
		main.career.day_number = n
		main._start_day()
		_begin_shift_and_arrive(main)
		var wa: WorkArea = main.work_area
		var has_weight: bool = VehicleCase.REASON_WEIGHT in main.day.rules
		assert_eq(wa.slip_card.visible, has_weight, "gün %d Tartı Fişi" % n)
		if has_weight:
			var c: VehicleCase = main.day.current_case()
			wa.open_all_documents()
			var field: Label = wa.slip_card.get_field_controls()[RuleChecker.FIELD_SLIP_WEIGHT]
			assert_eq(field.text, GameData.format_kg(c.actual_weight), "fişte tartılan ağırlık")
			assert_true(main.device_strip != null)
			assert_false(main.scale_platform == null, "platform her gün var")
		_free_main(main)


func test_weight_mismatch_flagged_slip_vs_bill() -> void:
	var main := _new_main()
	main.career.day_number = 4
	main._start_day()
	var found := false
	for s in range(0, 40):
		var g := CaseGenerator.new(s, main.career.today_string(), main.career.current_rules().rules)
		var c := g.generate_case(VehicleCase.REASON_WEIGHT)
		var arr: Array[VehicleCase] = [c]
		main.day.start(-1, arr, main.career.current_rules().rules, main.career.today_string())
		_begin_shift_and_arrive(main)
		var wa: WorkArea = main.work_area
		wa.open_all_documents()
		wa.set_inspect(true)
		wa.inspect.click_field(RuleChecker.FIELD_BILL_WEIGHT)
		wa.inspect.click_field(RuleChecker.FIELD_SLIP_WEIGHT)
		assert_true(wa.inspect.has_flags(), "ağırlık tutarsızlığı fiş ↔ konşimento ile işaretlenir")
		assert_eq(wa.inspect.marked_reason(), VehicleCase.REASON_WEIGHT)
		found = true
		break
	assert_true(found)
	# toleransın içinde (%5 sapma ihlal değil): tutarlı sonuç
	var ok_case := VehicleCase.new()
	ok_case.actual_weight = 10000
	ok_case.declared_weight = 10500
	var r := RuleChecker.compare(ok_case, RuleChecker.FIELD_BILL_WEIGHT, RuleChecker.FIELD_SLIP_WEIGHT, main.day.rules, main.day.today)
	assert_true(r["comparable"])
	assert_eq(r["reason"], "", "tam %5 sapma ihlal değil")
	_free_main(main)


func test_vehicle_exit_directions_and_window_clip() -> void:
	var main := _new_main()
	_begin_shift_and_arrive(main)
	assert_true(main.scene_root.clip_contents, "pencere araç dışarı taşmasın diye kırpar")
	assert_true(main.vehicle.position.x <= 0.0 and main.vehicle.position.x + main.vehicle.size.x >= main.WINDOW_SIZE.x, "yakın plan: araç durunca pencereyi doldurur")
	var stop_x: float = main.vehicle.position.x
	# GEÇ: araç sağa doğru gider
	main.work_area.decide_by_stamps(true)
	main._tween.custom_step(main.VEHICLE_PASS_SECONDS * 0.8)
	assert_true(main.vehicle.position.x > stop_x, "GEÇ aracı sağa gider")
	_free_main(main)
	# GEÇME: araç geldiği yere, sola döner
	var m2 := _new_main()
	_begin_shift_and_arrive(m2)
	var c: VehicleCase = m2.day.current_case()
	c.bill_plate = "00 XX 000"
	m2.work_area.show_case(c, m2.day.rules, m2.day.today)
	m2.work_area.open_all_documents()
	m2.work_area.set_inspect(true)
	m2.work_area.inspect.click_field(RuleChecker.FIELD_PERMIT_PLATE)
	m2.work_area.inspect.click_field(RuleChecker.FIELD_BILL_PLATE)
	var stop2: float = m2.vehicle.position.x
	m2.work_area.decide_by_stamps(false)
	m2._tween.custom_step(m2.VEHICLE_LEAVE_SECONDS * 0.8)
	assert_true(m2.vehicle.position.x < stop2, "GEÇME aracı sola geri döner")
	_free_main(m2)


## Belge kaydırma tween'lerini (bırakınca alana oturma, tepsi dizilimi) anında bitirir.
func _settle(desk: DocumentDesk) -> void:
	for tw in desk._tweens.values():
		if tw != null and tw.is_valid():
			tw.custom_step(3.0)


## Tezgâh -> masa geçişi takılmaz: sınırı geçer geçmez belge fareyle birlikte hareket eder (sert kenar yok).
func test_drag_across_boundary_follows_mouse_smoothly() -> void:
	var main := _new_main()
	_begin_shift_and_arrive(main)
	var wa: WorkArea = main.work_area
	var desk: DocumentDesk = wa.desk
	var card: DocumentCard = wa.permit_card
	var origin := desk.global_position
	desk.begin_drag(card, card.global_position + Vector2(20, 10))
	var prev_x := -INF
	# sınırın (x=608) hemen sağından adım adım sağa: her adımda belge de sağa gitmeli
	for i in 12:
		desk.drag_to(card, origin + Vector2(612 + i * 12, 300))
		assert_true(card.is_open)
		assert_true(card.position.x > prev_x + 1.0, "adım %d: belge fareyle ilerler (%.1f -> %.1f)" % [i, prev_x, card.position.x])
		prev_x = card.position.x
	desk.end_drag(card)
	_settle(desk)
	assert_true(desk.docs_rect.encloses(Rect2(card.position, card.size)), "bırakınca alan içine oturur")
	_free_main(main)
