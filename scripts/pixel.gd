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
	if style >= 10: _hair_back(ci, o, p, L)
	var newfit: bool = L.has("outfit")
	if not newfit:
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
	if newfit and not head_only: _outfit(ci, o, p, L)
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
	if style >= 10: _hair_front(ci, o, p, L)
	# oczy
	rc(ci, o, p, 7, 10, 2, 2, Color.WHITE)
	rc(ci, o, p, 11, 10, 2, 2, Color.WHITE)
	if L.has("eye"):
		var ec: Color = L.eye
		rc(ci, o, p, 8, 10, 1, 1, ec)
		rc(ci, o, p, 12, 10, 1, 1, ec)
		rc(ci, o, p, 8, 11, 1, 1, ec.darkened(0.5))
		rc(ci, o, p, 12, 11, 1, 1, ec.darkened(0.5))
	else:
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
	_facial(ci, o, p, L)
	if L.get("old", false):
		rc(ci, o, p, 6, 7, 3, 1, skd)
		rc(ci, o, p, 11, 7, 3, 1, skd)
		rc(ci, o, p, 5, 12, 1, 2, skd)
		rc(ci, o, p, 14, 12, 1, 2, skd)
	var my := 15 if not (L.get("beard", false) or L.get("beardstyle", 0) in [1, 4]) else 16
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
	if L.get("gstyle", 0) > 0 and not L.get("bigglasses", false):
		_glasses(ci, o, p, L)
	elif L.get("bigglasses", false):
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
	_extras(ci, o, p, L)
	if nerv:
		rc(ci, o, p, 15, 6, 1, 2, Color("7dd3fc"))
		rc(ci, o, p, 4, 6, 1, 2, Color("7dd3fc"))


# ================= goście: fryzury, zarost, okulary, stroje =================
static func _hair_back(ci: CanvasItem, o: Vector2, p: float, L: Dictionary) -> void:
	var hc: Color = L.hair
	match int(L.style):
		11:
			rc(ci, o, p, 4, 0, 12, 1, hc)
			rc(ci, o, p, 2, 1, 16, 9, hc)
			rc(ci, o, p, 1, 4, 1, 4, hc)
			rc(ci, o, p, 18, 4, 1, 4, hc)
			rc(ci, o, p, 3, 10, 2, 2, hc)
			rc(ci, o, p, 15, 10, 2, 2, hc)
		13:
			rc(ci, o, p, 14, 5, 4, 3, hc)
			rc(ci, o, p, 15, 7, 3, 10, hc)
			rc(ci, o, p, 16, 16, 2, 3, hc.darkened(0.15))
		14:
			rc(ci, o, p, 3, 4, 14, 13, hc)
		19:
			rc(ci, o, p, 3, 8, 14, 9, hc)
			rc(ci, o, p, 4, 16, 12, 6, hc.darkened(0.1))

