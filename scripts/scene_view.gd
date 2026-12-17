class_name SceneView
extends Control
# Recepcja: ceglane ściany, czarne rury pod sufitem, lada z butelkowozielonych kafli.

var look: Dictionary = {}
var mood := "neutral"
var nerv := false
var keys: Array = []          # [[id, wolny]]
var piotr := false
var lobby_dirty := false
var season := "mid"
var staff: Dictionary = {}

func _draw() -> void:
	var w := size.x
	var h := size.y
	var wall_b := h - 74.0
	# ściana z gołej cegły
	draw_rect(Rect2(0, 0, w, h), Color("5c5249"))
	var y := 36.0
	var row := 0
	while y < wall_b:
		var off := 16.0 if row % 2 == 1 else 0.0
		var x := -off
		while x < w:
			var hsh := (int(x * 7.0) * 73856093 ^ int(y) * 19349663) & 0xff
			var c := Color("a5522e").lightened((hsh / 255.0 - 0.5) * 0.22)
			draw_rect(Rect2(x + 1, y + 1, 30, 10), c)
			x += 32.0
		y += 12.0
		row += 1
	# sufit i czarne rury
	draw_rect(Rect2(0, 0, w, 36), Color("17171b"))
	draw_rect(Rect2(0, 8, w, 11), Color("0b0b0e"))
	draw_rect(Rect2(0, 10, w, 2), Color("34343d"))
	draw_rect(Rect2(0, 23, w, 6), Color("0b0b0e"))
	draw_rect(Rect2(0, 24, w, 1), Color("34343d"))
	var bx := 40.0
	while bx < w:
		draw_rect(Rect2(bx, 6, 7, 25), Color("1d1d22"))
		bx += 150.0
	draw_rect(Rect2(w * 0.9, 0, 12, wall_b), Color("0b0b0e"))
	draw_rect(Rect2(w * 0.9 + 2, 0, 2, wall_b), Color("34343d"))
	draw_circle(Vector2(w * 0.9 + 6, 70), 7, Color("b3342e"))
	# lampy Edisona
	for lx in [w * 0.3, w * 0.62]:
		draw_line(Vector2(lx, 29), Vector2(lx, 70), Color("0b0b0e"), 2)
		draw_circle(Vector2(lx, 80), 30, Color(1, 0.85, 0.4, 0.12))
		draw_circle(Vector2(lx, 80), 17, Color(1, 0.85, 0.4, 0.18))
		draw_circle(Vector2(lx, 78), 8, Color("ffd36e"))
	# neon
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(w * 0.43, 62), "INDIGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("4be3a0"))
	draw_string(f, Vector2(w * 0.43, 84), "KRAKÓW · OLD TOWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffd36e"))
	# tablica z kluczami
	draw_rect(Rect2(20, 66, 190, 96), Color("2b1d12"))
	draw_rect(Rect2(24, 70, 182, 88), Color("3a2a1c"))
	for i in keys.size():
		var cx := 36 + (i % 7) * 25
		var cy := 82 + int(i / 7) * 40
		draw_rect(Rect2(cx, cy - 6, 4, 4), Color("b08d57"))
		if keys[i][1]: draw_rect(Rect2(cx - 3, cy, 10, 16), Color("e6b655"))
		draw_string(f, Vector2(cx - 5, cy + 28), keys[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("c9c2a8"))
	# okno z Wawelem
	var wx := w * 0.74
	draw_rect(Rect2(wx, 56, 96, 112), Color("2b1d12"))
	draw_rect(Rect2(wx + 6, 62, 84, 100), Color("1b2a6b"))
	draw_rect(Rect2(wx + 6, 130, 84, 32), Color("0f1b4a"))
	draw_rect(Rect2(wx + 18, 112, 22, 30), Color("0b1236"))
	draw_rect(Rect2(wx + 50, 100, 18, 42), Color("0b1236"))
	draw_rect(Rect2(wx + 40, 120, 30, 22), Color("0b1236"))
	draw_rect(Rect2(wx + 54, 92, 10, 8), Color("e6b655"))
	draw_circle(Vector2(wx + 70, 76), 4, Color("fff4c2"))
	if season == "high":
		draw_circle(Vector2(wx + 30, 80), 1.5, Color.WHITE)
		draw_circle(Vector2(wx + 60, 70), 1.5, Color.WHITE)
		draw_circle(Vector2(wx + 80, 98), 1.5, Color.WHITE)
	# goście
	if not look.is_empty():
		var p := 7.0
		Px.person(self, look, mood, Vector2(w * 0.36 - 70, h - 34 - 34 * p + 4), p, false, nerv)
	if piotr and not staff.is_empty():
		Px.person(self, staff, "happy", Vector2(w * 0.69, h - 30 - 34 * 6.0), 6.0)
		draw_line(Vector2(w * 0.69 + 20, h - 100), Vector2(w * 0.69 + 8, h - 40), Color("8b5e3c"), 4)
		draw_rect(Rect2(w * 0.69, h - 46, 28, 8), Color("c9c2a8"))
	if lobby_dirty:
		draw_rect(Rect2(w * 0.55, h - 86, 54, 8), Color("6b4a1a"))
		draw_rect(Rect2(w * 0.55 + 10, h - 90, 30, 6), Color("6b4a1a"))
	# lada: butelkowa zieleń, kafle jak z pieca
	draw_rect(Rect2(0, h - 82, w, 10), Color("1c1410"))
	draw_rect(Rect2(0, h - 82, w, 2), Color("4a3828"))
	var ty := h - 72
	while ty < h:
		var tx := 0.0
		while tx < w:
			var v := ((int(tx / 22) * 31 + int(ty / 22) * 17) % 5) * 0.012
			var tc := Color("0e5a3c").lightened(v)
			draw_rect(Rect2(tx, ty, 22, 22), Color("07281b"))
			draw_rect(Rect2(tx + 1, ty + 1, 20, 20), tc)
			draw_rect(Rect2(tx + 2, ty + 2, 8, 2), Color("2c8a63"))
			draw_rect(Rect2(tx + 2, ty + 2, 2, 8), Color("2c8a63"))
			tx += 22.0
		ty += 22.0
	# monitor i dzwonek
	draw_rect(Rect2(w * 0.1, h - 118, 54, 36), Color("111118"))
	draw_rect(Rect2(w * 0.1 + 4, h - 114, 46, 28), Color("12332a"))
	for i in 3: draw_rect(Rect2(w * 0.1 + 8, h - 110 + i * 7, 30 - i * 6, 2), Color("4be3a0"))
	draw_rect(Rect2(w * 0.1 + 22, h - 84, 10, 4), Color("111118"))
	draw_circle(Vector2(w * 0.55, h - 88), 8, Color("e6b655"))
	draw_rect(Rect2(w * 0.55 - 10, h - 84, 20, 3), Color("b08d57"))
