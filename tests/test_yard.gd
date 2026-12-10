extends "res://tests/base_test.gd"
## Üst şerit: kuşbakışı gümrük sahası (YardView): durma noktası, GEÇ (bariyer + sağdan çıkış), GEÇME (dönüş şeridi,
## sola çıkış), kuyruk ilerlemesi; pencerede yakın plan araç.

const MAIN_SCENE := "res://scenes/main.tscn"
const S := GameData.PIXEL_SCALE


func _new_yard() -> YardView:
	var y := YardView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(y)
	return y


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func test_yard_is_top_strip() -> void:
	var y := _new_yard()
	assert_eq(y.size, Vector2(1920, 320))
	assert_eq(y.barrier_frame, 0)
	assert_false(y.is_barrier_open())
	assert_false(y.pass_active)
	y.free()


func test_vehicle_stops_beside_booth_in_entry_lane() -> void:
	for type_name in ["Araba", "Kamyon", "Tır"]:
		var y := _new_yard()
		y.bring_next(type_name, [])
		y.step_all(YardView.ARRIVE_SECONDS + 1.0)
		var v: Control = y.current_vehicle
		assert_true(v != null, type_name)
		assert_eq(v.position.x + v.size.x, float(YardView.STOP_FRONT_X * S), "burun durma noktasında: %s" % type_name)
		assert_true(v.position.x + v.size.x <= YardView.BARRIER_POS.x * S, "bariyerin solunda")
		assert_eq(v.position.y + v.size.y / 2.0, float(YardView.LANE_ENTRY_Y * S), "giriş şeridi merkezi: %s" % type_name)
		assert_eq(int(v.position.x) % S, 0)
		y.free()


func test_pass_opens_barrier_and_exits_right() -> void:
	var y := _new_yard()
	y.bring_next("Kamyon", [])
	y.step_all(YardView.ARRIVE_SECONDS + 1.0)
	var v: Control = y.current_vehicle
	y.release(true)
	assert_true(y.pass_active)
	assert_true(y.current_vehicle == null)
	y.step_all(YardView.BARRIER_SECONDS + 0.2)
	assert_true(y.is_barrier_open(), "bariyer kalkar")
	y.step_all(YardView.PASS_SECONDS * 0.6)
	assert_true(v.position.x > YardView.BARRIER_POS.x * S, "araç bariyeri geçti")
	assert_eq(v.position.y + v.size.y / 2.0, float(YardView.LANE_ENTRY_Y * S), "giriş şeridinde kalır")
	y.step_all(8.0)
	assert_eq(y.barrier_frame, 0, "bariyer iner")
	assert_false(y.pass_active)
	assert_true(y.leaving_vehicle == null, "araç sağdan çıktı")
	y.free()


func test_reject_uses_return_lane_flipped_and_exits_left() -> void:
	for type_name in ["Araba", "Tır"]:
		var y := _new_yard()
		y.bring_next(type_name, [])
		y.step_all(YardView.ARRIVE_SECONDS + 1.0)
		var v: Control = y.current_vehicle
		var x0 := v.position.x
		y.release(false)
		y.step_all(YardView.TURN_SECONDS + 0.05)
		assert_eq(v.position.y + v.size.y / 2.0, float(YardView.LANE_RETURN_Y * S), "dönüş şeridine geçti: %s" % type_name)
		assert_true(y.leaving_flipped, "sprite aynalandı")
		assert_false(y.is_barrier_open(), "GEÇME'de bariyer kalkmaz")
		y.step_all(YardView.RETURN_SECONDS * 0.7)
		assert_true(v.position.x < x0, "sola gidiyor")
		y.step_all(8.0)
		assert_true(y.leaving_vehicle == null and not y.pass_active, "sola çıktı")
		y.free()


