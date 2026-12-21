class_name SceneView
extends Control
# Recepcja: ceglane ściany, czarne rury pod sufitem, lada z butelkowozielonych kafli.
# Światło zależy od pory doby (clock w minutach od północy): świt, dzień, zmierzch, noc.

var look: Dictionary = {}
var mood := "neutral"
var nerv := false
var keys: Array = []          # [[id, wolny]]
var piotr := false
var lobby_dirty := false
var season := "mid"
var staff: Dictionary = {}
var clock := 420
var amb := false

# Paleta (ograniczona, spójna z resztą gry)
const C_BRICK := Color("a5522e")
const C_MORTAR := Color("4a403a")
const C_PIPE := Color("0b0b0e")
const C_PIPE_HI := Color("3a3a44")
const C_WOOD := Color("3a2a1c")
const C_WOOD_D := Color("2b1d12")
const C_BRASS := Color("b08d57")
const C_GOLD := Color("e6b655")
const C_TILE := Color("0e5a3c")
const C_TILE_D := Color("07281b")
const C_TILE_HI := Color("2c8a63")
const C_NEON := Color("4be3a0")

const SKY := [  # [godzina, góra nieba, dół nieba]
	[0.0, Color("0a1033"), Color("1a2250")],
	[5.5, Color("1a2250"), Color("5b3a6b")],
	[7.0, Color("e89a6a"), Color("f7d9a0")],
	[9.0, Color("6fb2e8"), Color("bfe3f5")],
	[16.0, Color("6fb2e8"), Color("bfe3f5")],
	[18.5, Color("e8794a"), Color("f7c27a")],
	[20.0, Color("3a2a66"), Color("a04a5a")],
	[21.5, Color("0f1747"), Color("2a2f6b")],
	[24.0, Color("0a1033"), Color("1a2250")],
]

func _hour() -> float:
	return fmod(float(clock) / 60.0, 24.0)

func _sky(top: bool) -> Color:
	var hr := _hour()
	for i in range(1, SKY.size()):
		if hr <= SKY[i][0]:
			var a: Array = SKY[i - 1]
			var b: Array = SKY[i]
			var t: float = (hr - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0]))
			var k := 1 if top else 2
			return (a[k] as Color).lerp(b[k], t)
	return SKY[0][1]

# 0 = pełny dzień, 1 = głęboka noc
func _dark() -> float:
	var hr := _hour()
	if hr >= 9.0 and hr <= 16.5: return 0.0
	if hr < 5.5 or hr > 22.0: return 1.0
	if hr < 9.0: return clampf((9.0 - hr) / 3.5, 0.0, 1.0) * 0.8
	return clampf((hr - 16.5) / 5.5, 0.0, 1.0)

func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)

func _draw() -> void:
	var w := size.x
	var h := size.y
	var wall_b := h - 74.0
	var dark := _dark()
	var f := ThemeDB.fallback_font
	_wall(w, wall_b)
	_ceiling(w, wall_b)
	_window(w, dark)
	_keyboard_board(f)
	_poster_and_clock(w, f)
	_plant(w, wall_b)
	# nocne przyciemnienie pomieszczenia (przed lampami i neonem)
	if dark > 0.0:
		_r(0, 0, w, h, Color(0.04, 0.05, 0.16, 0.38 * dark))
	_lamps(w, dark)
	_neon(w, f, dark)
	# goście
	if not look.is_empty():
		var p := 7.0
		Px.person(self, look, mood, Vector2(w * 0.36 - 70, h - 34 - 34 * p - 26), p, false, nerv)
	if piotr and not staff.is_empty():
		Px.person(self, staff, "happy", Vector2(w * 0.69, h - 30 - 34 * 6.0), 6.0)
		draw_line(Vector2(w * 0.69 + 20, h - 100), Vector2(w * 0.69 + 8, h - 40), Color("8b5e3c"), 4)
		draw_rect(Rect2(w * 0.69, h - 46, 28, 8), Color("c9c2a8"))
	if lobby_dirty:
		_r(w * 0.55, h - 86, 54, 8, Color("6b4a1a"))
		_r(w * 0.55 + 10, h - 90, 30, 6, Color("6b4a1a"))
	_counter(w, h, f, dark)

