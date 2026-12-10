extends "res://tests/base_test.gd"
## "Doğru belgeye kaşe": StampRules tablosu, kaşe nesnesinin sürükle-bırakı, karar akışı, usul hatası, kilitler, kariyer.

const MAIN_SCENE := "res://scenes/main.tscn"


func _new_main(day_number: int = 1, inspect: bool = false) -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.career.day_number = day_number
	main.career.inspect_unlocked = inspect
	main.work_area.set_inspect_unlocked(inspect)
	main._start_day()
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


## Bülteni kapatır, aracı durdurur. type verilirse aracın türü değiştirilir (kaşe kuralı türe bağlı).
func _arrive(main: Control, type: String = "") -> void:
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	if type != "":
		main.day.current_case().vehicle_type = type
	main._on_vehicle_arrived()


## Mevcut aracı bilerek ihlalli (plaka uyuşmaz) ya da kesin temiz bir vakayla değiştirir; belgeleri yeniden getirir.
func _force_case(main: Control, faulty: bool) -> void:
	var old: VehicleCase = main.day.current_case()
	var gen := CaseGenerator.new(11, main.day.today, main.day.rules)
	var c := gen.generate_case(VehicleCase.REASON_PLATE if faulty else CaseGenerator.MODE_CLEAN)
	c.vehicle_type = old.vehicle_type
	main.day.cases[main.day.index] = c
	var wa: WorkArea = main.work_area
	wa.clear_cards()
	wa.show_case(c, main.day.rules, main.day.today)
	wa.set_stamps_enabled(true)



# ------------------------------------------------------------------ StampRules

func test_stamp_rules_table() -> void:
	var cases := [
		# gün, tür, fiş var mı -> beklenen
		[1, "Araba", false, ["permit"]],
		[1, "Kamyon", false, ["permit"]],
		[1, "Tır", false, ["permit"]],
		[2, "Araba", false, ["permit"]],
		[2, "Kamyon", false, ["bill"]],
		[2, "Tır", false, ["bill"]],
		[3, "Kamyon", false, ["bill"]],
		[4, "Araba", true, ["permit", "slip"]],
		[4, "Kamyon", true, ["bill", "slip"]],
		[4, "Tır", true, ["bill", "slip"]],
		[7, "Araba", true, ["permit", "slip"]],
		[7, "Tır", true, ["bill", "slip"]],
		[4, "Araba", false, ["permit"]],  # fiş masaya gelmiyorsa kaşelenmez
	]
	for row in cases:
		var got := StampRules.required_docs(row[0], row[1], row[2])
		assert_eq(got, row[3] as Array[String], "gün %d %s fiş=%s" % [row[0], row[1], row[2]])
	for d in range(1, 8):
		for t in ["Araba", "Kamyon", "Tır"]:
			var docs := StampRules.required_docs(d, t, true)
			assert_false("reg" in docs or "rules" in docs or "xray" in docs, "Ruhsat/Kurallar/X-Ray hiç kaşelenmez")
			assert_false(docs.is_empty())


func test_stamp_flags_come_from_day_resources() -> void:
	for d in range(1, 8):
		var dr := DayRules.load_day(d)
		assert_eq(dr.stamp_by_type, d >= 2, "gün %d stamp_by_type" % d)
		assert_eq(dr.stamp_slip, d >= 4, "gün %d stamp_slip" % d)
		assert_true(dr.bulletin_text.contains("aşe"), "gün %d bülteni kaşe kuralını anlatır" % d)
	assert_eq(StampRules.procedure_error_text(["bill"]), "Usul hatası: bu araçta Konşimento kaşelenir")
	assert_eq(StampRules.describe(["permit", "slip"]), "Giriş İzni ve Tartı Fişi")
	assert_eq(StampRules.booklet_lines(1).size(), 1)
	assert_eq(StampRules.booklet_lines(2).size(), 2)
	assert_eq(StampRules.booklet_lines(4).size(), 3)


