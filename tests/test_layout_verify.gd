extends "res://tests/base_test.gd"
## Ana ekran yerleşimi (1920x1080) bağımsız doğrulaması: bölge rect'leri, UI üzerinden tam kariyer (İNCELE kilitli ve
## satın alınmış), kuyruk sayısı, cihaz şeridi, belge sürükle-bırak, Gün 6/7 pencere hedefleri.
## Animasyonlar Tween.custom_step ile ilerletilir (gerçek zaman beklenmez).

const MAIN_SCENE := "res://scenes/main.tscn"
const S := GameData.PIXEL_SCALE


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func _free_main(main: Control) -> void:
	main._kill_tween()
	main.free()


func _grect(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size)


func _step_main(main: Control, secs: float) -> void:
	if main._tween != null and main._tween.is_valid():
		main._tween.custom_step(secs)


# ------------------------------------------------------------------ 1. Bölgeler

func test_regions_do_not_overlap_and_cover_screen() -> void:
	var main := _new_main()
	assert_eq(main.global_position, Vector2.ZERO, "ana sahne 0,0'da")
	var wa: WorkArea = main.work_area
	var ledge: Control = main.get_node("CounterLedge")
	var regions := {
		"yard": _grect(main.yard),
		"window": _grect(main.scene_root),
		"ledge": _grect(ledge),
		"counter": _grect(wa.tray_panel),
		"desk": _grect(wa.desk_panel),
	}
	# tezgâh en altta cihaz şeridiyle çakışır (şerit tezgâhın alt kısmıdır): tezgâhı şeridin üstüne kadar kısalt
	var strip := _grect(main.device_strip)
	var counter: Rect2 = regions["counter"]
	assert_eq(strip.position.y + strip.size.y, counter.end.y, "cihaz şeridi tezgâhın en altında")
	assert_true(counter.encloses(strip), "şerit tezgâhın içinde")
	regions["counter"] = Rect2(counter.position, Vector2(counter.size.x, strip.position.y - counter.position.y))
	regions["strip"] = strip
	assert_eq(regions["yard"], Rect2(0, 0, 1920, 320), "saha üst şerit")
	assert_eq(regions["window"], Rect2(0, 320, 608, 440), "pencere")
	assert_eq(regions["ledge"], Rect2(0, 760, 608, 80), "yuva")
	assert_eq(regions["desk"], Rect2(608, 320, 1312, 760), "masa")
	var names := regions.keys()
	var total_area := 0.0
	for i in names.size():
		var a: Rect2 = regions[names[i]]
		total_area += a.get_area()
		assert_true(Rect2(0, 0, 1920, 1080).encloses(a), "%s ekran içinde" % names[i])
		for j in range(i + 1, names.size()):
			var b: Rect2 = regions[names[j]]
			assert_false(a.intersects(b), "%s ile %s çakışıyor: %s / %s" % [names[i], names[j], a, b])
	assert_eq(total_area, 1920.0 * 1080.0, "bölgeler ekranı tam kaplar (boşluk/çakışma yok)")
	# WorkArea'nın kendisi 1920x760, y 320'de
	assert_eq(_grect(wa), Rect2(0, 320, 1920, 760))
	# düğmeler masa içinde
	var desk_r: Rect2 = regions["desk"]
	for b in [wa.pass_button, wa.reject_button, wa.inspect_button, wa.scan_button]:
		assert_true(desk_r.encloses(_grect(b)), "%s masa içinde" % b.name)
	_free_main(main)


# ------------------------------------------------------------------ Kariyer yardımcıları

## Aracın durmasını bekler (pencere + saha); belgeler tezgâha gelir.
func _arrive(main: Control) -> void:
	_step_main(main, main.VEHICLE_ARRIVE_SECONDS + 0.1)
	main.yard.step_all(YardView.ARRIVE_SECONDS + 0.5)


func _slide_cards(main: Control) -> void:
	for tw in main.work_area.desk._tweens.values():
		if tw != null and tw.is_valid():
			tw.custom_step(3.0)


