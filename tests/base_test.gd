extends RefCounted
## Test dosyalarının taban sınıfı: basit assert yardımcıları. Runner başarısızlıkları `failures` üzerinden toplar.

var failures: Array[String] = []
var current_test: String = ""
var assert_count: int = 0


func _fail(msg: String) -> void:
	failures.append("%s: %s" % [current_test, msg])


func assert_true(cond: bool, msg: String = "") -> void:
	assert_count += 1
	if not cond:
		_fail("beklenen true, gerçek false. %s" % msg)


func assert_false(cond: bool, msg: String = "") -> void:
	assert_count += 1
	if cond:
		_fail("beklenen false, gerçek true. %s" % msg)


func assert_eq(actual, expected, msg: String = "") -> void:
	assert_count += 1
	if typeof(actual) != typeof(expected) or actual != expected:
		_fail("beklenen <%s>, gerçek <%s>. %s" % [str(expected), str(actual), msg])


func assert_ne(actual, unexpected, msg: String = "") -> void:
	assert_count += 1
	if typeof(actual) == typeof(unexpected) and actual == unexpected:
		_fail("<%s> beklenmiyordu. %s" % [str(actual), msg])


## Neden listesi karşılaştırması (sıradan bağımsız).
func assert_reasons(actual: Array, expected: Array, msg: String = "") -> void:
	assert_count += 1
	var a := actual.duplicate()
	var e := expected.duplicate()
	a.sort()
	e.sort()
	if a != e:
		_fail("beklenen nedenler %s, gerçek %s. %s" % [str(e), str(a), msg])


## Kaşeden sonra belgelerin masada kalma gecikmesini (main.STAMP_HOLD_SECONDS) atlar: belgeler toplanır.
func flush_stamp_hold(main: Control) -> void:
	if main._stamp_timer != null and main._stamp_timer.is_valid():
		main._stamp_timer.custom_step(main.STAMP_HOLD_SECONDS + 0.5)
