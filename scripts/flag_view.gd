class_name FlagView
extends Control
# Mała flaga państwa rysowana kodem (uproszczone wzory), obok danych w paszporcie.

var code := "PL"

const R := Color("d62828")
const W := Color("f5f5f0")
const B := Color("1d3f9a")
const G_ := Color("1f8a4c")
const Y := Color("f2c230")
const K := Color("141414")

func _init(c: String = "PL", s: Vector2 = Vector2(36, 24)) -> void:
	code = c
	custom_minimum_size = s
	size = s

func _h(cols: Array, w: float, h: float, ws: Array = []) -> void:
	var tot := 0.0
	for i in cols.size(): tot += (ws[i] if ws.size() > i else 1.0)
	var y := 0.0
	for i in cols.size():
		var hh: float = h * (ws[i] if ws.size() > i else 1.0) / tot
		draw_rect(Rect2(0, y, w, hh + 0.5), cols[i])
		y += hh

func _v(cols: Array, w: float, h: float, ws: Array = []) -> void:
	var tot := 0.0
	for i in cols.size(): tot += (ws[i] if ws.size() > i else 1.0)
	var x := 0.0
	for i in cols.size():
		var ww: float = w * (ws[i] if ws.size() > i else 1.0) / tot
		draw_rect(Rect2(x, 0, ww + 0.5, h), cols[i])
		x += ww

func _cross(w: float, h: float, bg: Color, c1: Color, c2: Color = Color(0, 0, 0, 0)) -> void:
	draw_rect(Rect2(0, 0, w, h), bg)
	var cx := w * 0.36
	var cy := h * 0.5
	var t := h * 0.26
	draw_rect(Rect2(0, cy - t / 2, w, t), c1)
	draw_rect(Rect2(cx - t / 2, 0, t, h), c1)
	if c2.a > 0.0:
		var u := t * 0.5
		draw_rect(Rect2(0, cy - u / 2, w, u), c2)
		draw_rect(Rect2(cx - u / 2, 0, u, h), c2)