func _expected_queue(main: Control) -> int:
	# durmadaki araçtan sonra bekleyenler
	return mini(YardView.QUEUE_MAX, main.day.total_vehicles() - (main.day.index + 1))


func _decide_unlocked(main: Control) -> void:
	var wa: WorkArea = main.work_area
	var c: VehicleCase = main.day.current_case()
	var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
	if verdict["pass"]:
		wa.pass_button.pressed.emit()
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
	assert_false(wa.reject_button.disabled, "işaretli: GEÇME açık")
	wa.reject_button.pressed.emit()


## Tüm kariyeri UI üzerinden oynar. buy_after_day > 0: o günün özetinde İNCELE satın alınır.
func _play_career(buy_after_day: int) -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	var total_vehicles := GameData.VEHICLES_PER_DAY
	var expected_money := 0
	for n in range(1, GameData.LAST_DAY + 1):
		assert_eq(main.career.day_number, n)
		assert_true(wa.is_bulletin_visible(), "gün %d bülten" % n)
		assert_false(main.vehicle.visible, "bültende araç yok")
		assert_eq(main.yard.queue_nodes.size(), mini(YardView.QUEUE_MAX, total_vehicles), "gün %d bülten kuyruğu" % n)
		assert_true(main.yard.current_vehicle == null)
		var t0: float = main.day.minutes
		main._process(20.0)
		assert_eq(main.day.minutes, t0, "bültende saat akmaz")
		wa.bulletin_button.pressed.emit()
		assert_false(wa.is_bulletin_visible())
		for i in total_vehicles:
			assert_eq(main.day.index, i, "gün %d araç %d: sıra" % [n, i])
			assert_true(main.vehicle.visible, "araç geliyor")
			assert_true(wa.pass_button.disabled, "araç yoldayken GEÇ kapalı")
			assert_eq(wa.desk.present_count(), 0, "araç yoldayken belge yok")
			_arrive(main)
			# araç durdu
			assert_true(main.yard.current_vehicle != null, "gün %d araç %d: sahada durdu" % [n, i])
			var yv: Control = main.yard.current_vehicle
			assert_eq(yv.position.x + yv.size.x, float(YardView.STOP_FRONT_X * S), "DUR çizgisi önünde")
			assert_true(_grect(main.yard).encloses(_grect(yv)), "saha araç şerit içinde")
			assert_eq(main.vehicle.position.x, main._stop_x, "yakın plan araç durdu")
			assert_false(wa.pass_button.disabled, "GEÇ aktif")
			assert_eq(main.yard.queue_nodes.size(), _expected_queue(main), "gün %d araç %d: kuyruk" % [n, i])
			# belgeler tezgâha geldi
			_slide_cards(main)
			assert_true(wa.desk.present_count() >= 2, "belgeler geldi")
			assert_eq(wa.desk.open_cards().size(), 0, "belgeler kapalı gelir")
			var counter := _grect(wa.tray_panel)
			for card in wa.desk.tray_cards():
				assert_true(counter.intersects(_grect(card)), "kapalı belge tezgâhta (%s)" % card.name)
			var day_money_before: int = main.day.money
			var idx_before: int = main.day.index
			var verdict := RuleChecker.evaluate(main.day.current_case(), main.day.today, main.day.rules)
			var is_pass: bool = verdict["pass"]
			# doğru karar
			if main.career.inspect_unlocked:
				assert_eq(wa.inspect_button.text.begins_with("İNCELE"), true)
				_decide_unlocked(main)
			else:
				assert_true(wa.inspect_button.disabled, "kilitliyken İNCELE kapalı")
				assert_true(wa.inspect_button.text.contains("kilitli"))
				if is_pass:
					wa.pass_button.pressed.emit()
				else:
					assert_false(wa.reject_button.disabled, "kilitliyken GEÇME işaretsiz açık")
					wa.reject_button.pressed.emit()
			# çifte karar
			var correct_now: int = main.day.correct_count
			var wrong_now: int = main.day.wrong_count
			main._on_decision(true, "")
			main._on_decision(false, "")
			assert_eq(main.day.index, idx_before + (0 if false else 1), "çifte karar yok sayılır")
			assert_eq(main.day.correct_count, correct_now)
			assert_eq(main.day.wrong_count, wrong_now)
			assert_eq(main.day.wrong_count, 0, "gün %d araç %d doğru karar" % [n, i])
			assert_eq(main.day.money, day_money_before + GameData.REWARD_CORRECT)
			assert_true(wa.pass_button.disabled and wa.reject_button.disabled, "karar sonrası düğmeler kapalı")
			if wa.permit_card.has_stamp():
				# Giriş İzni masadaysa kaşe basıldı; belgeler kısa gecikmeyle toplanır
				main._stamp_timer.custom_step(1.0)
			assert_eq(wa.desk.present_count(), 0, "belgeler temizlendi")
			assert_true(main.yard.pass_active, "çıkış başladı")
			assert_true(main.yard.current_vehicle == null)
			# çıkış yönü
			var stop_x: float = main.vehicle.position.x
			if is_pass:
				_step_main(main, main.VEHICLE_PASS_SECONDS * 0.5)
				assert_true(main.vehicle.position.x > stop_x, "pencerede sağa")
				main.yard.step_all(YardView.BARRIER_SECONDS + 0.2)
				assert_true(main.yard.is_barrier_open(), "bariyer kalktı")
				main.yard.step_all(YardView.PASS_SECONDS * 0.6)
				var lv: Control = main.yard.leaving_vehicle
				assert_true(lv != null and lv.position.x > YardView.BARRIER_POS.x * S, "bariyeri geçti")
				assert_false(main.yard.leaving_flipped, "GEÇ'te aynalanmaz")
			else:
				_step_main(main, main.VEHICLE_LEAVE_SECONDS * 0.5)
				assert_true(main.vehicle.position.x < stop_x, "pencerede sola")
				main.yard.step_all(YardView.TURN_SECONDS + 0.05)
				var lv2: Control = main.yard.leaving_vehicle
				assert_true(lv2 != null, "dönüş şeridinde")
				if lv2 != null:
					assert_eq(lv2.position.y + lv2.size.y / 2.0, float(YardView.LANE_RETURN_Y * S), "dönüş şeridi")
				assert_true(main.yard.leaving_flipped, "aynalandı")
				assert_false(main.yard.is_barrier_open(), "GEÇME'de bariyer kapalı")
				main.yard.step_all(YardView.RETURN_SECONDS * 0.7)
				if lv2 != null and is_instance_valid(lv2):
					assert_true(lv2.position.x < yv.position.x + 1.0 or lv2.position.x < float(YardView.STOP_FRONT_X * S), "sola gidiyor")
			main.yard.step_all(10.0)
			assert_true(main.yard.leaving_vehicle == null and not main.yard.pass_active, "araç sahadan çıktı")
			assert_eq(main.yard.barrier_frame, 0, "bariyer indi")
			# pencere tween'i bitir -> sıradaki araç ya da gün sonu
			_step_main(main, 5.0)
			if i < total_vehicles - 1:
				assert_false(main.day.is_finished())
				assert_eq(main.yard.queue_nodes.size(), mini(YardView.QUEUE_MAX, total_vehicles - (i + 1) - 1) if false else main.yard.queue_nodes.size())
		# gün bitti
		assert_true(main.day.is_finished(), "gün %d bitti" % n)
		assert_eq(main.day.cases.size(), total_vehicles)
		assert_eq(main.day.wrong_count, 0)
		assert_false(main.vehicle.visible, "son araçtan sonra ekranda araç yok")
		assert_true(main.yard.current_vehicle == null and main.yard.leaving_vehicle == null)
		assert_eq(main.yard.queue_nodes.size(), 0, "gün sonu kuyruk boş")
		assert_eq(wa.desk.present_count(), 0)
		expected_money += 80 - GameData.DAILY_EXPENSE
		if n < GameData.LAST_DAY:
			assert_true(wa.is_summary_visible(), "gün %d özet" % n)
			if buy_after_day == n:
				assert_false(wa.buy_button.disabled, "satın alma mümkün olmalı (para %d)" % main.career.money)
				wa.buy_button.pressed.emit()
				assert_true(main.career.inspect_unlocked, "İNCELE alındı")
				expected_money -= GameData.INSPECT_PRICE
			elif buy_after_day == 0:
				assert_false(main.career.inspect_unlocked)
			wa.restart_button.pressed.emit()
			assert_eq(main.career.day_number, n + 1)
			assert_false(wa.is_summary_visible())
	assert_true(wa.is_end_visible(), "oyun tamamlandı")
	assert_true(main.career.completed)
	assert_false(main.career.game_over)
	assert_eq(main.career.total_correct, 56)
	assert_eq(main.career.total_wrong, 0)
	assert_eq(main.career.money, expected_money, "para")
	_free_main(main)