static func _hair_front(ci: CanvasItem, o: Vector2, p: float, L: Dictionary) -> void:
	var hc: Color = L.hair
	var sk: Color = L.skin
	match int(L.style):
		10:  # irokez
			rc(ci, o, p, 5, 4, 10, 2, sk.darkened(0.14))
			rc(ci, o, p, 8, 0, 4, 6, hc)
			rc(ci, o, p, 9, 0, 2, 1, hc.lightened(0.2))
		11:  # afro
			rc(ci, o, p, 5, 3, 10, 2, hc)
			rc(ci, o, p, 4, 5, 1, 3, hc)
			rc(ci, o, p, 15, 5, 1, 3, hc)
		12:  # koczek
			rc(ci, o, p, 5, 3, 10, 3, hc)
			rc(ci, o, p, 5, 5, 1, 2, hc)
			rc(ci, o, p, 14, 5, 1, 2, hc)
			rc(ci, o, p, 8, 0, 4, 3, hc)
			rc(ci, o, p, 9, 0, 2, 1, hc.lightened(0.2))
		13:  # kucyk
			rc(ci, o, p, 5, 3, 10, 4, hc)
			rc(ci, o, p, 5, 6, 1, 3, hc)
			rc(ci, o, p, 14, 6, 1, 3, hc)
		14:  # bob z grzywką
			rc(ci, o, p, 5, 3, 10, 5, hc)
			rc(ci, o, p, 4, 5, 2, 11, hc)
			rc(ci, o, p, 14, 5, 2, 11, hc)
			rc(ci, o, p, 6, 7, 8, 1, hc.lightened(0.1))
		15:  # dwa kucyki
			rc(ci, o, p, 5, 3, 10, 4, hc)
			rc(ci, o, p, 2, 7, 3, 9, hc)
			rc(ci, o, p, 15, 7, 3, 9, hc)
			rc(ci, o, p, 2, 6, 3, 1, Color("e5484d"))
			rc(ci, o, p, 15, 6, 3, 1, Color("e5484d"))
		16:  # przedziałek
			rc(ci, o, p, 5, 3, 10, 4, hc)
			rc(ci, o, p, 4, 5, 1, 5, hc)
			rc(ci, o, p, 15, 5, 1, 3, hc)
			rc(ci, o, p, 5, 3, 4, 1, hc.lightened(0.2))
			rc(ci, o, p, 9, 3, 1, 3, hc.darkened(0.4))
			rc(ci, o, p, 5, 6, 5, 1, hc.lightened(0.08))
		17:  # sterczące
			rc(ci, o, p, 5, 3, 10, 3, hc)
			for x in [5, 7, 9, 11, 13]:
				rc(ci, o, p, x, 1, 2, 3, hc)
			rc(ci, o, p, 9, 0, 2, 2, hc.lightened(0.15))
			rc(ci, o, p, 4, 5, 1, 3, hc)
			rc(ci, o, p, 15, 5, 1, 3, hc)
		18:  # zaczesane do tyłu
			rc(ci, o, p, 5, 3, 10, 3, hc)
			rc(ci, o, p, 5, 3, 10, 1, hc.lightened(0.3))
			rc(ci, o, p, 4, 5, 1, 4, hc)
			rc(ci, o, p, 15, 5, 1, 4, hc)
		19:  # mullet
			rc(ci, o, p, 5, 3, 10, 4, hc)
			rc(ci, o, p, 4, 5, 1, 6, hc)
			rc(ci, o, p, 15, 5, 1, 6, hc)
		20:  # dready
			rc(ci, o, p, 5, 3, 10, 4, hc)
			rc(ci, o, p, 3, 5, 2, 17, hc)
			rc(ci, o, p, 15, 5, 2, 17, hc)
			rc(ci, o, p, 5, 6, 1, 6, hc)
			rc(ci, o, p, 14, 6, 1, 6, hc)
			rc(ci, o, p, 3, 9, 1, 12, hc.lightened(0.18))
			rc(ci, o, p, 16, 10, 1, 11, hc.lightened(0.18))
			rc(ci, o, p, 3, 14, 2, 1, Color("e6b655"))
			rc(ci, o, p, 15, 17, 2, 1, Color("e5484d"))