func test_rules_booklet_shows_stamp_lines() -> void:
	var main := _new_main(4)
	_arrive(main)
	var wa: WorkArea = main.work_area
	wa.open_all_documents()
	var texts: Array[String] = []
	for l in wa.rules_card.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	var all := "\n".join(texts)
	assert_true(all.contains("Kaşe (Araba): Giriş İzni"), all)
	assert_true(all.contains("Kaşe (Kamyon, Tır): Konşimento"))
	assert_true(all.contains("Tartı Fişi de kaşelenir"))
	_free_main(main)


# ------------------------------------------------------------------ Karar akışı

func test_pass_stamp_on_required_docs_completes_decision() -> void:
	var main := _new_main(2)
	_arrive(main, "Kamyon")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	assert_eq(wa.required_docs(), ["bill"] as Array[String])
	wa.desk.open_all()
	assert_true(wa.stamp_card(wa.bill_card, true))
	if GameData.SEAL_FEATURE:
		assert_false(main._leaving, "kamyon GEÇ: plomba bekleniyor")
		assert_true(wa.attach_seal(wa.seal_series()))
	assert_true(main._leaving, "gereken belge kaşelendi: karar tamamlandı")
	assert_eq(main.day.correct_count, 1)
	assert_eq(main.day.wrong_count, 0)
	assert_false(wa.pass_stamp.enabled or wa.reject_stamp.enabled, "karar sonrası kaşeler pasif")
	_free_main(main)


func test_reject_stamp_locked_inspect_correct_decision() -> void:
	var main := _new_main(2)
	_arrive(main, "Araba")
	_force_case(main, true)
	var wa: WorkArea = main.work_area
	assert_true(wa.reject_stamp.enabled, "İNCELE kilitliyken GEÇME doğrudan")
	assert_true(wa.decide_by_stamps(false))
	assert_eq(main.day.correct_count, 1)
	assert_eq(main.day.wrong_count, 0)
	assert_eq(main.day.warning_count, 0)
	_free_main(main)


func test_wrong_decision_is_judged_by_rule_checker() -> void:
	var main := _new_main(2)
	_arrive(main, "Araba")
	_force_case(main, true)
	main.work_area.decide_by_stamps(true)
	assert_eq(main.day.wrong_count, 1, "ihlalli araca GEÇ kaşesi yanlış karar")
	assert_eq(main.day.warning_count, 1)
	_free_main(main)


func test_both_docs_needed_on_slip_days() -> void:
	var main := _new_main(4)
	_arrive(main, "Tır")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	assert_eq(wa.required_docs(), ["bill", "slip"] as Array[String])
	wa.desk.open_all()
	assert_true(wa.stamp_card(wa.bill_card, true))
	assert_false(main._leaving, "Tartı Fişi kaşelenmeden karar tamamlanmaz")
	assert_true(wa.is_decision_locked())
	assert_true(wa.stamp_card(wa.slip_card, true))
	assert_false(main._leaving, "Tır GEÇ: plomba bekleniyor")
	assert_true(wa.attach_seal(wa.seal_series()))
	assert_true(main._leaving)
	assert_eq(main.day.correct_count, 1)
	_free_main(main)


func test_closed_document_drop_does_nothing() -> void:
	var main := _new_main(1)
	_arrive(main)
	var wa: WorkArea = main.work_area
	assert_false(wa.permit_card.is_open)
	var p := wa.permit_card.position + wa.permit_card.size / 2.0
	assert_false(wa.stamp_at(p, true), "tezgâhtaki kapalı belgeye kaşe basılmaz")
	assert_false(wa.stamp_card(wa.permit_card, true))
	assert_false(wa.permit_card.has_stamp())
	assert_false(wa.is_decision_locked())
	assert_false(wa.stamp_at(Vector2(700, 700), true), "boş masaya bırakmak hiçbir şey yapmaz")
	assert_false(wa.stamp_at(Vector2(100, 100), true), "pencereye bırakmak hiçbir şey yapmaz")
	assert_false(wa.is_decision_locked())
	assert_false(main._leaving)
	_free_main(main)