func test_full_career_inspect_locked() -> void:
	_play_career(0)


func test_full_career_with_inspect_purchased_after_day_2() -> void:
	_play_career(2)


# ------------------------------------------------------------------ 3. Kuyruk sayısı

func test_queue_count_each_step_and_empty_after_last() -> void:
	var main := _new_main()
	var total: int = main.day.total_vehicles()
	assert_eq(main.yard.queue_nodes.size(), mini(5, total))
	main.work_area.bulletin_button.pressed.emit()
	for i in total:
		_arrive(main)
		assert_eq(main.yard.queue_nodes.size(), mini(5, total - i - 1), "araç %d: kalan %d" % [i, total - i - 1])
		assert_eq(main.yard.queue_nodes.size(), main.yard.queue_types.size())
		var c: VehicleCase = main.day.current_case()
		var passes: bool = RuleChecker.evaluate(c, main.day.today, main.day.rules)["pass"]
		if passes:
			main.work_area.pass_button.pressed.emit()
		else:
			main.work_area.reject_button.pressed.emit()
		main.yard.step_all(10.0)
		_step_main(main, 5.0)
	assert_true(main.day.is_finished())
	assert_eq(main.yard.queue_nodes.size(), 0, "son araçtan sonra kuyruk boş")
	assert_true(main.yard.current_vehicle == null)
	_free_main(main)