static func _facial(ci: CanvasItem, o: Vector2, p: float, L: Dictionary) -> void:
	var fh: Color = L.get("fh", L.hair)
	var bs: int = int(L.get("beardstyle", 0))
	match bs:
		1:  # pełna broda
			rc(ci, o, p, 5, 13, 10, 6, fh)
			rc(ci, o, p, 4, 10, 1, 5, fh)
			rc(ci, o, p, 15, 10, 1, 5, fh)
			rc(ci, o, p, 7, 15, 6, 1, fh.lightened(0.18))
		2:  # zarost 3-dniowy
			var st := Color(fh.r, fh.g, fh.b, 0.42)
			rc(ci, o, p, 5, 12, 10, 7, st)
			rc(ci, o, p, 4, 10, 1, 4, st)
			rc(ci, o, p, 15, 10, 1, 4, st)
		3:  # kozia bródka
			rc(ci, o, p, 8, 16, 4, 4, fh)
			rc(ci, o, p, 9, 20, 2, 1, fh)
		4:  # długa broda
			rc(ci, o, p, 5, 13, 10, 6, fh)
			rc(ci, o, p, 4, 10, 1, 5, fh)
			rc(ci, o, p, 15, 10, 1, 5, fh)
			rc(ci, o, p, 6, 19, 8, 4, fh)
			rc(ci, o, p, 8, 23, 4, 3, fh.darkened(0.1))
		5:  # podkówka wokół szczęki
			rc(ci, o, p, 5, 12, 1, 6, fh)
			rc(ci, o, p, 14, 12, 1, 6, fh)
			rc(ci, o, p, 5, 17, 10, 2, fh)
		6:  # bokobrody
			rc(ci, o, p, 4, 8, 2, 9, fh)
			rc(ci, o, p, 14, 8, 2, 9, fh)
		7:  # kępka pod ustami
			rc(ci, o, p, 9, 16, 2, 2, fh)
		8:  # van dyke
			rc(ci, o, p, 8, 16, 4, 4, fh)
			rc(ci, o, p, 9, 20, 2, 1, fh)
	var ss: int = int(L.get("stachestyle", 0))
	var sc: Color = fh.lightened(0.1)
	match ss:
		1: rc(ci, o, p, 7, 13, 6, 1, sc)
		2:
			rc(ci, o, p, 6, 12, 8, 2, sc)
			rc(ci, o, p, 5, 13, 2, 3, sc)
			rc(ci, o, p, 13, 13, 2, 3, sc)
		3:
			rc(ci, o, p, 6, 13, 8, 1, sc)
			rc(ci, o, p, 5, 12, 1, 2, sc)
			rc(ci, o, p, 14, 12, 1, 2, sc)
		4:
			rc(ci, o, p, 6, 12, 8, 3, sc)
			rc(ci, o, p, 5, 14, 2, 3, sc)
			rc(ci, o, p, 13, 14, 2, 3, sc)
		5: rc(ci, o, p, 7, 12, 6, 2, sc)

static func _glasses(ci: CanvasItem, o: Vector2, p: float, L: Dictionary) -> void:
	var g: Color = L.get("gcol", Color("14141a"))
	var gs: int = int(L.get("gstyle", 1))
	match gs:
		1:  # kwadratowe cienkie
			for gx in [6, 10]:
				rc(ci, o, p, gx, 9, 4, 1, g)
				rc(ci, o, p, gx, 12, 4, 1, g)
				rc(ci, o, p, gx, 10, 1, 2, g)
				rc(ci, o, p, gx + 3, 10, 1, 2, g)
		2:  # okrągłe
			for gx in [6, 10]:
				rc(ci, o, p, gx + 1, 9, 2, 1, g)
				rc(ci, o, p, gx + 1, 12, 2, 1, g)
				rc(ci, o, p, gx, 10, 1, 2, g)
				rc(ci, o, p, gx + 3, 10, 1, 2, g)
			rc(ci, o, p, 9, 10, 2, 1, g)
		3:  # przeciwsłoneczne
			rc(ci, o, p, 6, 9, 4, 3, g)
			rc(ci, o, p, 10, 9, 4, 3, g)
			rc(ci, o, p, 9, 9, 2, 1, g)
			rc(ci, o, p, 6, 9, 1, 1, Color(1, 1, 1, 0.35))
			rc(ci, o, p, 10, 9, 1, 1, Color(1, 1, 1, 0.35))
			rc(ci, o, p, 4, 9, 2, 1, g)
			rc(ci, o, p, 14, 9, 2, 1, g)
		4:  # półoprawki
			rc(ci, o, p, 6, 9, 4, 1, g)
			rc(ci, o, p, 10, 9, 4, 1, g)
			rc(ci, o, p, 9, 9, 2, 1, g)
			rc(ci, o, p, 6, 10, 4, 2, Color(0.8, 0.9, 1.0, 0.18))
			rc(ci, o, p, 10, 10, 4, 2, Color(0.8, 0.9, 1.0, 0.18))
		5:  # kocie oczy
			for gx in [6, 10]:
				rc(ci, o, p, gx, 9, 4, 1, g)
				rc(ci, o, p, gx, 12, 4, 1, g)
				rc(ci, o, p, gx, 10, 1, 2, g)
				rc(ci, o, p, gx + 3, 10, 1, 2, g)
			rc(ci, o, p, 5, 8, 1, 1, g)
			rc(ci, o, p, 14, 8, 1, 1, g)
			rc(ci, o, p, 9, 10, 2, 1, g)
		6:  # duże retro
			for gx in [5, 10]:
				rc(ci, o, p, gx, 8, 5, 1, g)
				rc(ci, o, p, gx, 13, 5, 1, g)
				rc(ci, o, p, gx, 9, 1, 4, g)
				rc(ci, o, p, gx + 4, 9, 1, 4, g)
			rc(ci, o, p, 9, 10, 2, 1, g)
		7:  # kolorowe szkła
			for gx in [6, 10]:
				rc(ci, o, p, gx, 9, 4, 3, Color(g.r, g.g, g.b, 0.55))
				rc(ci, o, p, gx, 9, 4, 1, g)
				rc(ci, o, p, gx, 11, 4, 1, g)
			rc(ci, o, p, 9, 9, 2, 1, g)