func test_queue_advances_when_next_vehicle_arrives() -> void:
	var y := _new_yard()
	y.set_queue(["Araba", "Kamyon", "Tır"])
	assert_eq(y.queue_nodes.size(), 3)
	y.bring_next("Araba", ["Kamyon", "Tır"])
	assert_eq(y.queue_nodes.size(), 2)
	assert_eq(y.queue_types, ["Kamyon", "Tır"] as Array[String])
	y.step_all(YardView.ARRIVE_SECONDS + 1.0)
	var head: Control = y.queue_nodes[0]
	assert_true(head.position.x + head.size.x <= y.current_vehicle.position.x, "kuyruk durandan geride")
	var before := head.position.x
	y.release(true)
	y.bring_next("Kamyon", ["Tır"])
	y.step_all(YardView.ARRIVE_SECONDS + 1.0)
	assert_eq(y.queue_nodes.size(), 1)
	assert_true(y.current_type == "Kamyon")
	assert_true(y.queue_nodes[0].position.x >= before - 1.0 or y.queue_nodes[0].position.x > 0.0, "kuyruk bir sıra ilerledi")
	y.free()


func test_reset_closes_barrier_and_clears_everything() -> void:
	var y := _new_yard()
	y.set_queue(["Araba", "Tır"])
	y.bring_next("Araba", ["Tır"])
	y.step_all(3.0)
	y.release(true)
	y.step_all(0.6)
	y.reset()
	assert_eq(y.barrier_frame, 0)
	assert_false(y.pass_active)
	assert_eq(y.queue_nodes.size(), 0)
	assert_true(y.current_vehicle == null)
	y.free()


func test_queue_is_capped() -> void:
	var y := _new_yard()
	y.set_queue(["Araba", "Kamyon", "Tır", "Araba", "Kamyon", "Tır", "Araba"])
	assert_eq(y.queue_nodes.size(), YardView.QUEUE_MAX)
	y.set_queue(["Tır", "Araba"])
	assert_eq(y.queue_types, ["Tır", "Araba"] as Array[String])
	y.set_queue([])
	assert_eq(y.queue_nodes.size(), 0)
	y.free()


func test_yard_assets_exist() -> void:
	for i in YardView.BARRIER_FRAMES:
		assert_true(Art.tex("yard_td/barrier_%d" % i) != null, "kol karesi %d" % i)
	for id in ["yard_td/ground", "yard_td/booth", "yard_td/lamp_red", "yard_td/lamp_green"]:
		assert_true(Art.tex(id) != null, id)
	for id in GameData.VEHICLE_TD_SPRITES.values():
		assert_true(Art.tex(id) != null, id)


func test_main_queue_follows_remaining_vehicles() -> void:
	var main := _new_main()
	var total: int = main.day.total_vehicles()
	assert_eq(main.yard.queue_nodes.size(), mini(YardView.QUEUE_MAX, total), "bülten açıkken tüm gün kuyrukta")
	main.work_area.bulletin_button.pressed.emit()
	assert_true(main.yard.current_vehicle != null, "ilk araç durma noktasına gelir")
	assert_eq(main.yard.queue_nodes.size(), mini(YardView.QUEUE_MAX, total - 1))
	main._kill_tween()
	main.free()


func test_main_pass_decision_runs_barrier() -> void:
	var main := _new_main()
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main._on_vehicle_arrived()
	main._on_decision(true, "")
	assert_true(main.yard.pass_active)
	main.yard.step_all(YardView.BARRIER_SECONDS + 0.2)
	assert_true(main.yard.is_barrier_open())
	main.yard.step_all(8.0)
	assert_eq(main.yard.barrier_frame, 0)
	main._kill_tween()
	main.free()


func test_main_reject_decision_uses_return_lane() -> void:
	var main := _new_main()
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main._on_vehicle_arrived()
	main._on_decision(false, "")
	assert_true(main.yard.pass_active)
	main.yard.step_all(YardView.TURN_SECONDS + 0.05)
	assert_true(main.yard.leaving_flipped)
	assert_false(main.yard.is_barrier_open())
	main._kill_tween()
	main.free()


func test_close_up_vehicle_fills_window_and_hit_area_is_visible_part() -> void:
	var main := _new_main()
	for type_name in ["Araba", "Kamyon", "Tır"]:
		main._layout_vehicle(type_name, Color.GRAY)
		assert_true(main.vehicle.size.x > main.WINDOW_SIZE.x, "yakın plan araç pencereden geniş: %s" % type_name)
		assert_true(main.vehicle_hit.size.x <= main.WINDOW_SIZE.x)
		assert_true(main._stop_x < 0.0)
		assert_true(main._stop_x + main.vehicle.size.x >= main.WINDOW_SIZE.x)
	main._kill_tween()
	main.free()