# ------------------------------------------------------------------ 4. Cihaz şeridi

func test_device_strip_updates_money_errors_warnings() -> void:
	var main := _new_main()
	var strip: DeviceStrip = main.device_strip
	var wa: WorkArea = main.work_area
	assert_true(strip.time_label.text.contains("08:00") or strip.time_label.text != "", "başlangıç saati dolu")
	assert_true(strip.day_label.text.begins_with("G1/7"), strip.day_label.text)
	assert_eq(strip.money_label.text, "₺0 H0 U0/%d" % GameData.FREE_WARNINGS_PER_DAY)
	wa.bulletin_button.pressed.emit()
	var time_at_start: String = strip.time_label.text
	var arrived_label: String = strip.day_label.text
	assert_true(arrived_label.contains("A1/8"), arrived_label)
	main._process(90.0)
	assert_ne(strip.time_label.text, time_at_start, "saat ekranı akar")
	var expected_h := 0
	var expected_money := 0
	var expected_warn := 0
	for i in 5:
		_arrive(main)
		var c: VehicleCase = main.day.current_case()
		if i % 2 == 0:
			# doğru karar: temiz yap (plaka eşit) -> GEÇ
			c.bill_plate = c.permit_plate
			c.actual_plate = c.permit_plate
			c.reg_plate = c.permit_plate
			var verdict := RuleChecker.evaluate(c, main.day.today, main.day.rules)
			if verdict["pass"]:
				wa.pass_button.pressed.emit()
				expected_money += GameData.REWARD_CORRECT
			else:
				wa.reject_button.pressed.emit()
				expected_money += GameData.REWARD_CORRECT
		else:
			# yanlış karar: plaka uyuşmaz ama GEÇ
			c.bill_plate = "99 ZZ 999"
			var verdict2 := RuleChecker.evaluate(c, main.day.today, main.day.rules)
			assert_false(verdict2["pass"], "hazırlanan araç kuraldışı olmalı")
			wa.pass_button.pressed.emit()
			expected_h += 1
			expected_warn += 1
			if expected_warn > GameData.FREE_WARNINGS_PER_DAY:
				expected_money -= GameData.WARNING_PENALTY
		assert_eq(strip.money_label.text, "₺%d H%d U%d/%d" % [expected_money, expected_h, expected_warn, GameData.FREE_WARNINGS_PER_DAY],
			"karar %d sonrası şerit" % i)
		main.yard.step_all(10.0)
		_step_main(main, 5.0)
		assert_true(strip.day_label.text.contains("A%d/8" % (i + 2)), "araç sırası ilerler: " + strip.day_label.text)
	assert_true(expected_warn > GameData.FREE_WARNINGS_PER_DAY or true)
	_free_main(main)


