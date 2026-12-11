extends "res://tests/base_test.gd"
## Kayıt/yükleme: CareerState <-> sözlük, SaveSystem dosya işlemleri, bozuk/eksik kayıt, main.gd entegrasyonu.
## (run_tests.gd kayıt yolunu user://test_save.cfg yapar ve her testten önce siler.)

const MAIN_SCENE := "res://scenes/main.tscn"
var SS = load("res://scripts/logic/save_system.gd")


func _sample() -> CareerState:
	var c := CareerState.new()
	c.new_game()
	c.day_number = 4
	c.money = 85
	c.consecutive_negative_days = 1
	c.total_correct = 20
	c.total_wrong = 4
	c.inspect_unlocked = true
	c.inspect_bought_day = 2
	return c


func _write_raw(text: String) -> void:
	var f := FileAccess.open(SS.save_path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_dict_roundtrip() -> void:
	var c := _sample()
	assert_eq(CareerState.from_dict(c.to_dict()).to_dict(), c.to_dict())


func test_from_dict_defaults_and_clamps() -> void:
	var c := CareerState.from_dict({})
	assert_eq(c.day_number, 1)
	assert_eq(c.money, 0)
	assert_false(c.inspect_unlocked)
	c = CareerState.from_dict({"day_number": 99, "money": "abc", "inspect_unlocked": 5, "total_wrong": -3})
	assert_eq(c.day_number, GameData.LAST_DAY, "gün no sıkıştırılır")
	assert_eq(c.money, 0, "yanlış tip varsayılana düşer")
	assert_false(c.inspect_unlocked)
	assert_eq(c.total_wrong, 0)
	assert_eq(CareerState.from_dict({"money": -25}).money, -25, "eksi para geçerli")


func test_no_save_initially() -> void:
	assert_false(SS.has_save())
	assert_eq(SS.load_career(), null)


func test_save_and_load() -> void:
	var c := _sample()
	assert_true(SS.save(c))
	assert_true(SS.has_save())
	var l: CareerState = SS.load_career()
	assert_ne(l, null)
	assert_eq(l.to_dict(), c.to_dict())


func test_save_after_day_stores_next_day_without_mutating() -> void:
	var c := _sample()
	SS.save_after_day(c)
	assert_eq(c.day_number, 4, "kariyerin kendisi değişmez")
	assert_eq(SS.load_career().day_number, 5)


func test_finished_career_deletes_save() -> void:
	SS.save(_sample())
	var c := _sample()
	c.game_over = true
	SS.save(c)
	assert_false(SS.has_save(), "iflas kaydı siler")
	SS.save(_sample())
	c = _sample()
	c.day_number = GameData.LAST_DAY
	c.completed = true
	SS.save_after_day(c)
	assert_false(SS.has_save(), "tamamlanan oyun kaydı siler")


func test_delete() -> void:
	SS.save(_sample())
	SS.delete()
	assert_false(SS.has_save())
	SS.delete()  # dosya yokken de hata vermez


func test_corrupt_file_returns_null() -> void:
	_write_raw("bu bir kayıt dosyası değil [[[")
	assert_eq(SS.load_career(), null)
	_write_raw("[baska]\nx=1\n")
	assert_eq(SS.load_career(), null, "career bölümü yok")
	_write_raw("[career]\nversion=999\nday_number=3\n")
	assert_eq(SS.load_career(), null, "gelecek sürüm okunmaz")
	_write_raw("[career]\nversion=1\nday_number=3\nmoney=50\n")
	var l: CareerState = SS.load_career()
	assert_ne(l, null, "eksik alanlı eski kayıt okunur")
	assert_eq(l.day_number, 3)
	assert_eq(l.money, 50)
	assert_false(l.inspect_unlocked)


func _main() -> Control:
	var m: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func test_main_starts_new_game_without_save() -> void:
	var m := _main()
	assert_eq(m.career.day_number, 1)
	assert_eq(m.career.money, 0)
	m.free()


func test_main_resumes_from_save() -> void:
	SS.save(_sample())
	var m := _main()
	assert_eq(m.career.day_number, 4)
	assert_eq(m.career.money, 85)
	assert_true(m.career.inspect_unlocked)
	assert_eq(m.day.today, GameData.add_days(GameData.GAME_DATE, 3), "kayıtlı günün tarihiyle başlar")
	m.free()


func test_main_summary_and_continue_save() -> void:
	var m := _main()
	m._show_summary()
	var saved: CareerState = SS.load_career()
	assert_ne(saved, null, "gün sonunda kayıt yazılır")
	assert_eq(saved.day_number, 2, "kayıt sıradaki günü tutar")
	assert_eq(saved.money, m.career.money)
	m._on_continue_requested()
	assert_eq(SS.load_career().day_number, 2)
	m.free()


func test_main_new_game_saves_day_one() -> void:
	var m := _main()
	var saved: CareerState = SS.load_career()
	assert_ne(saved, null, "yeni oyun hemen 1. günü kaydeder (gün ortası çıkışta Devam Et görünsün)")
	assert_eq(saved.day_number, 1)
	assert_eq(saved.money, 0)
	m.free()


func test_main_pause_warning_matches_state() -> void:
	var m := _main()
	assert_true(m._pause_warning().contains("Mesai başlamadı"), "bülten: " + m._pause_warning())
	m.work_area.bulletin_button.pressed.emit()
	assert_true(m._pause_warning().contains("gün baştan başlar"), "mesai: " + m._pause_warning())
	m.day.tick(99999.0)
	m._show_summary()
	assert_true(m._pause_warning().contains("sıradaki gün"), "özet: " + m._pause_warning())
	m.free()
