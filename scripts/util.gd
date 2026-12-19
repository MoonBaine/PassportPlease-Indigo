class_name U

static func ri(a: int, b: int) -> int:
	return randi_range(a, b)

static func rnd(a: float, b: float) -> float:
	return randf_range(a, b)

static func pick(a: Array):
	return a[randi() % a.size()]

# pamięć ostatnio wylosowanych pozycji: ta sama pozycja nie wraca przez n kolejnych losowań danego klucza
static var _mem: Dictionary = {}

static func fresh(key: String, a: Array, n: int = 4):
	if a.size() <= 1: return a[0] if a.size() == 1 else null
	var hist: Array = _mem.get(key, [])
	var lim: int = mini(n, a.size() - 1)
	var v = a[randi() % a.size()]
	var tries := 0
	while hist.has(v) and tries < 20:
		v = a[randi() % a.size()]
		tries += 1
	hist.append(v)
	while hist.size() > lim: hist.pop_front()
	_mem[key] = hist
	return v

static func chance(p: float) -> bool:
	return randf() < p

static func r10(x: float) -> int:
	return int(round(x / 10.0)) * 10

static func zl(n) -> String:
	var v := int(round(float(n)))
	var neg := v < 0
	var s := str(abs(v))
	var out := ""
	var c := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = " " + out
	return ("-" if neg else "") + out + " zł"

static func hhmm(m: int) -> String:
	return "%02d:%02d" % [floori(m / 60.0) % 24, m % 60]

static func fd(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%02d.%02d.%04d" % [d.day, d.month, d.year]

static func shuffled(a: Array) -> Array:
	var b := a.duplicate()
	b.shuffle()
	return b