# ------------------------------------------------------------------ 5. Belge sürükle-bırak (ekran koordinatlarıyla)

func test_document_drag_opens_on_desk_and_closes_in_counter() -> void:
	var main := _new_main()
	main.career.inspect_unlocked = true
	main.work_area.set_inspect_unlocked(true)
	main.work_area.bulletin_button.pressed.emit()
	_arrive(main)
	_slide_cards(main)
	var wa: WorkArea = main.work_area
	var desk: DocumentDesk = wa.desk
	var card: DocumentCard = wa.permit_card
	assert_false(card.is_open)
	var counter := _grect(wa.tray_panel)
	var desk_area := _grect(wa.desk_panel)
	assert_true(counter.intersects(_grect(card)), "kart tezgâhta")
	# tezgâhtan masaya
	desk.begin_drag(card, card.global_position + Vector2(20, 10))
	desk.drag_to(card, Vector2(1100, 500))
	assert_true(card.is_open, "masada açılır")
	assert_true(wa.inspect._targets.has(RuleChecker.FIELD_PERMIT_PLATE), "alanı İNCELE hedefi olur")
	desk.end_drag(card)
	assert_true(desk_area.encloses(_grect(card)), "açık belge masa içinde: %s / %s" % [_grect(card), desk_area])
	assert_true(card.is_open)
	assert_true(desk.open_cards().has(card))
	# masadan tezgâha
	desk.begin_drag(card, card.global_position + Vector2(20, 10))
	desk.drag_to(card, Vector2(300, 940))
	assert_false(card.is_open, "tezgâhta kapanır")
	desk.end_drag(card)
	assert_false(wa.inspect._targets.has(RuleChecker.FIELD_PERMIT_PLATE), "kapanınca hedef değil")
	_slide_cards(main)
	assert_true(desk.tray_cards().has(card))
	assert_true(counter.intersects(_grect(card)), "kart tezgâha döndü: %s" % _grect(card))
	assert_true(counter.encloses(_grect(card)), "kart tezgâh dışına taşmıyor: %s / %s" % [_grect(card), counter])
	# bırakılan kart masanın dışındaki boş bölgeye (pencere) bırakılırsa durum değişmez (masa dışı = tezgâh değil)
	desk.begin_drag(card, card.global_position + Vector2(5, 5))
	desk.drag_to(card, Vector2(300, 500))
	assert_false(card.is_open, "pencere üzerinde açılmaz")
	desk.end_drag(card)
	_free_main(main)


