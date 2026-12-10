extends SceneTree
## Ses efekti üretici (sfxr/jfxr mantığı: osilatör + zarf + frekans kayması + tek kutuplu alçak geçiren filtre).
## Komut (proje kökünden):
##   GODOT --headless --path . --script res://tools/sfx_gen/generate.gd
## Çıktı: assets/audio/generated/*.wav (16-bit mono). Deterministiktir: sabit seed, aynı betik aynı byte'ları üretir.
## Kimlik listesi scripts/ui/sfx.gd içindeki IDS ile aynı olmalıdır.

const SR := 44100
const OUT_DIR := "res://assets/audio/generated/"
const PEAK := 0.8      # her sesin normalize edildiği tepe genlik (< 0.95)

const SINE := 0
const SQUARE := 1
const TRI := 2
const SAW := 3

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save("stamp_pass", _stamp(true))
	_save("stamp_reject", _stamp(false))
	_save("click", _click())
	_save("paper", _paper())
	_save("warning", _warning())
	_save("coin", _coin())
	_save("barrier", _barrier())
	_save("engine_arrive", _engine(true))
	_save("engine_leave", _engine(false))
	_save("scan", _scan())
	_save("inspect_link", _link())
	_save("bell", _bell())
	print("Sesler üretildi: ", OUT_DIR)
	quit()


# ---------------------------------------------------------------- Sesler

func _stamp(bright: bool) -> PackedFloat32Array:
	_rng.seed = 101 if bright else 102
	var dur := 0.20 if bright else 0.26
	var b := _buf(dur)
	# gövde: hızla alçalan sinüs
	_tone(b, 0.0, dur, 190.0 if bright else 150.0, 62.0 if bright else 48.0, SINE, 1.0, 0.002, 16.0 if bright else 12.0)
	# darbe gürültüsü (alçak geçiren)
	var n := _noise(dur * 0.5, 2200.0 if bright else 900.0, 0.002, 38.0)
	_mix(b, n, 0.0, 0.7)
	if bright:
		_tone(b, 0.0, 0.05, 620.0, 380.0, TRI, 0.25, 0.001, 70.0)
	else:
		_tone(b, 0.0, dur, 95.0, 40.0, TRI, 0.5, 0.003, 14.0)
	return _finish(b)


func _click() -> PackedFloat32Array:
	_rng.seed = 103
	var b := _buf(0.06)
	_tone(b, 0.0, 0.06, 1100.0, 650.0, SQUARE, 0.6, 0.001, 55.0)
	_mix(b, _noise(0.02, 3000.0, 0.0005, 150.0), 0.0, 0.3)
	return _finish(b)


func _paper() -> PackedFloat32Array:
	_rng.seed = 104
	var dur := 0.24
	var b := _buf(dur)
	var n := int(dur * SR)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / SR
		var x := t / dur
		var cutoff := lerpf(1200.0, 4200.0, sin(x * PI))
		var a := _alpha(cutoff)
		var w := _rng.randf_range(-1.0, 1.0)
		lp += a * (w - lp)
		lp2 += 0.03 * (lp - lp2)           # çok alçak kısmı çıkarmak için band benzeri
		var v := lp - lp2
		var env := pow(sin(x * PI), 1.5) * (0.7 + 0.3 * sin(t * 90.0))
		b[i] = v * env
	return _finish(b)


func _warning() -> PackedFloat32Array:
	_rng.seed = 105
	var b := _buf(0.30)
	_tone(b, 0.0, 0.12, 392.0, 392.0, TRI, 1.0, 0.004, 9.0)
	_tone(b, 0.14, 0.16, 294.0, 288.0, TRI, 1.0, 0.004, 9.0)
	return _finish(b)