func _wall(w: float, wall_b: float) -> void:
	_r(0, 0, w, wall_b + 12, C_MORTAR)
	var y := 36.0
	var row := 0
	while y < wall_b:
		var off := 16.0 if row % 2 == 1 else 0.0
		var x := -off
		while x < w:
			var hsh := (int(x * 7.0) * 73856093 ^ int(y) * 19349663) & 0xff
			var c := C_BRICK.lightened((hsh / 255.0 - 0.5) * 0.24)
			if hsh % 11 == 0: c = c.darkened(0.18)   # przypalone cegły
			_r(x + 1, y + 1, 30, 10, c)
			_r(x + 1, y + 1, 30, 2, c.lightened(0.10))   # górna krawędź łapie światło
			_r(x + 1, y + 9, 30, 2, c.darkened(0.14))
			if hsh % 7 == 0: _r(x + 6 + hsh % 14, y + 4, 3, 2, c.darkened(0.2))  # ubytek
			x += 32.0
		y += 12.0
		row += 1
	# cień pod rurami
	for i in 6:
		_r(0, 36 + i * 2, w, 2, Color(0, 0, 0, 0.22 - i * 0.035))
	# listwa przypodłogowa / cokół przy ladzie
	_r(0, wall_b - 6, w, 6, Color("2a1c12"))
	_r(0, wall_b - 6, w, 1, Color("4a3828"))

func _ceiling(w: float, wall_b: float) -> void:
	_r(0, 0, w, 36, Color("17171b"))
	# belki sufitowe
	var k := 0.0
	while k < w:
		_r(k, 0, 3, 8, Color("0f0f13"))
		k += 48.0
	for yy in [8.0, 23.0]:
		var hh := 11.0 if yy == 8.0 else 6.0
		_r(0, yy, w, hh, C_PIPE)
		_r(0, yy + 1.0, w, 2, C_PIPE_HI)
	# obejmy rur z nitami
	var bx := 40.0
	while bx < w:
		_r(bx, 6, 7, 25, Color("1d1d22"))
		_r(bx + 1, 9, 2, 2, C_PIPE_HI)
		_r(bx + 1, 25, 2, 2, C_PIPE_HI)
		bx += 150.0
	# pionowa rura z zaworem
	var px := w * 0.9
	_r(px, 0, 12, wall_b, C_PIPE)
	_r(px + 2, 0, 2, wall_b, C_PIPE_HI)
	_r(px - 3, wall_b * 0.35, 18, 6, Color("1d1d22"))
	_r(px - 3, wall_b * 0.75, 18, 6, Color("1d1d22"))
	draw_circle(Vector2(px + 6, 70), 8, Color("1d1d22"))
	draw_circle(Vector2(px + 6, 70), 6, Color("b3342e"))
	draw_circle(Vector2(px + 4, 68), 2, Color("e6645c"))

func _window(w: float, dark: float) -> void:
	var wx := w * 0.74
	_r(wx - 2, 54, 100, 116, C_WOOD_D)
	var top := _sky(true)
	var bot := _sky(false)
	for i in 10:   # gradient nieba w pasach
		_r(wx + 6, 62 + i * 7, 84, 7, top.lerp(bot, i / 9.0))
	# gwiazdy i księżyc
	if dark > 0.5:
		for s in [[12, 8], [30, 20], [52, 6], [70, 30], [78, 12], [24, 40]]:
			_r(wx + 6 + s[0], 62 + s[1], 2, 2, Color(1, 1, 0.85, dark))
		draw_circle(Vector2(wx + 72, 78), 6, Color("fff4c2"))
		draw_circle(Vector2(wx + 75, 76), 5, _sky(true))
	else:
		var sun_y := 62.0 + 60.0 * (1.0 - clampf(1.0 - absf(_hour() - 12.5) / 6.0, 0.0, 1.0)) * 0.5
		draw_circle(Vector2(wx + 70, sun_y + 12), 5, Color("fff4c2"))
	# Wawel w sylwecie
	var sil := Color("0f1b4a").lerp(Color("2a2f55"), 1.0 - dark)
	_r(wx + 6, 130, 84, 32, sil)
	_r(wx + 18, 112, 22, 30, sil)
	_r(wx + 50, 100, 18, 42, sil)
	_r(wx + 40, 120, 30, 22, sil)
	_r(wx + 56, 94, 6, 6, sil)
	_r(wx + 54, 92, 10, 4, sil)
	# oświetlone okna zamku
	if dark > 0.3:
		for p in [[22, 118], [30, 124], [54, 108], [60, 118], [46, 128]]:
			_r(wx + p[0], p[1], 3, 3, C_GOLD)
	if season == "high":
		for i in 6:
			_r(wx + 12 + i * 13, 66 + (i * 17) % 40, 2, 2, Color.WHITE)
	if amb:   # światła karetki za oknem
		var ph := int(Time.get_ticks_msec() / 220) % 2
		var c1 := Color(0.15, 0.4, 1.0, 0.55) if ph == 0 else Color(1.0, 0.15, 0.15, 0.35)
		var c2 := Color(1.0, 0.15, 0.15, 0.35) if ph == 0 else Color(0.15, 0.4, 1.0, 0.55)
		_r(wx + 6, 62, 84, 100, c1)
		_r(wx + 12, 140, 30, 14, Color("e8e8ee"))
		_r(wx + 12, 136, 30, 3, c1)
		_r(wx + 44, 144, 14, 10, Color("e8e8ee"))
		_r(wx + 16, 154, 6, 6, Color.BLACK)
		_r(wx + 46, 154, 6, 6, Color.BLACK)
	# ramy okienne
	_r(wx + 46, 62, 3, 100, C_WOOD_D)
	_r(wx + 6, 104, 84, 3, C_WOOD_D)
	# parapet
	_r(wx - 6, 166, 108, 6, C_WOOD)
	_r(wx - 6, 166, 108, 1, C_BRASS)

