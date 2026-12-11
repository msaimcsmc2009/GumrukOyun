extends "res://tests/base_test.gd"
## Kayıt/yükleme senaryoları: oyun-ortası çıkışlar (özet, İNCELE, iflas, 7. gün), yüklenen kayıtla gün oynama,
## yazılamayan kayıt yolu, gerçek user://save.cfg'ye dokunulmaması.

const MAIN_SCENE := "res://scenes/main.tscn"
var SS = load("res://scripts/logic/save_system.gd")


func _main() -> Control:
	var m: Control = load(MAIN_SCENE).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	return m


func _quit(m: Control) -> void:
	m._kill_tween()
	m.free()


func test_tests_use_isolated_save_path() -> void:
	assert_eq(SS.save_path, "user://test_save.cfg")
	assert_ne(SS.save_path, SS.DEFAULT_PATH)


func test_quit_at_summary_then_reopen_does_not_replay_day() -> void:
	var m := _main()
	m.day.money = 100
	m._show_summary()
	var money_after: int = m.career.money
	_quit(m)
	var m2 := _main()
	assert_eq(m2.career.day_number, 2, "özette çıkan sıradaki günden başlar")
	assert_eq(m2.career.money, money_after, "kazanç tekrar kazanılmaz / kaybolmaz")
	# Gün 2'yi başlatıp bir şey yapmadan çıkmak kaydı bozmaz
	_quit(m2)
	var m3 := _main()
	assert_eq(m3.career.day_number, 2)
	assert_eq(m3.career.money, money_after)
	_quit(m3)


func test_quit_mid_day_keeps_previous_save() -> void:
	var m := _main()
	m.day.money = 50
	m._show_summary()
	m._on_continue_requested()  # gün 2 başladı
	m.day.money = 999  # gün ortası kazanç, kaydedilmemeli
	var saved_money: int = SS.load_career().money
	_quit(m)
	var m2 := _main()
	assert_eq(m2.career.day_number, 2)
	assert_eq(m2.career.money, saved_money, "gün ortası para kaydedilmez")
	_quit(m2)


func test_buy_inspect_then_quit() -> void:
	var m := _main()
	m.day.money = 200
	m._show_summary()
	var before: int = m.career.money
	m._on_buy_inspect()
	assert_true(m.career.inspect_unlocked)
	assert_eq(m.career.money, before - GameData.INSPECT_PRICE)
	var l: CareerState = SS.load_career()
	assert_eq(l.day_number, 2)
	assert_true(l.inspect_unlocked)
	assert_eq(l.money, m.career.money)
	assert_eq(l.inspect_bought_day, 1)
	# ikinci satın alma para düşürmez, kayıt değişmez
	m._on_buy_inspect()
	assert_eq(SS.load_career().money, l.money)
	_quit(m)
	var m2 := _main()
	assert_true(m2.career.inspect_unlocked)
	assert_true(m2.work_area.inspect_button != null)
	_quit(m2)


func test_buy_inspect_without_money_does_not_change_save() -> void:
	var m := _main()
	m.day.money = 0
	m._show_summary()
	var before: Dictionary = SS.load_career().to_dict()
	m._on_buy_inspect()
	assert_eq(SS.load_career().to_dict(), before)
	_quit(m)


func test_bankrupt_day_deletes_save_and_quit_starts_fresh() -> void:
	var c := CareerState.new()
	c.new_game()
	c.day_number = 3
	c.money = -10
	c.consecutive_negative_days = GameData.BANKRUPT_DAYS - 1
	SS.save(c)
	var m := _main()
	assert_eq(m.career.day_number, 3)
	m.day.money = 0
	m._show_summary()
	assert_true(m.career.game_over)
	assert_false(SS.has_save(), "iflasta kayıt silinir")
	_quit(m)
	var m2 := _main()
	assert_eq(m2.career.day_number, 1)
	assert_eq(m2.career.money, 0)
	_quit(m2)


func test_restart_after_bankruptcy_saves_fresh_game() -> void:
	var c := CareerState.new()
	c.new_game()
	c.money = -10
	c.consecutive_negative_days = GameData.BANKRUPT_DAYS - 1
	SS.save(c)
	var m := _main()
	m.day.money = 0
	m._show_summary()
	m._on_continue_requested()
	assert_eq(m.career.day_number, 1)
	assert_false(m.career.game_over)
	var l: CareerState = SS.load_career()
	assert_ne(l, null)
	assert_eq(l.day_number, 1)
	assert_eq(l.money, 0)
	_quit(m)