static func _extras(ci: CanvasItem, o: Vector2, p: float, L: Dictionary) -> void:
	var sk: Color = L.skin
	if L.get("freckles", false):
		var fc := sk.darkened(0.3)
		for q in [[6, 12], [8, 13], [12, 13], [13, 12], [7, 14], [11, 14]]:
			rc(ci, o, p, q[0], q[1], 1, 1, fc)
	if L.get("earring", false):
		rc(ci, o, p, 4, 13, 1, 2, Color("e6b655"))
		rc(ci, o, p, 15, 13, 1, 2, Color("e6b655"))
	var h: int = int(L.get("hat", 0))
	if h > 0:
		var c: Color = L.get("hatc", Color("1f2a5c"))
		match h:
			1:  # czapka z daszkiem
				rc(ci, o, p, 4, 2, 12, 4, c)
				rc(ci, o, p, 9, 1, 2, 1, c)
				rc(ci, o, p, 3, 6, 14, 1, c.darkened(0.3))
				rc(ci, o, p, 8, 3, 4, 2, c.lightened(0.25))
			2:  # czapka zimowa
				rc(ci, o, p, 5, 0, 10, 1, c)
				rc(ci, o, p, 4, 1, 12, 5, c)
				rc(ci, o, p, 4, 5, 12, 2, c.lightened(0.18))
				for x in [5, 7, 9, 11, 13]:
					rc(ci, o, p, x, 2, 1, 3, c.darkened(0.12))
			3:  # kapelusz
				rc(ci, o, p, 2, 5, 16, 1, c.darkened(0.25))
				rc(ci, o, p, 5, 1, 10, 4, c)
				rc(ci, o, p, 5, 4, 10, 1, c.lightened(0.35))
				rc(ci, o, p, 7, 1, 6, 1, c.lightened(0.12))