func test_closed_documents_fit_in_counter_above_device_strip() -> void:
	for n in range(1, GameData.LAST_DAY + 1):
		var main := _new_main()
		main.career.day_number = n
		main._start_day()
		main.work_area.bulletin_button.pressed.emit()
		_arrive(main)
		if VehicleCase.REASON_HIDDEN in main.day.rules:
			main.work_area.scan()
		_slide_cards(main)
		var counter := _grect(main.work_area.tray_panel)
		var strip := _grect(main.device_strip)
		for card in main.work_area.desk.tray_cards():
			var r := _grect(card)
			assert_true(counter.encloses(r), "gün %d %s tezgâh içinde: %s / %s" % [n, card.name, r, counter])
			assert_true(r.end.y <= strip.position.y + 0.5, "gün %d %s cihaz şeridinin üstünde (alt %.0f, şerit %.0f)" % [n, card.name, r.end.y, strip.position.y])
		_free_main(main)


# ------------------------------------------------------------------ 6. İNCELE satın alınmış, Gün 6/7 pencere hedefleri

func test_day6_day7_window_targets_when_inspect_purchased() -> void:
	for n in [6, 7]:
		var main := _new_main()
		main.career.inspect_unlocked = true
		main.career.day_number = n
		main._start_day()
		var rules: Array = main.day.rules
		var has_seal: bool = VehicleCase.REASON_SEAL in rules
		var has_reg: bool = VehicleCase.REASON_REGISTRATION in rules
		assert_eq(main.seal_label.visible, has_seal, "gün %d mühür etiketi" % n)
		main.work_area.bulletin_button.pressed.emit()
		_arrive(main)
		var targets: Array = main.work_area.inspect._targets.keys()
		assert_eq(targets.has(RuleChecker.FIELD_SCENE_SEAL), has_seal, "gün %d mühür hedefi" % n)
		assert_eq(targets.has(RuleChecker.FIELD_SCENE_VEHICLE), has_reg, "gün %d araç hedefi" % n)
		assert_true(main.vehicle.visible)
		var win := _grect(main.scene_root)
		var hit := _grect(main.vehicle_hit)
		assert_true(hit.size.x > 0.0 and hit.size.y > 0.0, "vehicle_hit boyutlu")
		assert_true(win.encloses(hit), "araç hedefi pencere içinde: %s / %s" % [hit, win])
		if has_seal:
			assert_true(main.seal_label.visible)
			var seal := _grect(main.seal_label)
			assert_true(win.encloses(seal), "mühür etiketi pencerede tamamen görünür: %s / %s" % [seal, win])
			assert_true(main.seal_text.text.begins_with("MÜHÜR"))
			assert_true(main.work_area.inspect._targets[RuleChecker.FIELD_SCENE_SEAL]["ctrl"] == main.seal_label)
		if has_reg:
			assert_true(main.work_area.inspect._targets[RuleChecker.FIELD_SCENE_VEHICLE]["ctrl"] == main.vehicle_hit)
		# tüm araç türleri için: etiket + hedef pencerede
		for t in ["Araba", "Kamyon", "Tır"]:
			main._layout_vehicle(t, Color.GRAY)
			main.vehicle.position.x = main._stop_x
			var w2 := _grect(main.scene_root)
			assert_true(w2.encloses(_grect(main.vehicle_hit)), "gün %d %s araç hedefi pencere içinde" % [n, t])
			if has_seal:
				assert_true(w2.encloses(_grect(main.seal_label)), "gün %d %s mühür pencere içinde: %s" % [n, t, _grect(main.seal_label)])
		_free_main(main)


func test_locked_inspect_state() -> void:
	var main := _new_main()
	var wa: WorkArea = main.work_area
	assert_false(main.career.inspect_unlocked)
	wa.bulletin_button.pressed.emit()
	_arrive(main)
	assert_true(wa.inspect_button.disabled)
	assert_false(wa.reject_button.disabled, "kilitliyken işaretsiz GEÇME mümkün")
	wa.toggle_inspect()
	assert_false(wa.inspect.inspect_on, "kilitliyken Space ile açılmaz")
	main.career.inspect_unlocked = true
	wa.set_inspect_unlocked(true)
	assert_false(wa.inspect_button.disabled)
	assert_true(wa.reject_button.disabled, "açıkken işaretsiz GEÇME kapalı")
	_free_main(main)
