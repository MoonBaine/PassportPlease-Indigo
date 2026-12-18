class_name Px
# Pikselowe makiety postaci rysowane z prostokątów. Docelowo zastąpimy je sprite'ami PNG.

static func rc(ci: CanvasItem, o: Vector2, p: float, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(o.x + x * p, o.y + y * p, w * p, h * p), c)

# Sprite 20x34 komórek. o = lewy górny róg, p = rozmiar piksela
static func person(ci: CanvasItem, L: Dictionary, mood: String, o: Vector2, p: float, head_only := false, nerv := false) -> void:
	var sk: Color = L.skin
	var hc: Color = L.hair
	var skd := sk.darkened(0.15)
	var cl: Color = L.cloth
	var style: int = L.style
	if style == 1: rc(ci, o, p, 3, 3, 14, 20, hc)
	if not head_only:
		var hv: bool = L.get("heavy", false)
		if hv:
			rc(ci, o, p, 0, 22, 20, 12, cl)
			rc(ci, o, p, 0, 22, 20, 1, cl.lightened(0.18))
		else:
			rc(ci, o, p, 2, 22, 16, 12, cl)
			rc(ci, o, p, 2, 22, 16, 1, cl.lightened(0.18))
		if L.get("flowers", false):
			var pk := Color("f06aa8")
			for fp in [[4, 25], [9, 28], [14, 25], [6, 31], [12, 31], [16, 29]]:
				rc(ci, o, p, fp[0], fp[1], 1, 1, pk)
				rc(ci, o, p, fp[0] - 1, fp[1], 3, 1, pk)
				rc(ci, o, p, fp[0], fp[1] - 1, 1, 3, pk)
				rc(ci, o, p, fp[0], fp[1], 1, 1, Color("ffe08a"))
			rc(ci, o, p, 8, 22, 4, 2, Color("f8fafc"))   # kołnierzyk
		match L.wallet:
			"budget":
				rc(ci, o, p, 8, 23, 1, 4, Color("e5e7eb"))
				rc(ci, o, p, 11, 23, 1, 4, Color("e5e7eb"))
			"mid":
				rc(ci, o, p, 7, 22, 6, 2, Color("f3f4f6"))
				rc(ci, o, p, 9, 24, 2, 1, Color("f3f4f6"))
			"rich":
				rc(ci, o, p, 8, 22, 4, 4, Color("f8fafc"))
				rc(ci, o, p, 9, 23, 2, 8, Color("d4a63a"))
				rc(ci, o, p, 6, 22, 2, 10, cl.darkened(0.35))
				rc(ci, o, p, 12, 22, 2, 10, cl.darkened(0.35))
	rc(ci, o, p, 8, 19, 4, 4, skd)
	rc(ci, o, p, 5, 4, 10, 15, sk)
	if L.get("round", false):
		rc(ci, o, p, 4, 7, 12, 10, sk)
		rc(ci, o, p, 3, 9, 14, 6, sk)
		rc(ci, o, p, 5, 17, 10, 2, sk)
	rc(ci, o, p, 4, 9, 1, 4, sk)
	rc(ci, o, p, 15, 9, 1, 4, sk)
	match style:
		0:
			rc(ci, o, p, 5, 3, 10, 4, hc)
			rc(ci, o, p, 5, 7, 1, 2, hc)
			rc(ci, o, p, 14, 7, 1, 2, hc)
		1:
			rc(ci, o, p, 5, 3, 10, 5, hc)
			rc(ci, o, p, 4, 7, 2, 8, hc)
			rc(ci, o, p, 14, 7, 2, 8, hc)
		2:
			rc(ci, o, p, 5, 4, 10, 1, sk.lightened(0.2))
			rc(ci, o, p, 5, 7, 1, 3, hc.darkened(0.2))
			rc(ci, o, p, 14, 7, 1, 3, hc.darkened(0.2))
		3:
			rc(ci, o, p, 8, 1, 4, 3, hc)
			rc(ci, o, p, 5, 3, 10, 4, hc)
			rc(ci, o, p, 4, 6, 1, 3, hc)
			rc(ci, o, p, 15, 6, 1, 3, hc)
		4:
			rc(ci, o, p, 4, 3, 12, 3, Color("1f2a5c"))
			rc(ci, o, p, 4, 6, 9, 1, Color("161a4d"))
			rc(ci, o, p, 9, 2, 2, 1, Color("e6b655"))
		6:  # krótkie loki
			rc(ci, o, p, 5, 3, 10, 3, hc)
			for cx in [4, 6, 8, 10, 12, 14]:
				rc(ci, o, p, cx, 2, 2, 2, hc)
			rc(ci, o, p, 3, 5, 3, 4, hc)
			rc(ci, o, p, 14, 5, 3, 4, hc)
			rc(ci, o, p, 4, 8, 2, 1, hc.lightened(0.1))
			rc(ci, o, p, 14, 8, 2, 1, hc.lightened(0.1))
		7:  # włosy do ramion
			rc(ci, o, p, 5, 3, 10, 5, hc)
			rc(ci, o, p, 3, 5, 3, 13, hc)
			rc(ci, o, p, 14, 5, 3, 13, hc)
			rc(ci, o, p, 4, 17, 2, 2, hc.lightened(0.08))
			rc(ci, o, p, 14, 17, 2, 2, hc.lightened(0.08))
		8:  # bardzo krótkie ciemne
			rc(ci, o, p, 5, 3, 10, 3, hc)
			rc(ci, o, p, 5, 6, 1, 2, hc)
			rc(ci, o, p, 14, 6, 1, 2, hc)
		9:  # łysina z bokami (starszy pan)
			rc(ci, o, p, 5, 4, 10, 1, sk.lightened(0.2))
			rc(ci, o, p, 4, 7, 2, 4, hc)
			rc(ci, o, p, 14, 7, 2, 4, hc)
			rc(ci, o, p, 7, 4, 6, 1, hc)
		5:
			rc(ci, o, p, 4, 3, 12, 5, hc)
			rc(ci, o, p, 3, 5, 1, 4, hc)
			rc(ci, o, p, 16, 5, 1, 4, hc)
	# oczy
	rc(ci, o, p, 7, 10, 2, 2, Color.WHITE)
	rc(ci, o, p, 11, 10, 2, 2, Color.WHITE)
	rc(ci, o, p, 8, 11, 1, 1, Color("2b1d12"))
	rc(ci, o, p, 12, 11, 1, 1, Color("2b1d12"))
	var bc := hc if style != 2 else hc.darkened(0.3)
	if mood == "angry":
		rc(ci, o, p, 6, 8, 2, 1, bc)
		rc(ci, o, p, 8, 9, 1, 1, bc)
		rc(ci, o, p, 12, 8, 2, 1, bc)
		rc(ci, o, p, 11, 9, 1, 1, bc)
	else:
		rc(ci, o, p, 7, 9, 2, 1, bc)
		rc(ci, o, p, 11, 9, 2, 1, bc)
	if L.get("beard", false): rc(ci, o, p, 5, 13, 10, 5, hc)
	if L.get("stache", false):
		var sc := hc.lightened(0.15)
		rc(ci, o, p, 6, 12, 8, 2, sc)
		rc(ci, o, p, 5, 13, 2, 3, sc)
		rc(ci, o, p, 13, 13, 2, 3, sc)
	if L.get("old", false):
		rc(ci, o, p, 6, 7, 3, 1, skd)
		rc(ci, o, p, 11, 7, 3, 1, skd)
		rc(ci, o, p, 5, 12, 1, 2, skd)
		rc(ci, o, p, 14, 12, 1, 2, skd)
	var my := 15 if not L.get("beard", false) else 16
	var mc := Color("7a2e2e")
	match mood:
		"happy":
			rc(ci, o, p, 8, my, 4, 1, mc)
			rc(ci, o, p, 7, my - 1, 1, 1, mc)
			rc(ci, o, p, 12, my - 1, 1, 1, mc)
		"angry":
			rc(ci, o, p, 8, my, 4, 1, mc)
			rc(ci, o, p, 7, my + 1, 1, 1, mc)
			rc(ci, o, p, 12, my + 1, 1, 1, mc)
			rc(ci, o, p, 14, 5, 1, 2, Color("e5484d"))
		_:
			rc(ci, o, p, 8, my, 4, 1, mc)
	if L.get("bigglasses", false):
		var bc2: Color = L.get("gframe", Color("14141a"))
		for gx in [5, 10]:
			rc(ci, o, p, gx, 8, 5, 1, bc2)
			rc(ci, o, p, gx, 13, 5, 1, bc2)
			rc(ci, o, p, gx, 9, 1, 4, bc2)
			rc(ci, o, p, gx + 4, 9, 1, 4, bc2)
			rc(ci, o, p, gx + 1, 9, 1, 1, Color(1, 1, 1, 0.5))
		rc(ci, o, p, 9, 10, 2, 1, bc2)
		rc(ci, o, p, 4, 10, 1, 1, bc2)
		rc(ci, o, p, 15, 10, 1, 1, bc2)
	elif L.get("glasses", false):
		var gc := Color("1a1a1a")
		rc(ci, o, p, 6, 9, 4, 1, gc)
		rc(ci, o, p, 6, 12, 4, 1, gc)
		rc(ci, o, p, 6, 10, 1, 2, gc)
		rc(ci, o, p, 9, 10, 1, 2, gc)
		rc(ci, o, p, 10, 9, 4, 1, gc)
		rc(ci, o, p, 10, 12, 4, 1, gc)
		rc(ci, o, p, 10, 10, 1, 2, gc)
		rc(ci, o, p, 13, 10, 1, 2, gc)
	if nerv:
		rc(ci, o, p, 15, 6, 1, 2, Color("7dd3fc"))
		rc(ci, o, p, 4, 6, 1, 2, Color("7dd3fc"))