static func _outfit(ci: CanvasItem, o: Vector2, p: float, L: Dictionary) -> void:
	var d: Dictionary = Looks.OUTFITS[int(L.outfit)]
	var k: String = d.k
	var c: Color = L.cloth
	var a: Color = L.acc
	var sk: Color = L.skin
	var skd := sk.darkened(0.15)
	var hv: bool = L.get("heavy", false)
	var bx := 0 if hv else 2
	var bw := 20 if hv else 16
	var rx := bx + bw - 2
	var white := Color("f8fafc")
	var dk := c.darkened(0.3)
	var gold := Color("d4a63a")
	var silver := Color("b0b6bd")
	# baza: tułów z ramionami
	rc(ci, o, p, bx, 22, bw, 12, c)
	rc(ci, o, p, bx, 22, bw, 1, c.lightened(0.18))
	rc(ci, o, p, bx, 23, 2, 11, c.darkened(0.12))
	rc(ci, o, p, rx, 23, 2, 11, c.darkened(0.12))
	match k:
		"suit":
			if d.get("stripe", "") == "v":
				for x in range(bx + 3, bx + bw - 2, 3):
					rc(ci, o, p, x, 23, 1, 11, c.lightened(0.1))
			rc(ci, o, p, 7, 22, 6, 2, white)
			rc(ci, o, p, 8, 24, 4, 2, white)
			rc(ci, o, p, 9, 26, 2, 3, white)
			rc(ci, o, p, 5, 22, 2, 8, dk)
			rc(ci, o, p, 13, 22, 2, 8, dk)
			if d.get("vest", false):
				rc(ci, o, p, 7, 27, 6, 7, c.darkened(0.2))
				for y in [28, 30, 32]:
					rc(ci, o, p, 10, y, 1, 1, gold)
			else:
				rc(ci, o, p, 10, 31, 1, 1, dk)
			if d.get("tie", false):
				rc(ci, o, p, 9, 23, 2, 1, a)
				rc(ci, o, p, 9, 24, 2, 5, a)
				rc(ci, o, p, 9, 29, 2, 1, a.darkened(0.25))
			else:
				rc(ci, o, p, 8, 22, 4, 1, skd)
			if d.get("pocket", false):
				rc(ci, o, p, 14, 26, 2, 1, a)
				rc(ci, o, p, 14, 27, 2, 1, a.lightened(0.25))
		"shirt":
			if d.get("stripe", "") == "v":
				for x in range(bx + 1, bx + bw - 1, 2):
					rc(ci, o, p, x, 23, 1, 11, L.acc2)
			rc(ci, o, p, 6, 22, 3, 2, c.darkened(0.1))
			rc(ci, o, p, 11, 22, 3, 2, c.darkened(0.1))
			if d.get("tie", false):
				rc(ci, o, p, 9, 23, 2, 1, a)
				rc(ci, o, p, 9, 24, 2, 7, a)
				rc(ci, o, p, 9, 31, 2, 1, a.darkened(0.25))
			else:
				rc(ci, o, p, 8, 22, 4, 2, skd)
				rc(ci, o, p, 9, 24, 2, 1, skd)
				rc(ci, o, p, 10, 25, 1, 9, c.darkened(0.15))
				for y in [27, 30]:
					rc(ci, o, p, 10, y, 1, 1, dk)
			if d.get("rolled", false):
				rc(ci, o, p, bx, 27, 2, 1, c.darkened(0.25))
				rc(ci, o, p, rx, 27, 2, 1, c.darkened(0.25))
				rc(ci, o, p, bx, 28, 2, 6, sk)
				rc(ci, o, p, rx, 28, 2, 6, sk)
		"blouse":
			if d.get("bow", false):
				rc(ci, o, p, 8, 22, 4, 2, skd)
				rc(ci, o, p, 7, 23, 2, 2, a)
				rc(ci, o, p, 11, 23, 2, 2, a)
				rc(ci, o, p, 9, 23, 2, 2, a.darkened(0.2))
			else:
				rc(ci, o, p, 6, 22, 8, 2, a)
				rc(ci, o, p, 9, 24, 2, 2, a.darkened(0.15))
				rc(ci, o, p, 9, 26, 1, 4, a)
				rc(ci, o, p, 10, 26, 1, 3, a.darkened(0.12))
		"tee":
			rc(ci, o, p, bx, 27, 2, 7, sk)
			rc(ci, o, p, rx, 27, 2, 7, sk)
			if d.get("stripe", "") == "h":
				for y in range(24, 34, 2):
					rc(ci, o, p, bx + 2, y, bw - 4, 1, a)
			if d.get("vneck", false):
				rc(ci, o, p, 8, 22, 4, 2, skd)
				rc(ci, o, p, 9, 24, 2, 1, skd)
			else:
				rc(ci, o, p, 8, 22, 4, 1, skd)
			if d.get("print", false):
				rc(ci, o, p, 7, 26, 6, 4, a)
				rc(ci, o, p, 8, 27, 4, 2, c)
				rc(ci, o, p, 9, 27, 2, 1, a)
			if d.get("band", false):
				rc(ci, o, p, 8, 25, 4, 3, white)
				rc(ci, o, p, 8, 26, 1, 1, c)
				rc(ci, o, p, 11, 26, 1, 1, c)
				rc(ci, o, p, 9, 28, 2, 1, white)
				rc(ci, o, p, 7, 30, 6, 1, a.darkened(0.2))
		"hoodie":
			if d.get("block", false):
				rc(ci, o, p, bx, 23, 2, 11, a)
				rc(ci, o, p, rx, 23, 2, 11, a)
			var hd := c.darkened(0.14)
			rc(ci, o, p, 5, 20, 3, 3, hd)
			rc(ci, o, p, 12, 20, 3, 3, hd)
			rc(ci, o, p, 6, 22, 8, 1, hd)
			rc(ci, o, p, 8, 22, 4, 1, skd)
			if d.get("zip", false):
				rc(ci, o, p, 10, 23, 1, 11, Color("cfd3d8"))
				rc(ci, o, p, 5, 29, 1, 4, dk)
				rc(ci, o, p, 14, 29, 1, 4, dk)
			elif d.get("print", false):
				rc(ci, o, p, 7, 25, 6, 3, a)
				rc(ci, o, p, 8, 26, 4, 1, c)
				rc(ci, o, p, 6, 30, 8, 4, c.darkened(0.15))
			else:
				rc(ci, o, p, 8, 24, 1, 4, white)
				rc(ci, o, p, 11, 24, 1, 4, white)
				rc(ci, o, p, 8, 28, 1, 1, dk)
				rc(ci, o, p, 11, 28, 1, 1, dk)
				rc(ci, o, p, 6, 29, 8, 5, c.darkened(0.15))
				rc(ci, o, p, 6, 29, 8, 1, dk)
		"parka":
			rc(ci, o, p, 4, 20, 3, 4, a)
			rc(ci, o, p, 13, 20, 3, 4, a)
			rc(ci, o, p, 5, 22, 10, 2, a)
			rc(ci, o, p, 8, 22, 4, 1, skd)
			rc(ci, o, p, 10, 24, 1, 10, Color("9aa1a8"))
			rc(ci, o, p, 4, 29, 5, 2, c.darkened(0.25))
			rc(ci, o, p, 11, 29, 5, 2, c.darkened(0.25))
			rc(ci, o, p, 9, 24, 1, 10, Color("e08a2e"))
		"denim":
			rc(ci, o, p, 8, 22, 4, 6, a)
			rc(ci, o, p, 9, 22, 2, 1, skd)
			rc(ci, o, p, 6, 22, 2, 2, c.lightened(0.15))
			rc(ci, o, p, 12, 22, 2, 2, c.lightened(0.15))
			rc(ci, o, p, 7, 24, 1, 10, c.darkened(0.2))
			rc(ci, o, p, 12, 24, 1, 10, c.darkened(0.2))
			rc(ci, o, p, 4, 26, 3, 3, c.lightened(0.08))
			rc(ci, o, p, 13, 26, 3, 3, c.lightened(0.08))
			rc(ci, o, p, 4, 26, 3, 1, c.darkened(0.25))
			rc(ci, o, p, 13, 26, 3, 1, c.darkened(0.25))
			rc(ci, o, p, 10, 28, 1, 1, gold)
			rc(ci, o, p, 10, 31, 1, 1, gold)
		"leather":
			rc(ci, o, p, bx + 1, 23, 1, 7, c.lightened(0.25))
			rc(ci, o, p, rx, 24, 1, 5, c.lightened(0.18))
			rc(ci, o, p, 8, 22, 4, 5, a)
			rc(ci, o, p, 9, 22, 2, 1, skd)
			rc(ci, o, p, 6, 22, 2, 5, c.lightened(0.12))
			rc(ci, o, p, 12, 22, 2, 5, c.lightened(0.12))
			rc(ci, o, p, 10, 27, 1, 7, silver)
			rc(ci, o, p, 5, 29, 3, 1, silver)
			rc(ci, o, p, 12, 29, 3, 1, silver)
		"rags":
			rc(ci, o, p, 6, 22, 8, 2, a)
			rc(ci, o, p, 5, 27, 3, 3, a.darkened(0.2))
			rc(ci, o, p, 5, 27, 3, 1, a.lightened(0.15))
			rc(ci, o, p, 12, 30, 4, 3, a)
			rc(ci, o, p, 13, 24, 2, 2, Color("6b6b6b"))
			rc(ci, o, p, 8, 29, 3, 2, dk)
			rc(ci, o, p, 9, 26, 1, 1, dk)
			rc(ci, o, p, bx, 31, bw, 1, Color("7a6a4a"))
			rc(ci, o, p, 3, 33, 2, 1, dk)
		"polo":
			rc(ci, o, p, bx, 27, 2, 7, sk)
			rc(ci, o, p, rx, 27, 2, 7, sk)
			rc(ci, o, p, bx, 26, 2, 1, c.darkened(0.2))
			rc(ci, o, p, rx, 26, 2, 1, c.darkened(0.2))
			rc(ci, o, p, 6, 22, 3, 2, c.lightened(0.22))
			rc(ci, o, p, 11, 22, 3, 2, c.lightened(0.22))
			rc(ci, o, p, 9, 22, 2, 1, skd)
			rc(ci, o, p, 9, 23, 2, 4, c.darkened(0.12))
			rc(ci, o, p, 10, 24, 1, 1, white)
			rc(ci, o, p, 10, 26, 1, 1, white)
		"sweater":
			for y in range(24, 34, 3):
				rc(ci, o, p, bx, y, bw, 1, c.darkened(0.12))
			rc(ci, o, p, 6, 21, 8, 2, c.lightened(0.12))
			rc(ci, o, p, 8, 22, 4, 1, skd)
			rc(ci, o, p, bx, 27, bw, 1, a)
			for x in range(bx + 1, bx + bw - 1, 3):
				rc(ci, o, p, x, 28, 1, 1, a)
				rc(ci, o, p, x + 1, 26, 1, 1, a)
			rc(ci, o, p, bx, 31, 2, 3, c.darkened(0.22))
			rc(ci, o, p, rx, 31, 2, 3, c.darkened(0.22))
		"hawaii":
			rc(ci, o, p, bx, 27, 2, 7, sk)
			rc(ci, o, p, rx, 27, 2, 7, sk)
			rc(ci, o, p, 8, 22, 4, 3, skd)
			rc(ci, o, p, 9, 25, 2, 1, skd)
			rc(ci, o, p, 6, 22, 2, 3, a)
			rc(ci, o, p, 12, 22, 2, 3, a)
			var fl := [Color("f06aa8"), Color("ffe08a"), white]
			var qi := 0
			for q in [[4, 25], [8, 28], [13, 26], [6, 31], [12, 31], [16, 29], [10, 24]]:
				var fc: Color = fl[qi % 3]
				qi += 1
				rc(ci, o, p, q[0], q[1], 1, 1, fc)
				rc(ci, o, p, q[0] - 1, q[1], 3, 1, fc)
				rc(ci, o, p, q[0], q[1] - 1, 1, 3, fc)
				rc(ci, o, p, q[0], q[1], 1, 1, Color("e6b655"))
		"track":
			rc(ci, o, p, 6, 21, 8, 2, c.darkened(0.2))
			rc(ci, o, p, 8, 22, 4, 1, skd)
			rc(ci, o, p, 10, 23, 1, 11, silver)
			rc(ci, o, p, bx, 23, 1, 11, a)
			rc(ci, o, p, bx + bw - 1, 23, 1, 11, a)
			rc(ci, o, p, bx + 1, 23, 1, 11, a)
			rc(ci, o, p, bx + bw - 2, 23, 1, 11, a)
			rc(ci, o, p, 13, 26, 2, 1, a)
		"overcoat":
			rc(ci, o, p, 7, 22, 2, 10, dk)
			rc(ci, o, p, 11, 22, 2, 10, dk)
			rc(ci, o, p, 9, 22, 2, 3, white)
			rc(ci, o, p, 4, 20, 4, 5, a)
			rc(ci, o, p, 12, 20, 4, 5, a)
			rc(ci, o, p, 5, 24, 2, 1, a.darkened(0.15))
			rc(ci, o, p, 13, 24, 2, 1, a.darkened(0.15))
			for y in [27, 30]:
				rc(ci, o, p, 8, y, 1, 1, gold)
				rc(ci, o, p, 11, y, 1, 1, gold)