func test_day7_completion_deletes_save() -> void:
	var c := CareerState.new()
	c.new_game()
	c.day_number = GameData.LAST_DAY
	c.money = 300
	SS.save(c)
	var m := _main()
	assert_eq(m.career.day_number, GameData.LAST_DAY)
	m.day.money = 10
	m._show_summary()
	assert_true(m.career.completed)
	assert_false(SS.has_save())
	_quit(m)
	var m2 := _main()
	assert_eq(m2.career.day_number, 1, "tamamlanan oyundan sonra yeni oyun")
	_quit(m2)


func test_summary_called_twice_saves_once_consistently() -> void:
	var m := _main()
	m.day.money = 100
	m._show_summary()
	var d1: Dictionary = SS.load_career().to_dict()
	m._show_summary()
	assert_eq(SS.load_career().to_dict(), d1, "ikinci çağrı kayıtı değiştirmez")
	_quit(m)


func test_full_day_from_loaded_save_advances() -> void:
	var c := CareerState.new()
	c.new_game()
	c.day_number = 3
	c.money = 120
	c.total_correct = 5
	SS.save(c)
	var m := _main()
	assert_eq(m.day.today, GameData.add_days(GameData.GAME_DATE, 2))
	assert_eq(m.day.rules, DayRules.load_day(3).rules)
	m.day.money = 30
	m._show_summary()
	assert_eq(m.career.money, 120 + 30 - GameData.DAILY_EXPENSE)
	assert_eq(SS.load_career().day_number, 4)
	m._on_continue_requested()
	assert_eq(m.career.day_number, 4)
	assert_eq(SS.load_career().day_number, 4)
	assert_eq(SS.load_career().total_correct, m.career.total_correct)
	_quit(m)


func test_unwritable_path_does_not_crash() -> void:
	var old: String = SS.save_path
	SS.save_path = "user://no_such_dir_xyz/save.cfg"
	var c := CareerState.new()
	c.new_game()
	assert_false(SS.save(c), "yazılamayan yol false döner")
	assert_false(SS.save_after_day(c))
	assert_eq(SS.load_career(), null)
	SS.delete()
	# main bu yolla da çökmeden gün sonuna gelir
	var m := _main()
	m.day.money = 10
	m._show_summary()
	m._on_continue_requested()
	assert_eq(m.career.day_number, 2)
	_quit(m)
	SS.save_path = old


func test_path_is_directory_does_not_crash() -> void:
	var old: String = SS.save_path
	var dir_path := "user://test_save_dir.cfg"
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(dir_path))
	SS.save_path = dir_path
	var c := CareerState.new()
	c.new_game()
	assert_false(SS.save(c))
	assert_eq(SS.load_career(), null)
	SS.delete()
	SS.save_path = old
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir_path))


func test_odd_file_values() -> void:
	var f := FileAccess.open(SS.save_path, FileAccess.WRITE)
	f.store_string("[career]\nversion=1\nday_number=\"abc\"\nmoney=1e30\ntotal_correct=-5\ngame_over=\"yes\"\n")
	f.close()
	var l: CareerState = SS.load_career()
	assert_ne(l, null)
	assert_eq(l.day_number, 1)
	assert_false(l.game_over)
	assert_eq(l.total_correct, 0)
	f = FileAccess.open(SS.save_path, FileAccess.WRITE)
	f.store_string("[career]\nversion=1.0\nday_number=3\n")
	f.close()
	assert_eq(SS.load_career(), null, "float sürüm: desteklenmiyor sayılır")
	f = FileAccess.open(SS.save_path, FileAccess.WRITE)
	f.store_string("")
	f.close()
	assert_eq(SS.load_career(), null, "boş dosya")
	f = FileAccess.open(SS.save_path, FileAccess.WRITE)
	f.store_string("[career]\nversion=1\ngame_over=true\nday_number=2\n")
	f.close()
	assert_eq(SS.load_career(), null, "game_over kayıtlı dosya yüklenmez")


func test_real_save_untouched_by_tests() -> void:
	# run_tests yolu değiştirdiği için gerçek dosya (oyuncu oynadıysa var olabilir) değişmemeli / oluşmamalı
	var real_before := FileAccess.get_file_as_bytes(SS.DEFAULT_PATH) if FileAccess.file_exists(SS.DEFAULT_PATH) else PackedByteArray()
	var existed := FileAccess.file_exists(SS.DEFAULT_PATH)
	var c := CareerState.new()
	c.day_number = 6
	c.money = 12345
	SS.save(c)
	assert_true(FileAccess.file_exists("user://test_save.cfg"))
	assert_eq(FileAccess.file_exists(SS.DEFAULT_PATH), existed, "gerçek kayıt oluşturulmadı/silinmedi")
	if existed:
		assert_eq(FileAccess.get_file_as_bytes(SS.DEFAULT_PATH), real_before, "gerçek kayıt dosyasına dokunulmadı")