func test_second_stamp_on_same_document_ignored() -> void:
	var main := _new_main(4)
	_arrive(main, "Araba")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	assert_true(wa.stamp_card(wa.permit_card, true))
	assert_false(wa.stamp_card(wa.permit_card, true), "ikinci kaşe yok sayılır")
	assert_false(wa.stamp_card(wa.permit_card, false))
	assert_false(main._leaving, "fiş henüz kaşelenmedi")
	_free_main(main)


func test_opposite_stamp_locked_after_first() -> void:
	var main := _new_main(4)
	_arrive(main, "Araba")
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	assert_true(wa.pass_stamp.enabled and wa.reject_stamp.enabled)
	assert_true(wa.stamp_card(wa.permit_card, true))
	assert_true(wa.pass_stamp.enabled)
	assert_false(wa.reject_stamp.enabled, "GEÇ basıldı: GEÇME sönük")
	assert_false(wa.can_stamp(false))
	assert_false(wa.stamp_card(wa.slip_card, false), "zıt kaşe basılamaz")
	assert_false(wa.slip_card.has_stamp())
	_free_main(main)
	var m2 := _new_main(4)
	_arrive(m2, "Araba")
	m2.work_area.desk.open_all()
	assert_true(m2.work_area.stamp_card(m2.work_area.permit_card, false))
	assert_false(m2.work_area.pass_stamp.enabled, "GEÇME basıldı: GEÇ sönük")
	assert_false(m2.work_area.stamp_card(m2.work_area.slip_card, true))
	_free_main(m2)


func test_reject_stamp_needs_flag_when_inspect_open() -> void:
	var main := _new_main(1, true)
	_arrive(main)
	_force_case(main, true)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	assert_false(wa.reject_stamp.enabled, "İNCELE açık, işaret yok: GEÇME kilitli")
	assert_eq(wa.hint_label.text, WorkArea.HINT_REJECT)
	assert_false(wa.stamp_card(wa.permit_card, false), "işaretsiz GEÇME basılamaz")
	assert_false(wa.permit_card.has_stamp())
	wa.set_inspect(true)
	wa.inspect.click_field(RuleChecker.FIELD_PERMIT_PLATE)
	wa.inspect.click_field(RuleChecker.FIELD_BILL_PLATE)
	assert_true(wa.inspect.has_flags())
	assert_true(wa.reject_stamp.enabled)
	assert_true(wa.stamp_card(wa.permit_card, false))
	assert_eq(main.day.correct_count, 1, "işaretli GEÇME doğru karar")
	_free_main(main)


# ------------------------------------------------------------------ Usul hatası

func test_wrong_document_stamp_is_procedure_error() -> void:
	var main := _new_main(2)
	_arrive(main, "Kamyon")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	assert_true(wa.stamp_card(wa.permit_card, true), "kaşe izi yine de basılır")
	assert_eq(main.day.warning_count, 1, "usul hatası: uyarı +1")
	assert_eq(main.day.wrong_count, 0, "yanlış karar sayılmaz")
	assert_eq(main.day.penalty_total, 0, "ilk uyarılar cezasız")
	assert_true(wa.message_label.text.begins_with("Usul hatası: bu araçta Konşimento kaşelenir"), wa.message_label.text)
	assert_false(main._leaving, "karar henüz tamamlanmadı")
	assert_true(wa.is_decision_locked(), "yanlış belgedeki kaşe de kararı belirler")
	# gerekenleri kaşelemeye devam edince karar tamamlanır
	assert_true(wa.stamp_card(wa.bill_card, true))
	assert_true(wa.is_awaiting_seal(), "kamyon GEÇ: plomba bekleniyor")
	assert_true(wa.attach_seal(wa.seal_series()))
	assert_true(main._leaving)
	assert_eq(main.day.correct_count, 1)
	assert_eq(main.day.warning_count, 1)
	_free_main(main)