func _keyboard_board(f: Font) -> void:
	_r(18, 64, 194, 138, C_WOOD_D)
	_r(22, 68, 186, 130, C_WOOD)
	_r(22, 68, 186, 2, Color("4a3828"))
	for i in keys.size():
		var cx := 36 + (i % 8) * 23
		var cy := 80 + int(i / 8) * 38
		_r(cx, cy - 6, 4, 4, C_BRASS)
		if keys[i][1]:
			_r(cx - 3, cy, 10, 16, C_GOLD)
			_r(cx - 3, cy, 10, 2, Color("f6d58a"))
			_r(cx - 1, cy + 3, 4, 4, C_WOOD)   # otwór breloka
		else:
			_r(cx - 3, cy, 10, 16, Color("1c130b"))  # pusty hak: klucz u gościa
		draw_string(f, Vector2(cx - 6, cy + 26), keys[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("c9c2a8"))

func _poster_and_clock(w: float, f: Font) -> void:
	# zegar ścienny z prawdziwą godziną gry
	var cx := w * 0.55
	var cy := 112.0
	draw_circle(Vector2(cx, cy), 17, C_PIPE)
	draw_circle(Vector2(cx, cy), 14, Color("e8e0c8"))
	for i in 12:
		var a := i * TAU / 12.0
		draw_circle(Vector2(cx, cy) + Vector2(sin(a), -cos(a)) * 11.0, 1.0, C_PIPE)
	var mins := fmod(float(clock), 60.0)
	var hrs := fmod(float(clock) / 60.0, 12.0)
	var am := mins / 60.0 * TAU
	var ah := hrs / 12.0 * TAU
	draw_line(Vector2(cx, cy), Vector2(cx, cy) + Vector2(sin(am), -cos(am)) * 11.0, C_PIPE, 1.5)
	draw_line(Vector2(cx, cy), Vector2(cx, cy) + Vector2(sin(ah), -cos(ah)) * 7.0, C_PIPE, 2.5)
	draw_circle(Vector2(cx, cy), 1.5, Color("b3342e"))
	# plakat „Welcome, Kraków"
	var pxp := 232.0
	_r(pxp, 74, 44, 58, C_WOOD_D)
	_r(pxp + 3, 77, 38, 52, Color("e8e0c8"))
	_r(pxp + 3, 77, 38, 22, Color("2f6b57"))
	_r(pxp + 8, 86, 8, 13, Color("0f3b2a"))
	_r(pxp + 18, 82, 6, 17, Color("0f3b2a"))
	_r(pxp + 26, 90, 9, 9, Color("0f3b2a"))
	draw_string(f, Vector2(pxp + 5, 112), "KRAKÓW", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, C_WOOD)
	draw_string(f, Vector2(pxp + 5, 123), "1257", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, C_BRASS)

func _plant(w: float, wall_b: float) -> void:
	var x := w * 0.62
	var y := wall_b - 2
	_r(x, y - 22, 20, 22, Color("6b3b22"))
	_r(x - 2, y - 24, 24, 4, Color("8a4e2c"))
	var lc := Color("2f7a4a")
	for l in [[-6, -52, 10, 30], [2, -62, 10, 40], [10, -50, 10, 28], [-12, -40, 8, 18], [16, -38, 8, 16]]:
		_r(x + 5 + l[0], y + l[1], l[2], l[3], lc)
		_r(x + 5 + l[0], y + l[1], 3, l[3], lc.lightened(0.18))

func _lamps(w: float, dark: float) -> void:
	for lx in [w * 0.3, w * 0.62]:
		draw_line(Vector2(lx, 29), Vector2(lx, 70), C_PIPE, 2)
		_r(lx - 4, 68, 8, 5, Color("1d1d22"))
		var gl := 0.10 + 0.14 * dark
		draw_circle(Vector2(lx, 82), 46, Color(1, 0.85, 0.4, gl * 0.45))
		draw_circle(Vector2(lx, 82), 30, Color(1, 0.85, 0.4, gl))
		draw_circle(Vector2(lx, 80), 17, Color(1, 0.85, 0.4, gl * 1.4))
		draw_circle(Vector2(lx, 78), 8, Color("ffd36e"))
		draw_circle(Vector2(lx - 2, 76), 3, Color("fff1b8"))
		_r(lx - 3, 78, 1, 6, Color("c98a2a"))   # żarnik

func _neon(w: float, f: Font, dark: float) -> void:
	var nx := w * 0.43
	var ga := 0.06 + 0.10 * dark
	_r(nx - 10, 36, 190, 56, Color(0.29, 0.89, 0.63, ga))
	draw_string(f, Vector2(nx, 62), "INDIGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, C_NEON.darkened(0.45))
	draw_string(f, Vector2(nx - 1, 61), "INDIGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, C_NEON)
	draw_string(f, Vector2(nx, 84), "KRAKÓW · OLD TOWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_GOLD)

func _counter(w: float, h: float, f: Font, dark: float) -> void:
	# blat z drewna
	_r(0, h - 84, w, 12, Color("1c1410"))
	_r(0, h - 84, w, 3, Color("5a4630"))
	_r(0, h - 72, w, 2, Color("0f0a07"))
	var ty := h - 70
	while ty < h:
		var tx := 0.0
		while tx < w:
			var v := ((int(tx / 22) * 31 + int(ty / 22) * 17) % 5) * 0.012
			var tc := C_TILE.lightened(v)
			_r(tx, ty, 22, 22, C_TILE_D)
			_r(tx + 1, ty + 1, 20, 20, tc)
			_r(tx + 2, ty + 2, 8, 2, C_TILE_HI)
			_r(tx + 2, ty + 2, 2, 8, C_TILE_HI)
			_r(tx + 16, ty + 17, 3, 2, tc.darkened(0.25))
			tx += 22.0
		ty += 22.0
	# monitor z migotaniem w nocy
	var mx := w * 0.1
	_r(mx - 2, h - 122, 58, 40, Color("111118"))
	_r(mx + 4, h - 116, 46, 28, Color("12332a").lerp(Color("1d5a45"), dark))
	for i in 3:
		_r(mx + 8, h - 112 + i * 7, 30 - i * 6, 2, C_NEON)
	_r(mx + 22, h - 86, 10, 4, Color("111118"))
	_r(mx + 14, h - 85, 26, 2, Color("22222a"))
	# lampka na ladzie
	var lx := w * 0.22
	_r(lx, h - 100, 3, 16, Color("1d1d22"))
	_r(lx - 6, h - 106, 16, 8, Color("2f7a4a"))
	if dark > 0.3:
		draw_circle(Vector2(lx + 2, h - 90), 22, Color(1, 0.85, 0.4, 0.10 * dark))
	# dzwonek
	draw_circle(Vector2(w * 0.55, h - 90), 8, C_GOLD)
	draw_circle(Vector2(w * 0.55 - 2, h - 92), 2, Color("f6d58a"))
	_r(w * 0.55 - 10, h - 86, 20, 3, C_BRASS)
	# stojak na wizytówki
	_r(w * 0.47, h - 94, 14, 10, Color("e8e0c8"))
	_r(w * 0.47, h - 86, 14, 2, C_BRASS)
