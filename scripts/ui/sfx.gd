class_name Sfx
extends Node
## Ses efektleri: main'in bir kez oluşturduğu küçük AudioStreamPlayer havuzu. Autoload DEĞİL; arayüz parçaları
## `Sfx.play("id")` ile statik çağırır. Örnek yoksa (testler, ses dosyası eksik) sessizce hiçbir şey yapmaz.
## Aynı ses kısa sürede tekrar çalmaz (COOLDOWN_MS); eşzamanlı ses sayısı havuzla sınırlıdır.
## Sesler tools/sfx_gen/generate.gd ile üretilir (assets/audio/generated/). M tuşu: Master bus sessize al/aç.

const DIR := "res://assets/audio/generated/"
const IDS: Array[String] = [
	"stamp_pass", "stamp_reject", "click", "paper", "warning", "coin", "barrier",
	"engine_arrive", "engine_leave", "scan", "inspect_link", "bell",
]
const POOL_SIZE := 6
const COOLDOWN_MS := 70
const VOLUME_DB := -9.0

static var instance: Sfx
## Test kancası: en son çalma İSTEĞİ (örnek ya da dosya olmasa da kaydedilir).
static var last_id := ""
static var request_count := 0

var _streams: Dictionary = {}       # id -> AudioStream
var _last_ms: Dictionary = {}       # id -> son çalma zamanı (ms)
var _players: Array[AudioStreamPlayer] = []


func _init() -> void:
	name = "Sfx"
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.volume_db = VOLUME_DB
		_players.append(p)
		add_child(p)
	for id in IDS:
		var path: String = DIR + id + ".wav"
		if ResourceLoader.exists(path):
			var s := load(path) as AudioStream
			if s != null:
				_streams[id] = s


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_mute()
		get_viewport().set_input_as_handled()


static func is_muted() -> bool:
	return AudioServer.is_bus_mute(0)


static func toggle_mute() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))


static func has_stream(id: String) -> bool:
	return instance != null and instance._streams.has(id)


## Sesi çalma isteği. Bilinmeyen id ya da örnek yoksa hata vermez.
## delay > 0: ses o kadar saniye sonra çalar (karar sesleri damganın üstüne binmesin).
static func play(id: String, delay: float = 0.0) -> void:
	last_id = id
	request_count += 1
	if instance == null:
		return
	if delay > 0.0:
		instance.get_tree().create_timer(delay, false).timeout.connect(instance._play.bind(id))
	else:
		instance._play(id)


func _play(id: String) -> void:
	var s: AudioStream = _streams.get(id)
	if s == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_ms.get(id, -100000)) < COOLDOWN_MS:
		return
	_last_ms[id] = now
	var chosen: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			chosen = p
			break
	if chosen == null:
		return  # havuz dolu: yeni sesi at (gürültü olmasın)
	chosen.stream = s
	chosen.play()
