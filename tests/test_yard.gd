extends "res://tests/base_test.gd"
## Faz 4b: gümrük sahası (YardView): bariyer, şerit lambaları, bekleyen araç kuyruğu; pencerede yakın plan araç.

const MAIN_SCENE := "res://scenes/main.tscn"


func _new_yard() -> YardView:
	var y := YardView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(y)
	return y


func _new_main() -> Control:
	var main: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(main)
	return main


func test_barrier_starts_closed_with_red_lamp() -> void:
	var y := _new_yard()
	assert_eq(y.barrier_frame, 0)
	assert_false(y.is_barrier_open())
	assert_false(y.pass_active)
	y.free()


func test_barrier_opens_then_closes_during_pass() -> void:
	for type_name in ["Araba", "Kamyon", "Tır"]:
		var y := _new_yard()
		y.pass_vehicle(type_name)
		assert_true(y.pass_active, type_name)
		y.step_pass(1.4)
		assert_true(y.is_barrier_open(), "bariyer araç geçerken açık olmalı: %s" % type_name)
		y.step_pass(6.0)
		assert_eq(y.barrier_frame, 0, "bariyer geçişten sonra inmeli: %s" % type_name)
		assert_false(y.pass_active)
		y.free()


func test_reset_closes_barrier_and_clears_queue() -> void:
	var y := _new_yard()
	y.set_queue(["Araba", "Tır"])
	y.pass_vehicle("Kamyon")
	y.step_pass(1.4)
	y.reset()
	assert_eq(y.barrier_frame, 0)
	assert_false(y.pass_active)
	assert_eq(y.queue_nodes.size(), 0)
	y.free()


func test_queue_is_capped() -> void:
	var y := _new_yard()
	y.set_queue(["Araba", "Kamyon", "Tır", "Araba", "Kamyon", "Tır", "Araba"])
	assert_eq(y.queue_nodes.size(), YardView.QUEUE_MAX)
	y.set_queue(["Tır", "Araba"])
	assert_eq(y.queue_nodes.size(), 2)
	assert_eq(y.queue_types, ["Tır", "Araba"] as Array[String])
	y.set_queue([])
	assert_eq(y.queue_nodes.size(), 0)
	y.free()


func test_yard_assets_exist() -> void:
	for i in YardView.BARRIER_FRAMES:
		assert_true(Art.tex("yard/barrier_%d" % i) != null, "kol karesi %d" % i)
	for id in ["yard/bg", "yard/lamp_green_on", "yard/lamp_green_off", "yard/lamp_red_on", "yard/lamp_red_off"]:
		assert_true(Art.tex(id) != null, id)
	for key in YardView.TYPE_KEYS.values():
		assert_true(Art.tex("yard/%s_mid" % key) != null, key)
		assert_true(Art.tex("yard/%s_far" % key) != null, key)


func test_main_queue_follows_remaining_vehicles() -> void:
	var main := _new_main()
	var total: int = main.day.total_vehicles()
	assert_eq(main.yard.queue_nodes.size(), mini(YardView.QUEUE_MAX, total - 1))
	# günün son aracında kuyruk boş
	main.day.index = total - 1
	main._update_queue()
	assert_eq(main.yard.queue_nodes.size(), 0)
	main.day.index = total - 3
	main._update_queue()
	assert_eq(main.yard.queue_nodes.size(), 2)
	main._kill_tween()
	main.free()


func test_main_pass_decision_runs_barrier() -> void:
	var main := _new_main()
	main.work_area.bulletin_button.pressed.emit()
	main._kill_tween()
	main._on_vehicle_arrived()
	main._on_decision(true, "")
	main._tween.custom_step(VEHICLE_PASS_TIME)  # araç pencereden çıkar, saha geçişi başlar
	assert_true(main.yard.pass_active)
	main.yard.step_pass(1.4)
	assert_true(main.yard.is_barrier_open())
	main.yard.step_pass(6.0)
	assert_eq(main.yard.barrier_frame, 0)
	main._kill_tween()
	main.free()


const VEHICLE_PASS_TIME := 2.0


func test_close_up_vehicle_fills_window_and_hit_area_is_visible_part() -> void:
	var main := _new_main()
	for type_name in ["Araba", "Kamyon", "Tır"]:
		main._layout_vehicle(type_name, Color.GRAY)
		assert_true(main.vehicle.size.x > main.WINDOW_SIZE.x, "yakın plan araç pencereden geniş: %s" % type_name)
		assert_true(main.vehicle_hit.size.x <= main.WINDOW_SIZE.x)
		assert_true(main._stop_x < 0.0)
		# durunca pencerenin tamamı araçla kaplı (kabin/kapı bölgesi görünür)
		assert_true(main._stop_x + main.vehicle.size.x >= main.WINDOW_SIZE.x)
	main._kill_tween()
	main.free()