func _coin() -> PackedFloat32Array:
	_rng.seed = 106
	var b := _buf(0.32)
	_tone(b, 0.0, 0.08, 988.0, 988.0, SQUARE, 0.5, 0.002, 12.0)
	_tone(b, 0.07, 0.25, 1319.0, 1319.0, SQUARE, 0.5, 0.002, 9.0)
	_tone(b, 0.07, 0.25, 2638.0, 2638.0, SINE, 0.15, 0.002, 12.0)
	return _lowpass(_finish(b), 6000.0)


func _barrier() -> PackedFloat32Array:
	_rng.seed = 107
	var dur := 0.6
	var b := _buf(dur)
	var n := b.size()
	var ph := 0.0
	var lp := 0.0
	var a := _alpha(500.0)
	for i in n:
		var t := float(i) / SR
		var f := lerpf(70.0, 115.0, t / dur)
		ph += TAU * f / SR
		var w := _wave(SAW, ph) * 0.7 + _rng.randf_range(-1.0, 1.0) * 0.12
		lp += a * (w - lp)
		var env := minf(t / 0.08, 1.0) * minf((dur - t) / 0.15, 1.0)
		b[i] = lp * env * (0.85 + 0.15 * sin(t * TAU * 24.0))
	return _finish(b)


func _engine(arrive: bool) -> PackedFloat32Array:
	_rng.seed = 108 if arrive else 109
	var dur := 1.4
	var b := _buf(dur)
	var n := b.size()
	var ph := 0.0
	var ph2 := 0.0
	var lp := 0.0
	var a := _alpha(420.0)
	for i in n:
		var t := float(i) / SR
		var x := t / dur
		var f := lerpf(95.0, 48.0, x) if arrive else lerpf(48.0, 100.0, x)
		ph += TAU * f / SR
		ph2 += TAU * f * 2.01 / SR
		var w := _wave(SAW, ph) * 0.6 + _wave(SQUARE, ph2) * 0.2 + _rng.randf_range(-1.0, 1.0) * 0.15
		lp += a * (w - lp)
		var env: float
		if arrive:
			env = minf(t / 0.1, 1.0) * pow(1.0 - x, 1.2)
		else:
			env = minf(t / 0.15, 1.0) * pow(1.0 - x, 1.8)
		b[i] = lp * env * (0.8 + 0.2 * sin(t * TAU * f * 0.5))
	return _finish(b)


func _scan() -> PackedFloat32Array:
	_rng.seed = 110
	var dur := 0.9
	var b := _buf(dur)
	var n := b.size()
	var ph := 0.0
	for i in n:
		var t := float(i) / SR
		var x := t / dur
		var f := 320.0 + 700.0 * sin(x * PI) + 25.0 * sin(t * TAU * 9.0)
		ph += TAU * f / SR
		var env := sin(x * PI) * 0.9
		b[i] = (sin(ph) * 0.8 + sin(ph * 2.0) * 0.12) * env
	return _finish(b)


func _link() -> PackedFloat32Array:
	_rng.seed = 111
	var b := _buf(0.22)
	_tone(b, 0.0, 0.09, 660.0, 700.0, TRI, 1.0, 0.003, 14.0)
	_tone(b, 0.08, 0.14, 880.0, 920.0, TRI, 1.0, 0.003, 14.0)
	return _finish(b)


func _bell() -> PackedFloat32Array:
	_rng.seed = 112
	var dur := 1.3
	var b := _buf(dur)
	var partials := [[1.0, 1.0, 3.0], [2.0, 0.5, 4.5], [2.76, 0.35, 6.0], [5.4, 0.15, 9.0]]
	for p in partials:
		_tone(b, 0.0, dur, 784.0 * p[0], 784.0 * p[0], SINE, p[1], 0.002, p[2])
	return _finish(b)


# ---------------------------------------------------------------- Sentez yardımcıları

func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * SR))
	return b


func _alpha(cutoff: float) -> float:
	var rc := 1.0 / (TAU * cutoff)
	var dt := 1.0 / SR
	return dt / (rc + dt)


