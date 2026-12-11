class_name SaveSystem
extends RefCounted
## Kariyer kaydı: user://save.cfg (ConfigFile). Yalnız gün aralarında yazılır; gün ortası kaydedilmez.
## Kayıt her zaman "oynanacak sıradaki gün"ü tutar: yüklenince o gün baştan başlar.

const VERSION := 1
const SECTION := "career"
const DEFAULT_PATH := "user://save.cfg"

## Testler kendi dosyalarını kullanmak için değiştirir (tests/run_tests.gd).
static var save_path: String = DEFAULT_PATH


static func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Kariyeri olduğu gibi yazar. Oyun bittiyse/tamamlandıysa kayıt yerine silme yapılır. Başarılıysa true.
static func save(career: CareerState) -> bool:
	if career.game_over or career.completed:
		delete()
		return true
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	var d := career.to_dict()
	for key in d:
		cfg.set_value(SECTION, key, d[key])
	# Önce geçici dosyaya yaz, sonra yerine taşı: yazarken çökerse eski kayıt bozulmaz
	var tmp := save_path + ".tmp"
	var err := cfg.save(tmp)
	if err == OK:
		err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(save_path))
	if err != OK:
		if FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		push_warning("Kayıt yazılamadı (%s): %s" % [save_path, error_string(err)])
	return err == OK


## Gün sonu özetinde çağrılır (end_day'den sonra): sıradaki günü kaydeder, böylece özette oyundan çıkan
## oyuncu aynı günü tekrar oynayamaz. Kariyerin kendisini değiştirmez.
static func save_after_day(career: CareerState) -> bool:
	var snap := CareerState.from_dict(career.to_dict())
	snap.next_day()
	return save(snap)


## Kaydı okur. Dosya yoksa, okunamıyorsa ya da daha yeni bir sürümse null döner (yeni oyun başlatılır).
static func load_career() -> CareerState:
	if not has_save():
		return null
	var cfg := ConfigFile.new()
	var err := cfg.load(save_path)
	if err != OK:
		push_warning("Kayıt okunamadı (%s): %s" % [save_path, error_string(err)])
		return null
	if not cfg.has_section(SECTION):
		return null
	var version = cfg.get_value(SECTION, "version", 0)
	if not (version is int) or version < 1 or version > VERSION:
		push_warning("Kayıt sürümü desteklenmiyor: %s" % str(version))
		return null
	var d := {}
	for key in cfg.get_section_keys(SECTION):
		d[key] = cfg.get_value(SECTION, key)
	var c := CareerState.from_dict(d)
	if c.game_over or c.completed:
		return null
	return c


static func delete() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