func test_procedure_error_penalized_once_per_vehicle() -> void:
	var main := _new_main(4)
	_arrive(main, "Araba")
	_force_case(main, false)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	assert_true(wa.stamp_card(wa.bill_card, true))
	assert_true(wa.stamp_card(wa.rules_card, true))
	assert_true(wa.stamp_card(wa.bill_card, true) == false)
	assert_eq(main.day.warning_count, 1, "aynı araçta tek usul hatası")
	assert_eq(main.day.mistakes.size(), 1)
	_free_main(main)


func test_procedure_error_uses_free_warnings_then_penalty() -> void:
	var d := DayState.new()
	d.start(1, [], GameData.MVP_RULES.duplicate())
	var money0 := d.money
	var r1 := d.procedure_error("Usul hatası: x")
	assert_true(r1["applied"])
	assert_eq(r1["penalty"], 0)
	assert_eq(d.money, money0)
	assert_eq(d.warning_count, 1)
	var r1b := d.procedure_error("Usul hatası: x")
	assert_false(r1b["applied"], "aynı araçta ikinci uygulanmaz")
	assert_eq(d.warning_count, 1)
	# araç ilerler; ücretsiz haklar bitince ceza
	d.submit_decision(RuleChecker.evaluate(d.current_case(), d.today, d.rules)["pass"])
	var r2 := d.procedure_error("Usul hatası: x")
	assert_true(r2["applied"])
	d.submit_decision(RuleChecker.evaluate(d.current_case(), d.today, d.rules)["pass"])
	var r3 := d.procedure_error("Usul hatası: x")
	assert_eq(r3["warning_number"], GameData.FREE_WARNINGS_PER_DAY + 1)
	assert_eq(r3["penalty"], GameData.WARNING_PENALTY)
	assert_eq(d.penalty_total, GameData.WARNING_PENALTY)
	assert_true(r3["message"].contains("₺"))
	assert_eq(d.wrong_count, 0)


# ------------------------------------------------------------------ Mürekkep konumu ve kaşe nesnesi

func test_ink_lands_near_drop_point_inside_document() -> void:
	var main := _new_main(2)
	_arrive(main, "Kamyon")
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	var card := wa.bill_card
	var inside := card.position + card.size * Vector2(0.4, 0.5)
	assert_true(wa.stamp_card(card, true, inside))
	var ink := card.stamp_rect()
	assert_true(ink.size != Vector2.ZERO)
	assert_true(Rect2(Vector2.ZERO, card.size).encloses(ink), "mürekkep belgenin içinde")
	assert_true(ink.get_center().distance_to(card.size * Vector2(0.4, 0.5)) < 2.0, "mürekkep bırakılan noktaya ortalı")
	_free_main(main)
	# köşeye bırakılırsa belge sınırına kaydırılır
	var m2 := _new_main(2)
	_arrive(m2, "Kamyon")
	m2.work_area.desk.open_all()
	var c2: DocumentCard = m2.work_area.bill_card
	assert_true(m2.work_area.stamp_card(c2, true, c2.position + c2.size - Vector2(2, 2)))
	assert_true(Rect2(Vector2.ZERO, c2.size).encloses(c2.stamp_rect()), "köşede de belgenin içinde")
	_free_main(m2)


func test_stamp_on_permit_box_hides_box() -> void:
	var main := _new_main(1)
	_arrive(main)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	var card := wa.permit_card
	var box := card.stamp_box_rect()
	assert_true(box.size != Vector2.ZERO)
	var node: Control = card.find_child("StampBox", true, false)
	assert_true(node.visible)
	assert_true(wa.stamp_card(card, true, card.position + box.get_center()))
	assert_false(node.visible, "kutunun üstüne basılınca kutu gizlenir")
	_free_main(main)