func _draw() -> void:
	var w := size.x
	var h := size.y
	match code:
		"PL": _h([W, R], w, h)
		"UA": _h([Color("2b6fd6"), Y], w, h)
		"DE": _h([K, R, Y], w, h)
		"NL": _h([Color("c8312e"), W, Color("2c4f9e")], w, h)
		"AT": _h([R, W, R], w, h)
		"HU": _h([R, W, G_], w, h)
		"IT": _v([G_, W, R], w, h)
		"FR": _v([B, W, R], w, h)
		"IE": _v([G_, W, Color("f08a24")], w, h)
		"NG": _v([G_, W, G_], w, h)
		"ES": _h([R, Y, R], w, h, [1.0, 2.0, 1.0])
		"IN":
			_h([Color("f08a24"), W, G_], w, h)
			draw_arc(Vector2(w / 2, h / 2), h * 0.12, 0, TAU, 12, B, 1.2)
		"PT":
			_v([G_, R], w, h, [2.0, 3.0])
			draw_circle(Vector2(w * 0.4, h / 2), h * 0.2, Y)
		"SE": _cross(w, h, Color("1f5fae"), Y)
		"NO": _cross(w, h, R, W, B)
		"DK": _cross(w, h, R, W)
		"GR":
			for i in 9: draw_rect(Rect2(0, i * h / 9.0, w, h / 9.0 + 0.5), B if i % 2 == 0 else W)
			draw_rect(Rect2(0, 0, h * 5.0 / 9.0, h * 5.0 / 9.0), B)
			draw_rect(Rect2(0, h * 2.0 / 9.0, h * 5.0 / 9.0, h / 9.0), W)
			draw_rect(Rect2(h * 2.0 / 9.0, 0, h / 9.0, h * 5.0 / 9.0), W)
		"CZ":
			_h([W, R], w, h)
			draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.5, h / 2), Vector2(0, h)]), B)
		"TR":
			draw_rect(Rect2(0, 0, w, h), Color("d9262c"))
			draw_circle(Vector2(w * 0.38, h / 2), h * 0.25, W)
			draw_circle(Vector2(w * 0.43, h / 2), h * 0.2, Color("d9262c"))
		"IL":
			draw_rect(Rect2(0, 0, w, h), W)
			draw_rect(Rect2(0, h * 0.1, w, h * 0.14), B)
			draw_rect(Rect2(0, h * 0.76, w, h * 0.14), B)
			draw_arc(Vector2(w / 2, h / 2), h * 0.17, 0, TAU, 6, B, 1.2)
		"JP":
			draw_rect(Rect2(0, 0, w, h), W)
			draw_circle(Vector2(w / 2, h / 2), h * 0.3, Color("c8102e"))
		"KR":
			draw_rect(Rect2(0, 0, w, h), W)
			draw_circle(Vector2(w / 2, h / 2), h * 0.25, R)
			draw_arc(Vector2(w / 2, h / 2), h * 0.25, 0, PI, 10, B, h * 0.25)
			for p in [Vector2(0.14, 0.2), Vector2(0.86, 0.8), Vector2(0.14, 0.8), Vector2(0.86, 0.2)]:
				draw_rect(Rect2(w * p.x - 3, h * p.y - 2, 6, 4), K)
		"CN":
			draw_rect(Rect2(0, 0, w, h), Color("de2910"))
			draw_circle(Vector2(w * 0.2, h * 0.3), h * 0.15, Y)
			for p in [Vector2(0.38, 0.14), Vector2(0.44, 0.3), Vector2(0.44, 0.5), Vector2(0.38, 0.64)]:
				draw_circle(Vector2(w * p.x, h * p.y), h * 0.05, Y)
		"BR":
			draw_rect(Rect2(0, 0, w, h), G_)
			draw_colored_polygon(PackedVector2Array([Vector2(w / 2, h * 0.1), Vector2(w * 0.9, h / 2), Vector2(w / 2, h * 0.9), Vector2(w * 0.1, h / 2)]), Y)
			draw_circle(Vector2(w / 2, h / 2), h * 0.22, B)
		"CA":
			_v([R, W, R], w, h, [1.0, 2.0, 1.0])
			draw_rect(Rect2(w * 0.43, h * 0.3, w * 0.14, h * 0.4), R)
		"MX":
			_v([G_, W, R], w, h)
			draw_circle(Vector2(w / 2, h / 2), h * 0.12, Color("8a6a2a"))
		"ZA":
			_h([R, B], w, h)
			draw_rect(Rect2(0, h * 0.4, w, h * 0.2), W)
			draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.45, h / 2), Vector2(0, h)]), W)
			draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.12), Vector2(w * 0.36, h / 2), Vector2(0, h * 0.88)]), G_)
			draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.28), Vector2(w * 0.2, h / 2), Vector2(0, h * 0.72)]), K)
		"US":
			for i in 7: draw_rect(Rect2(0, i * h / 7.0, w, h / 7.0 + 0.5), R if i % 2 == 0 else W)
			draw_rect(Rect2(0, 0, w * 0.45, h * 4.0 / 7.0), Color("1f2f6b"))
		"GB":
			draw_rect(Rect2(0, 0, w, h), Color("1f2f6b"))
			draw_line(Vector2(0, 0), Vector2(w, h), W, 4.0)
			draw_line(Vector2(0, h), Vector2(w, 0), W, 4.0)
			draw_line(Vector2(0, 0), Vector2(w, h), R, 1.5)
			draw_line(Vector2(0, h), Vector2(w, 0), R, 1.5)
			draw_rect(Rect2(0, h * 0.38, w, h * 0.24), W)
			draw_rect(Rect2(w * 0.42, 0, w * 0.16, h), W)
			draw_rect(Rect2(0, h * 0.44, w, h * 0.12), R)
			draw_rect(Rect2(w * 0.46, 0, w * 0.08, h), R)
		"AU":
			draw_rect(Rect2(0, 0, w, h), Color("1f2f6b"))
			draw_rect(Rect2(0, h * 0.2, w * 0.5, h * 0.1), W)
			draw_rect(Rect2(w * 0.2, 0, w * 0.1, h * 0.5), W)
			draw_rect(Rect2(0, h * 0.22, w * 0.5, h * 0.06), R)
			draw_rect(Rect2(w * 0.22, 0, w * 0.06, h * 0.5), R)
			for p in [Vector2(0.75, 0.3), Vector2(0.65, 0.6), Vector2(0.85, 0.65), Vector2(0.75, 0.85), Vector2(0.25, 0.75)]:
				draw_circle(Vector2(w * p.x, h * p.y), 1.6, W)
		_:
			draw_rect(Rect2(0, 0, w, h), Color("777777"))
	draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.45), false, 1.0)