func _wave(kind: int, ph: float) -> float:
	match kind:
		SQUARE:
			return clampf(sin(ph) * 4.0, -1.0, 1.0)   # yumuşatılmış kare
		TRI:
			return asin(sin(ph)) * (2.0 / PI)
		SAW:
			return fposmod(ph / TAU, 1.0) * 2.0 - 1.0
	return sin(ph)


## Frekansı f0'dan f1'e kayan ton; zarf: kısa atak + üstel sönüm. b'ye start saniyesinden itibaren eklenir.
func _tone(b: PackedFloat32Array, start: float, dur: float, f0: float, f1: float, kind: int,
		amp: float, attack: float, decay: float) -> void:
	var n := int(dur * SR)
	var s0 := int(start * SR)
	var ph := 0.0
	for i in n:
		if s0 + i >= b.size():
			break
		var t := float(i) / SR
		var f := lerpf(f0, f1, t / dur)
		ph += TAU * f / SR
		var env := minf(t / maxf(attack, 0.0001), 1.0) * exp(-decay * t) * minf((dur - t) / 0.01, 1.0)
		b[s0 + i] += _wave(kind, ph) * env * amp


## Alçak geçiren filtrelenmiş beyaz gürültü (atak + üstel sönüm zarfı).
func _noise(dur: float, cutoff: float, attack: float, decay: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var a := _alpha(cutoff)
	var lp := 0.0
	for i in out.size():
		var t := float(i) / SR
		lp += a * (_rng.randf_range(-1.0, 1.0) - lp)
		out[i] = lp * minf(t / maxf(attack, 0.0001), 1.0) * exp(-decay * t) * 2.0
	return out


func _mix(b: PackedFloat32Array, src: PackedFloat32Array, start: float, gain: float) -> void:
	var s0 := int(start * SR)
	for i in src.size():
		if s0 + i >= b.size():
			break
		b[s0 + i] += src[i] * gain


func _lowpass(b: PackedFloat32Array, cutoff: float) -> PackedFloat32Array:
	var a := _alpha(cutoff)
	var lp := 0.0
	for i in b.size():
		lp += a * (b[i] - lp)
		b[i] = lp
	return b


## Tepe genliği PEAK'e normalize eder; ilk/son birkaç ms'yi yumuşatır (tık sesi olmasın).
func _finish(b: PackedFloat32Array) -> PackedFloat32Array:
	var peak := 0.0
	for v in b:
		peak = maxf(peak, absf(v))
	if peak > 0.0:
		var g := PEAK / peak
		for i in b.size():
			b[i] *= g
	var fade := int(0.004 * SR)
	for i in mini(fade, b.size()):
		var k := float(i) / fade
		b[i] *= k
		b[b.size() - 1 - i] *= k
	return b


## 16-bit mono PCM WAV (RIFF başlığı elle yazılır; byte düzeyinde deterministik).
func _save(id: String, b: PackedFloat32Array) -> void:
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	for i in b.size():
		data.encode_s16(i * 2, int(round(clampf(b[i], -1.0, 1.0) * 32767.0)))
	var h := PackedByteArray()
	h.resize(44)
	h.encode_u32(0, 0x46464952)            # "RIFF"
	h.encode_u32(4, 36 + data.size())
	h.encode_u32(8, 0x45564157)            # "WAVE"
	h.encode_u32(12, 0x20746d66)           # "fmt "
	h.encode_u32(16, 16)
	h.encode_u16(20, 1)                    # PCM
	h.encode_u16(22, 1)                    # mono
	h.encode_u32(24, SR)
	h.encode_u32(28, SR * 2)
	h.encode_u16(32, 2)
	h.encode_u16(34, 16)
	h.encode_u32(36, 0x61746164)           # "data"
	h.encode_u32(40, data.size())
	var f := FileAccess.open(OUT_DIR + id + ".wav", FileAccess.WRITE)
	f.store_buffer(h)
	f.store_buffer(data)
	f.close()