func test_stamp_tool_drag_drop_and_return_home() -> void:
	var main := _new_main(1)
	_arrive(main)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	var tool := wa.pass_stamp
	assert_true(tool.is_home())
	var home := tool.home_position
	var target := wa.permit_card.position + Vector2(200, 100)
	# fareyle tut, kağıdın üstüne sürükle ve bırak (gerçek yol: begin_drag/drag_to/end_drag)
	assert_true(tool.begin_drag(tool.global_position + Vector2(10, 10)))
	tool.drag_to(wa.global_position + target + Vector2(10, 10) - Vector2(StampTool.FACE_LOCAL.x, StampTool.FACE_LOCAL.y))
	assert_true(tool.dragging)
	assert_true(tool.position.distance_to(home) > 100.0, "kaşe fareyi izler")
	tool.end_drag()
	assert_true(wa.permit_card.has_stamp(), "bırakılan belgeye kaşe basıldı")
	assert_false(tool.dragging)
	main._leaving = false
	# yerine dönüş tween'i
	tool._tween.custom_step(2.0)
	assert_true(tool.is_home(), "kaşe nesnesi yerine döndü")
	_free_main(main)


func test_stamp_tool_drop_on_empty_desk_returns_without_effect() -> void:
	var main := _new_main(1)
	_arrive(main)
	var wa: WorkArea = main.work_area
	wa.desk.open_all()
	var tool := wa.reject_stamp
	assert_true(tool.begin_drag(tool.global_position + Vector2(5, 5)))
	tool.drag_to(wa.global_position + Vector2(300, 100))  # pencere/tezgâh bölgesi (belge yok)
	tool.end_drag()
	assert_false(wa.permit_card.has_stamp())
	assert_false(wa.is_decision_locked())
	tool._tween.custom_step(2.0)
	assert_true(tool.is_home())
	# pasifken tutulamaz
	wa.set_stamps_enabled(false)
	assert_false(tool.begin_drag(tool.global_position))
	_free_main(main)


func test_stamps_disabled_during_bulletin_and_summary() -> void:
	var main := _new_main(1)
	var wa: WorkArea = main.work_area
	assert_true(wa.is_bulletin_visible())
	assert_false(wa.pass_stamp.enabled or wa.reject_stamp.enabled, "bültende kaşeler pasif")
	_arrive(main)
	assert_true(wa.pass_stamp.enabled, "araç durunca aktif")
	main.day.finished = true
	main._show_summary()
	assert_false(wa.pass_stamp.enabled or wa.reject_stamp.enabled, "özette pasif")
	_free_main(main)


# ------------------------------------------------------------------ Kariyer

## Aracı doğru karara bağlar (kaşeyle).
func _decide_with_stamps(main: Control) -> void:
	var wa: WorkArea = main.work_area
	var c: VehicleCase = main.day.current_case()
	var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
	if verdict["pass"]:
		assert_true(wa.decide_by_stamps(true))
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
	assert_true(wa.decide_by_stamps(false))


func test_full_career_played_with_stamps() -> void:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	main.career.inspect_unlocked = true
	main.work_area.set_inspect_unlocked(true)
	for n in range(1, GameData.LAST_DAY + 1):
		assert_eq(main.career.day_number, n)
		main.work_area.bulletin_button.pressed.emit()
		for i in GameData.VEHICLES_PER_DAY:
			main._kill_tween()
			main._on_vehicle_arrived()
			var req: Array = main.work_area.required_docs()
			var type: String = main.day.current_case().vehicle_type
			assert_eq(req, StampRules.required_docs(n, type, VehicleCase.REASON_WEIGHT in main.day.rules), "gün %d gereken belgeler" % n)
			_decide_with_stamps(main)
			flush_stamp_hold(main)
			assert_eq(main.work_area.desk.present_count(), 0, "kaşeden sonra belgeler toplandı")
			main._kill_tween()
			main._on_vehicle_left()
		assert_true(main.day.is_finished(), "gün %d bitti" % n)
		assert_eq(main.day.wrong_count, 0, "gün %d hatasız" % n)
		assert_eq(main.day.warning_count, 0, "gün %d usul hatası yok" % n)
		if n < GameData.LAST_DAY:
			main.work_area.restart_button.pressed.emit()
	assert_true(main.work_area.is_end_visible())
	assert_true(main.career.completed)
	assert_eq(main.career.total_correct, 56)
	_free_main(main)
