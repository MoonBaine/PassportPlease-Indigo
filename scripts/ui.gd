extends Control
# Warstwa wizualna. Cała logika jest w G (game.gd); tutaj tylko rysujemy stan i przekazujemy kliknięcia.

const BG := Color("0e1a16")
const PANEL := Color("16302a")
const PANEL2 := Color("1d4a3d")
const GOLD := Color("e6b655")
const TXT := Color("f1ead8")
const MUT := Color("9fb8a8")
const PAPER := Color("f2ead3")
const INK := Color("2a2a2a")
const POS := Color("4cc38a")
const NEG := Color("ef6b6b")
const C_GUEST := Color("3fb8a5")    # wszystko, co dotyczy gościa przy ladzie
const C_HOTEL := Color("5b9bd5")    # pokoje, księga, prognoza, telefony
const C_TEAM := Color("b58cf0")     # relacje wewnątrz hotelu

var scene: SceneView
var l_title: Label
var l_name: Label
var l_hint: Label
var l_banner: Label
var l_say: Label
var pbar: ProgressBar
var actions_box: VBoxContainer
var docs_box: VBoxContainer
var l_cat: Label
var speech_panel: PanelContainer
var modal_panel: Control
var right_vb: VBoxContainer
var rooms_grid: GridContainer
var plan_box: VBoxContainer
var book_box: VBoxContainer
var book_tab := "off"
var revs_box: VBoxContainer
var rel_box: VBoxContainer
var v := {}                   # etykiety paska górnego
var jol_bar: ProgressBar
var jol_face: FaceView
var modal_layer: Control
var modal_box: VBoxContainer
var modal_scroll: ScrollContainer
var toast_box: VBoxContainer
var toast_hist: Array = []
var pause_lbl: Label
var last_mood := ""
var jol_look: Dictionary = Chars.staff_look("jol")
var pio_look: Dictionary = Chars.staff_look("pio")
var amb_ph := -1

func sb(c: Color, border := Color(0, 0, 0, 0), bw := 0, pad := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(pad)
	return s

func make_theme() -> Theme:
	var t := Theme.new()
	t.set_default_font_size(15)
	t.set_color("font_color", "Label", TXT)
	t.set_color("font_color", "Button", TXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_stylebox("normal", "Button", sb(PANEL2, Color("2f6b57"), 2, 8))
	t.set_stylebox("hover", "Button", sb(Color("27604f"), GOLD, 2, 8))
	t.set_stylebox("pressed", "Button", sb(Color("0f3329"), GOLD, 2, 8))
	t.set_stylebox("disabled", "Button", sb(Color("12261f"), Color("1d3a30"), 2, 8))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	return t


# ---------------------------------------------------------------- strefy panelu
func sb_left(bg: Color, accent: Color, bar := 4, pad := 8) -> StyleBoxFlat:
	var st := sb(bg, accent, 0, pad)
	st.border_width_left = bar
	st.content_margin_left = pad + bar
	return st

func zone(title: String, sub: String, accent: Color, body: Control, open := true) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var head := Button.new()
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", accent.lightened(0.35))
	head.add_theme_color_override("font_hover_color", Color.WHITE)
	var hs := sb_left(accent.darkened(0.62), accent, 6, 6)
	head.add_theme_stylebox_override("normal", hs)
	head.add_theme_stylebox_override("hover", sb_left(accent.darkened(0.5), accent, 6, 6))
	head.add_theme_stylebox_override("pressed", hs)
	head.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var bp := pc(sb_left(Color(accent.r, accent.g, accent.b, 0.06), accent.darkened(0.3), 3, 6))
	bp.add_child(body)
	bp.visible = open
	var set_txt := func(o: bool): head.text = "%s %s   %s" % ["▾" if o else "▸", title, sub]
	set_txt.call(open)
	head.pressed.connect(func():
		bp.visible = not bp.visible
		set_txt.call(bp.visible))
	box.add_child(head)
	box.add_child(bp)
	return box

func subhead(t: String, accent: Color) -> Label:
	var l := lbl(t, 12, accent.lightened(0.3))
	l.add_theme_constant_override("line_spacing", 0)
	return l

func tint(b: Button, accent: Color) -> void:
	b.add_theme_stylebox_override("normal", sb_left(PANEL2, accent, 5, 5))
	b.add_theme_stylebox_override("hover", sb_left(Color("27604f"), accent.lightened(0.3), 5, 5))

func btn(label: String, cb: Callable, cls := "") -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(0, 34)
	b.pressed.connect(cb)
	match cls:
		"good":
			b.add_theme_stylebox_override("normal", sb(Color("17775a"), Color("3fd09a"), 2, 8))
			b.add_theme_stylebox_override("hover", sb(Color("1d8f6c"), Color.WHITE, 2, 8))
		"danger":
			b.add_theme_stylebox_override("normal", sb(Color("7a2530"), Color("e0606f"), 2, 8))
			b.add_theme_stylebox_override("hover", sb(Color("96303d"), Color.WHITE, 2, 8))
		"gold":
			b.add_theme_stylebox_override("normal", sb(GOLD, Color("fff3c0"), 2, 8))
			b.add_theme_stylebox_override("hover", sb(Color("f3c970"), Color.WHITE, 2, 8))
			b.add_theme_color_override("font_color", Color("241a00"))
			b.add_theme_color_override("font_hover_color", Color("241a00"))
	return b

func lbl(t: String, size := 15, col := TXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func pc(style: StyleBox) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style)
	return p

# ---------------------------------------------------------------- budowa
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = make_theme()
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	root.add_child(build_top())
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 0)
	root.add_child(main)
	main.add_child(build_left())
	main.add_child(build_right())
	build_overlays()
	G.changed.connect(refresh)
	G.toast_msg.connect(show_toast)
	G.modal_req.connect(show_modal)
	G.modal_hide.connect(func(): modal_layer.hide(); refresh())
	if "--bot" in OS.get_cmdline_user_args():
		var Bot = load("res://scripts/bot.gd")
		var b = Bot.new()
		add_child(b)
		b.start("--smart" in OS.get_cmdline_user_args())
	elif "--talk" in OS.get_cmdline_user_args():   # próbka powitań w konsoli
		G.new_game()
		G.S.clock = 1100
		for i in 28:
			var tg := G.mk_guest(["budget", "mid", "rich"][i % 3], {"nat": ["PL", "GB", "ES", "FR", "IT", "DE", "US", "IN", "UA"][i % 9]})
			var tres := {"nights": 1 + i % 5}
			print("[%s] %s" % [tg.nat, Talk.checkin(tg, tres, i % 7 == 0, i % 10 == 0)])
		get_tree().quit()
	elif "--act2test" in OS.get_cmdline_user_args():
		G.new_game_act2(true)
		Act2.setup()
		G.S.day += 1
		G.start_day()
		print("ACT2TEST act=%d day=%d queue=%d" % [G.S.act, G.S.day, G.S.queue.size()])
		get_tree().quit()
	elif "--sizetest" in OS.get_cmdline_user_args():
		G.new_game()
		await get_tree().process_frame
		for r in get_children():
			if r is VBoxContainer and r.get_child_count() == 2:
				print("SIZETEST root_min=", r.get_combined_minimum_size(), " top=", r.get_child(0).get_combined_minimum_size())
				for c in r.get_child(1).get_children(): print("SIZETEST main:", c.get_combined_minimum_size())
		get_tree().quit()
	elif "--savetest" in OS.get_cmdline_user_args():   # sprawdzenie zapisu i wczytania stanu
		G.new_game()
		var before: String = var_to_str(G.S)
		var ok: bool = G.has_save()
		var loaded: bool = G.load_game()
		print("SAVETEST saved=%s loaded=%s same=%s day=%d" % [ok, loaded, var_to_str(G.S) == before, G.S.day])
		# te same słowniki muszą być wspólne także po wczytaniu, inaczej status rezerwacji zmienia się tylko w kopii
		var refs := 0
		var broken := 0
		G.S.grp.append({"label": "test", "arr": 3, "res": [G.S.book[0]], "attr": 0.0})
		G.S.bumped.append({"res": G.S.book[1], "comp": 0, "forced": false})
		G.S.queue.append({"kind": "special", "id": "repair", "t": 1400, "room": G.S.rooms[0].id, "res": "ok"})
		for r in G.S.rooms:
			if r.occ != null:
				G.S.queue.append({"kind": "checkout", "room": r, "occ": r.occ, "t": 1401})
				break
		G.save_game()
		G.load_game()
		for it in G.S.queue + G.S.grp.map(func(x): return {"res": x.res[0]}) + G.S.bumped:
			if typeof(it.get("res")) == TYPE_DICTIONARY:
				refs += 1
				if not G.S.book.any(func(b): return is_same(b, it.res)): broken += 1
			if typeof(it.get("room")) == TYPE_DICTIONARY:
				refs += 1
				if not G.S.rooms.any(func(x): return is_same(x, it.room) and is_same(x.occ, it.occ)): broken += 1
		G.cancel_res(G.S.book[0], 0.0)
		print("SAVETEST refs=%d broken=%d" % [refs, broken])
		get_tree().quit()
	elif "--checkout" in OS.get_cmdline_user_args():   # próbka wymeldowań i rozmów z Wiolą/Piotrem w konsoli
		G.new_game()
		G.S.clock = 540
		for i in 16:
			var cg := G.mk_guest("mid")
			var co := G.mk_occ(cg, 2, 400, {"sat": [5.0, 7.0, 8.5][i % 3], "inv_missed": i == 5})
			var ce := Checkout.build(co)
			print("[%s] %s | %s" % [ce.flags.variant, cg.temp, ce.say])
			print("     wskazówka: %s" % ce.hint)
			for it in ce.menu.call(): print("     - %s" % it.label)
		for i in 5:
			var we := Crew.wiola()
			print("[WIOLA/%s] %s" % [we.flags.kind, we.say])
			for it in we.menu.call(): print("     - %s" % it.label)
		get_tree().quit()
	elif "--repair" in OS.get_cmdline_user_args():   # test przepływu usterek
		G.new_game()
		G.S.clock = 900
		G.sell_rooms("STD", 1, 3, 300, "Test Gosc", "mid", false)
		var rm: Dictionary = G.S.rooms.filter(func(r): return r.occ != null)[0]
		for res in ["ok", "fail", "worse", "part", "next"]:
			for who in ["tad", "grz", "bog"]:
				var ee := Chars.repair({"room": rm.id, "fault": "klimatyzacja nie działa", "res": res, "who": who, "note": "n", "porter_used": who != "tad", "tad_used": who == "tad"})
				var items: Array = ee.menu.call()
				print("[repair] %s/%s: %d opcji | %s" % [res, who, items.size(), ee.title])
				if res == "part" and who == "tad":
					items[0].cb.call()
					print("[repair] ooo=%s until=%d nr_eff=%d" % [rm.ooo, rm.ooo_until, G.nr_eff()])
					rm.ooo = false
					rm.ooo_until = 0
		var e1 := Chars.breakdown()
		print("[repair] first: ", e1.title, " opcji ", e1.menu.call().size())
		get_tree().quit()
	elif "--brief" in OS.get_cmdline_user_args():
		G.new_game()
	elif "--demo" in OS.get_cmdline_user_args():
		G.new_game()
		G.modal_close()
		G.S.phase = "pm"
		G.S.clock = 960
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--clock="): G.S.clock = int(a.substr(8))
			if a == "--amb": G.S.amb = {"from": 0, "to": 9999}
		for i in G.S.queue.size():
			if G.S.queue[i].kind == "checkin":
				G.S.qi = i
				break
		if "--walkin" in OS.get_cmdline_user_args():
			G.S.queue = [{"kind": "walkin", "t": 960}]
			G.S.qi = 0
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--special="):
				G.S.queue = [{"kind": "special", "id": a.substr(10), "t": G.S.clock}]
				G.S.qi = 0
				G.S.piotr_active = false
		if "--outsider" in OS.get_cmdline_user_args():
			G.S.queue = [{"kind": "special", "id": "outsider", "t": 960}]
			G.S.qi = 0
			G.S.piotr_active = false
		G.next_guest()
		if "--piotr" in OS.get_cmdline_user_args(): Crew.piotr_start(); G.changed.emit()
		if "--toast" in OS.get_cmdline_user_args():   # podgląd powiadomień
			G.toast("%s: „Panie %s, kawa jest teraz płatna. Pięć złotych do skarbonki.” (−3 pkt)" % [G.nm("jol_short"), G.nm("me_voc")])
			G.toast("%s: „Trzeci raz dzisiaj?! Bez przesady, mam też inne obowiązki.” Poszedł, ale z miną obrażonej królowej." % G.nm("pio"))
		if "--cast" in OS.get_cmdline_user_args():   # podgląd obsady (ekran kontrolny grafik)
			var cbg := ColorRect.new()
			cbg.color = Color("1b2a2a")
			cbg.size = Vector2(1280, 400)
			add_child(cbg)
			var xx := 40
			for k in ["jol", "boz", "wio", "pio", "tad", "fil"]:
				var fv := FaceView.new(Chars.staff_look(k), 7.0)
				fv.full = true
				fv.custom_minimum_size = Vector2(140, 238)
				fv.size = Vector2(140, 238)
				fv.position = Vector2(xx, 20)
				cbg.add_child(fv)
				var tl := Label.new()
				tl.text = k
				tl.position = Vector2(xx, 360)
				cbg.add_child(tl)
				xx += 200
		if "--guests" in OS.get_cmdline_user_args():   # podgląd losowych gości (ekran kontrolny)
			var gbg := ColorRect.new()
			gbg.color = Color("9fb8a8")
			gbg.size = Vector2(1280, 720)
			add_child(gbg)
			var wl := ["budget", "mid", "rich", "mid", "budget", "rich"]
			for i in 32:
				var gl := Looks.make(wl[i % 6], i % 2 == 0, 22 + (i * 7) % 50, ["PL", "GB", "IN", "ES", "US", "FR", "DE", "IT"][i % 8], "street" if i == 31 else "guest")
				var gv := FaceView.new(gl, 3.4)
				gv.full = true
				gv.custom_minimum_size = Vector2(70, 116)
				gv.size = Vector2(70, 116)
				gv.position = Vector2(14 + (i % 16) * 79, 14 + (i / 16) * 150)
				gbg.add_child(gv)
	else:
		intro()

func chip(bar: HBoxContainer, key: String, title: String, w := 120) -> void:
	var p := pc(sb(Color("0c1f19"), Color("2f6b57"), 1, 4))
	p.custom_minimum_size = Vector2(w, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.add_child(lbl(title, 11, MUT))
	v[key] = lbl("–", 14, Color.WHITE)
	v[key].clip_text = true
	vb.add_child(v[key])
	p.add_child(vb)
	bar.add_child(p)

func build_top() -> Control:
	var p := pc(sb(Color("0a1a15"), GOLD, 0, 6))
	p.custom_minimum_size = Vector2(0, 56)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	p.add_child(bar)
	var br := VBoxContainer.new()
	br.add_theme_constant_override("separation", 0)
	br.add_child(lbl("PASSPORT, PLEASE!", 18, GOLD))
	br.add_child(lbl("RECEPCJA · OLD TOWN", 10, MUT))
	bar.add_child(br)
	chip(bar, "day", "Doba / sezon", 170)
	chip(bar, "rating", "Ocena hotelu", 85)
	chip(bar, "rev", "Przychód (cel)", 140)
	chip(bar, "occ", "Obłożenie", 80)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	var jv := VBoxContainer.new()
	jv.add_theme_constant_override("separation", 0)
	jv.add_child(lbl(G.nm("jol_short") + " · zadowolenie", 11, MUT))
	jol_bar = ProgressBar.new()
	jol_bar.custom_minimum_size = Vector2(130, 14)
	jol_bar.show_percentage = false
	jol_bar.add_theme_stylebox_override("background", sb(Color("0c1f19"), Color("2f6b57"), 1, 0))
	jol_bar.add_theme_stylebox_override("fill", sb(GOLD, Color(0, 0, 0, 0), 0, 0))
	jv.add_child(jol_bar)
	bar.add_child(jv)
	jol_face = FaceView.new(jol_look, 2.5)
	bar.add_child(jol_face)
	bar.add_child(btn("Powiadomienia", func(): show_toast_log()))
	bar.add_child(build_music_ctl())
	bar.add_child(btn("Pauza", func(): toggle_pause()))
	bar.add_child(btn("Zamknij dobę", func(): G.close_day(), "gold"))
	return p

func build_music_ctl() -> Control:
	# jeden wąski przycisk w pasku; przełącznik i głośność w małym okienku (pasek górny ma mało miejsca)
	var mb := btn("Muzyka", func(): pass)
	mb.tooltip_text = "Muzyka w tle, dzwonek i efekty"
	var pop := PopupPanel.new()
	pop.add_theme_stylebox_override("panel", sb(PANEL, GOLD, 2, 12))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pop.add_child(vb)
	var cb := CheckButton.new()
	cb.text = "Muzyka w tle"
	cb.button_pressed = Music.enabled
	cb.focus_mode = Control.FOCUS_NONE
	vb.add_child(cb)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = Music.volume
	sl.custom_minimum_size = Vector2(210, 24)
	vb.add_child(sl)
	var cs := CheckButton.new()
	cs.text = "Dzwonek i efekty"
	cs.button_pressed = Sfx.enabled
	cs.focus_mode = Control.FOCUS_NONE
	cs.toggled.connect(func(on): Sfx.set_enabled(on))
	vb.add_child(cs)
	var dim := func(): mb.modulate = Color.WHITE if Music.enabled else Color(1, 1, 1, 0.5)
	dim.call()
	cb.toggled.connect(func(on): Music.set_enabled(on); dim.call())
	sl.value_changed.connect(func(x): Music.set_volume(x))
	mb.add_child(pop)
	mb.pressed.connect(func():
		pop.reset_size()
		var sz := pop.get_contents_minimum_size()
		var pos := Vector2i(mb.get_screen_position()) + Vector2i(int(mb.size.x) - sz.x, int(mb.size.y) + 4)
		pop.popup(Rect2i(pos, sz)))
	return mb

func build_left() -> Control:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 0)
	scene = SceneView.new()
	scene.custom_minimum_size = Vector2(0, 300)
	scene.clip_contents = true
	vb.add_child(scene)
	var sp := pc(sb(PANEL, Color("2f6b57"), 2, 10))
	sp.custom_minimum_size = Vector2(0, 120)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 3)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	l_cat = lbl("", 12, C_GUEST)
	trow.add_child(l_cat)
	l_title = lbl("", 13, GOLD)
	trow.add_child(l_title)
	sv.add_child(trow)
	var who := HBoxContainer.new()
	l_name = lbl("", 17, Color.WHITE)
	who.add_child(l_name)
	pbar = ProgressBar.new()
	pbar.custom_minimum_size = Vector2(220, 12)
	pbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pbar.show_percentage = false
	pbar.add_theme_stylebox_override("background", sb(Color("0c1f19"), Color("2f6b57"), 1, 0))
	pbar.add_theme_stylebox_override("fill", sb(POS, Color(0, 0, 0, 0), 0, 0))
	who.add_child(pbar)
	sv.add_child(who)
	l_hint = lbl("", 14, Color("b9cdbf"), true)
	sv.add_child(l_hint)
	l_banner = lbl("", 14, NEG, true)
	sv.add_child(l_banner)
	var sayp := pc(sb(Color("0c1f19"), GOLD, 0, 6))
	l_say = lbl("", 16, TXT, true)
	sayp.add_child(l_say)
	sv.add_child(sayp)
	sp.add_child(sv)
	speech_panel = sp
	vb.add_child(sp)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	actions_box = VBoxContainer.new()
	actions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_box.add_theme_constant_override("separation", 4)
	var mg := MarginContainer.new()
	mg.add_theme_constant_override("margin_left", 10)
	mg.add_theme_constant_override("margin_right", 10)
	mg.add_theme_constant_override("margin_top", 8)
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.add_child(actions_box)
	scroll.add_child(mg)
	vb.add_child(scroll)
	return vb

func build_right() -> Control:
	var p := pc(sb(Color("0b1713"), Color("2f6b57"), 2, 8))
	p.custom_minimum_size = Vector2(450, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO   # panel nigdy nie poszerza okna, najwyżej przewija się w bok
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	# --- GOŚĆ
	docs_box = VBoxContainer.new()
	docs_box.add_theme_constant_override("separation", 6)
	vb.add_child(zone("GOŚĆ PRZY LADZIE", "dokumenty i rezerwacja", C_GUEST, docs_box))
	# --- HOTEL
	var hb := VBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	hb.add_child(subhead("PLAN POKOI", C_HOTEL))
	hb.add_child(lbl("zielony: czysty, do sprzedaży · czerwony: brud i godzina sprzątania · ↗ wymeldowanie", 11, MUT, true))
	rooms_grid = GridContainer.new()
	rooms_grid.columns = 8
	rooms_grid.add_theme_constant_override("h_separation", 3)
	rooms_grid.add_theme_constant_override("v_separation", 3)
	hb.add_child(rooms_grid)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 6)
	bh.add_child(subhead("KSIĄŻKA", C_HOTEL))
	for t in [["in", "Goście w hotelu"], ["res", "Rezerwacje"], ["off", "Zwiń"]]:
		var tb := btn(t[1], func():
			book_tab = t[0]
			update_book(), "")
		tb.custom_minimum_size = Vector2(0, 24)
		bh.add_child(tb)
	hb.add_child(bh)
	book_box = VBoxContainer.new()
	book_box.add_theme_constant_override("separation", 1)
	hb.add_child(book_box)
	hb.add_child(subhead("PROGNOZA I PRZYJAZDY", C_HOTEL))
	plan_box = VBoxContainer.new()
	plan_box.add_theme_constant_override("separation", 1)
	hb.add_child(plan_box)
	vb.add_child(zone("HOTEL", "pokoje, księga, prognoza", C_HOTEL, hb))
	# --- ZESPÓŁ
	rel_box = VBoxContainer.new()
	rel_box.add_theme_constant_override("separation", 4)
	vb.add_child(zone("INDIGO TEAM", "relacje wewnątrz hotelu", C_TEAM, rel_box))
	# --- OPINIE
	revs_box = VBoxContainer.new()
	revs_box.add_theme_constant_override("separation", 4)
	vb.add_child(zone("OPINIE GOŚCI", "po wymeldowaniu", GOLD, revs_box, false))
	right_vb = vb
	scroll.add_child(vb)
	p.add_child(scroll)
	return p

func build_overlays() -> void:
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_layer.hide()
	add_child(modal_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.04, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var mp := pc(sb(Color("123228"), GOLD, 3, 18))
	modal_panel = mp
	mp.custom_minimum_size = Vector2(760, 0)
	var sc := ScrollContainer.new()
	modal_scroll = sc
	sc.custom_minimum_size = Vector2(740, 60)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	modal_box = VBoxContainer.new()
	modal_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_box.add_theme_constant_override("separation", 8)
	sc.add_child(modal_box)
	mp.add_child(sc)
	cc.add_child(mp)
	toast_box = VBoxContainer.new()
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	toast_box.add_theme_constant_override("separation", 6)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	pause_lbl = lbl("PAUZA", 48, GOLD)
	pause_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_lbl.hide()
	add_child(pause_lbl)

# ---------------------------------------------------------------- odświeżanie
# Długie napisy w prawym panelu zawijają się zamiast poszerzać panel poza ekran.
func fit_labels(n: Node) -> void:
	if n == null: return
	for c in n.get_children():
		if c is Label:
			var l := c as Label
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.custom_minimum_size.x = 40.0
		fit_labels(c)

func refresh() -> void:
	if G.S.is_empty(): return
	update_top()
	update_scene()
	update_speech()
	update_docs()
	update_actions()
	update_rooms()
	update_plan()
	update_book()
	update_reviews()
	update_rel()
	fit_labels(right_vb)

func update_top() -> void:
	var S: Dictionary = G.S
	v.day.text = "Doba %d/%d · %s · %s" % [S.day, (S.week * 7), D.SEASONS[S.season].n.replace("SEZON ", "").capitalize(), U.hhmm(S.clock)]
	v.rating.text = "★ %.2f (%d)" % [G.rating(), int(S.rn)]
	var proj: float = float(S.today.extra) if S.today.has("extra") else 0.0
	for r in S.rooms:
		if r.occ != null: proj += r.occ.rate
	v.rev.text = "%s / %s" % [U.zl(proj), U.zl(S.target)]
	v.rev.add_theme_color_override("font_color", POS if proj >= S.target else (NEG if proj < S.target * 0.5 else Color.WHITE))
	var n: int = G.occupied_count()
	v.occ.text = "%d/%d (%d%%)" % [n, G.nr_eff(), int(round(n / float(G.nr_eff()) * 100.0))]
	jol_bar.value = clampf(S.jol, 0, 100)

func update_scene() -> void:
	var E = G.E
	var S: Dictionary = G.S
	scene.look = E.g.look if E != null and not E.done else {}
	scene.mood = mood_of(E)
	scene.nerv = E != null and E.g.get("nervous", false)
	scene.keys = S.rooms.map(func(r): return [r.id, G.sellable(r)])
	scene.piotr = S.piotr_active
	scene.staff = pio_look
	scene.lobby_dirty = S.lobby_dirty
	scene.season = S.season
	scene.clock = S.clock
	scene.amb = S.get("amb") != null and S.clock >= int(S.amb.from) and S.clock <= int(S.amb.to)
	scene.queue_redraw()
	last_mood = scene.mood

func mood_of(E) -> String:
	if E == null: return "neutral"
	return "happy" if E.pat > 60 else ("neutral" if E.pat > 30 else "angry")

# Rodzaj rozmowy: gość, telefon, rozmowa z zespołem. Każdy ma swój kolor ramki.
func cat_of(E: Dictionary) -> Array:
	if E.g.get("staff", false): return ["ROZMOWA Z ZESPOŁEM", C_TEAM]
	var t: String = E.title
	if E.kind in ["cancel_call", "hotelcall"] or t.begins_with("Telefon"): return ["TELEFON", C_HOTEL]
	if E.kind == "checkout": return ["WYMELDOWANIE", C_GUEST]
	return ["GOŚĆ", C_GUEST]

# usuwa dzieci od razu (queue_free zostawia je w drzewie do końca klatki)
func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

func update_speech() -> void:
	var E = G.E
	var S: Dictionary = G.S
	if E == null:
		l_title.text = "Kolejka pusta"
		l_name.text = ""
		l_hint.text = ""
		l_banner.text = ""
		l_say.text = "Cisza na recepcji. Możesz zamknąć dobę (Night Audit) i sprawdzić, jak oceni Cię %s." % G.nm("jol_short")
		pbar.value = 0
		return
	var t: String = E.time_label if E.time_label != "" else U.hhmm(S.clock)
	var cat := cat_of(E)
	l_cat.text = "● " + str(cat[0])
	l_cat.add_theme_color_override("font_color", cat[1])
	speech_panel.add_theme_stylebox_override("panel", sb(PANEL, cat[1], 2, 10))
	l_title.text = "%s · %s" % [t, E.title]
	l_name.text = (E.g.name if E.g.flag == "" else "[%s] %s" % [E.g.flag, E.g.name]) + "   "
	l_hint.text = E.hint
	if S.visitor != null:
		l_banner.text = Chars.visitor_text() + "  [zostało %d s]" % int(ceil(S.visitor.t))
	elif S.piotr_active and not S.has("piotr_story"): Crew.piotr_start()
	if S.visitor == null: l_banner.text = Crew.piotr_banner() if S.piotr_active else ""
	l_banner.add_theme_color_override("font_color", NEG if S.visitor != null else C_TEAM)
	l_say.text = Talk.gfix(E.say, E.g.flag != "" and E.g.get("fem", false))
	pbar.value = clampf(E.pat, 0, 100)

func add_row(parent: Control, k: String, val: String, bad := false) -> void:
	var h := HBoxContainer.new()
	var a := lbl(k, 13, Color("777777"))
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := lbl(val, 13, Color("b3342e") if bad else INK)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(b)
	parent.add_child(h)

func paper(title: String, rows: Array) -> PanelContainer:
	var p := pc(sb(PAPER, Color("b9ad8d"), 2, 8))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.add_child(lbl(title, 11, Color("8a6a2a")))
	for r in rows: add_row(vb, r[0], r[1], r[2])
	p.add_child(vb)
	return p

func update_docs() -> void:
	_clear(docs_box)
	var E = G.E
	if E == null or E.done:
		docs_box.add_child(lbl("Nikogo przy ladzie.", 13, MUT))
		return
	var dl: Array = E.docs.call()
	if dl.is_empty():
		docs_box.add_child(lbl("Rozmowa wewnętrzna, bez dokumentów." if E.g.get("staff", false) else "Brak dokumentów do sprawdzenia.", 13, MUT))
	for d in dl:
		match d.t:
			"id":
				var g: Dictionary = d.g
				var i: Dictionary = g.id
				var p := pc(sb(Color("e9efe3"), Color("b9ad8d"), 2, 8))
				var h := HBoxContainer.new()
				if d.get("nophoto", false):
					var ph := pc(sb(Color("c9c9c0"), Color("9a9a90"), 1, 4))
					ph.custom_minimum_size = Vector2(76, 86)
					ph.add_child(lbl("BRAK\nZDJĘCIA", 12, Color("777777")))
					h.add_child(ph)
				else:
					var face := FaceView.new(i.look, 4.5)
					h.add_child(face)
				var vb := VBoxContainer.new()
				vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				vb.add_theme_constant_override("separation", 1)
				var hd := HBoxContainer.new()
				hd.add_theme_constant_override("separation", 6)
				hd.add_child(FlagView.new(g.flag, Vector2(30, 20)))
				hd.add_child(lbl("%s · %s" % [i.country.to_upper(), "DOWÓD OSOBISTY" if g.nat == "PL" else "PASZPORT"], 11, Color("8a6a2a"), true))
				vb.add_child(hd)
				add_row(vb, "Imię i nazwisko", g.name)
				add_row(vb, "Data ur.", U.fd(i.dob))
				add_row(vb, "Wydany", U.fd(i.issue))
				add_row(vb, "Ważny do", U.fd(i.exp))
				add_row(vb, "Nr", i.no)
				h.add_child(vb)
				p.add_child(h)
				docs_box.add_child(p)
			"res":
				var r: Dictionary = d.r
				var pays := {"prepaid": "Opłacone (prepaid)", "hotel": "Płatność w hotelu", "vcc": "Wirtualna karta (VCC)", "invoice": "Faktura – firma"}
				var rows := [["Gość", r.name, false], ["Pobyt", "%s → %s (%d n.)" % [D.DAYS3[(G.S.day - 1) % 7], D.DAYS3[(G.S.day - 1 + r.nights) % 7], r.nights], false], ["Przyjazd", U.hhmm(r.arr_t), false], ["Pokój", D.TYPES[r.type].n, false], ["Stawka", U.zl(r.rate) + " / noc", false], ["Kanał", r.channel, false]]
				if r.tier >= 0 and d.get("show_tier", false): rows.append(["IHG One Rewards", "%s · %s" % [D.TIERS[r.tier], r.mem], false])
				rows.append(["Płatność", pays[r.pay], false])
				rows.append(["Taryfa", Events.tariff(r), false])
				rows.append(["Wyżywienie", "BB (ze śniadaniem)" if r.get("board", "RO") == "BB" else "RO (bez śniadania)", false])
				rows.append(["Liczba osób", str(r.get("pax", 1)), false])
				rows.append(["Płatnik", "firma" if r.pay == "invoice" else "gość (rezerwacja indywidualna)", false])
				if r.get("inv_note", false): rows.append(["Uwagi", "Faktura na firmę (dane przy meldunku)", true])
				docs_box.add_child(paper("POTWIERDZENIE REZERWACJI · " + r.code, rows))
			_:
				docs_box.add_child(paper(d.title, d.rows))

func update_actions() -> void:
	_clear(actions_box)
	var E = G.E
	if E == null:
		actions_box.add_child(btn("Zamknij dobę (Night Audit)", func(): G.close_day(), "gold"))
		return
	if E.nego != null and not E.get("deal", false) and E.pay == null and not G.S.piotr_active and not E.done:
		actions_box.add_child(build_nego(E))
	var items: Array = G.menu_items()
	var grouped: bool = items.size() >= 6 and E.kind in ["checkin", "walkin", "group", "transfer"]
	if grouped:
		var buckets := {}
		for a in items:
			var gk: String = action_group(a)
			if not buckets.has(gk): buckets[gk] = []
			buckets[gk].append(a)
		var odm: Array = buckets.get("ODMOWA", [])
		for gk in ["KONTROLA GOŚCIA", "SPRZEDAŻ", "POKÓJ I MELDUNEK"]:
			var arr: Array = buckets.get(gk, [])
			if gk == "POKÓJ I MELDUNEK": arr = arr + odm
			if arr.is_empty(): continue
			var col: Color = GROUP_COL[gk]
			var grow := HBoxContainer.new()
			grow.add_theme_constant_override("separation", 8)
			var gbar := ColorRect.new()
			gbar.color = col
			gbar.custom_minimum_size = Vector2(3, 0)
			grow.add_child(gbar)
			var gl := lbl(GROUP_SHORT[gk], 11, col.lightened(0.25))
			gl.custom_minimum_size = Vector2(64, 0)
			grow.add_child(gl)
			var gf := HFlowContainer.new()
			gf.add_theme_constant_override("h_separation", 5)
			gf.add_theme_constant_override("v_separation", 4)
			gf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for a in arr:
				var b := btn(a.label, a.cb, action_cls(a))
				b.custom_minimum_size = Vector2(0, 30)
				b.add_theme_font_size_override("font_size", 14)
				if action_cls(a) == "": tint(b, col)
				if a.get("dis", false) or G.paused: b.disabled = true
				gf.add_child(b)
			grow.add_child(gf)
			actions_box.add_child(grow)
	else:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for a in items:
			var b := btn(a.label, a.cb, action_cls(a))
			if a.get("dis", false) or G.paused: b.disabled = true
			flow.add_child(b)
		actions_box.add_child(flow)
	if G.paused: _disable_buttons(actions_box)
	if G.S.coffee_avail and not E.done and G.S.visitor == null and not G.S.piotr_active and G.modal_open == false:
		var side := HFlowContainer.new()
		var cb := btn("☕ Wyślij portiera z kawą do %s (%s)" % [G.nm("jol_short"), D.PORTERS[G.S.porter].n], func(): G.coffee_jolanta(), "")
		if G.porter_busy(): cb.disabled = true
		side.add_child(cb)
		actions_box.add_child(side)

const GROUP_ORDER := ["KONTROLA GOŚCIA", "SPRZEDAŻ", "POKÓJ I MELDUNEK", "ODMOWA"]
const GROUP_SHORT := {"KONTROLA GOŚCIA": "GOŚĆ", "SPRZEDAŻ": "SPRZEDAŻ", "POKÓJ I MELDUNEK": "POKÓJ", "ODMOWA": "ODMOWA"}
const GROUP_COL := {"KONTROLA GOŚCIA": Color("3fb8a5"), "SPRZEDAŻ": Color("e6b655"), "POKÓJ I MELDUNEK": Color("4cc38a"), "ODMOWA": Color("ef6b6b")}

func action_group(a: Dictionary) -> String:
	var low := (a.label as String).to_lower()
	if action_cls(a) == "danger" and not low.contains("zapis"): return "ODMOWA"
	for k in ["dokument", "sprawdź", "faktur"]:
		if low.contains(k): return "KONTROLA GOŚCIA"
	if low.contains("voucher") or low.contains("gotowy za"): return "KONTROLA GOŚCIA"
	for k in ["zaproponuj", "zapis do klubu", "członkostwo", "rozpoznaj status", "wczesny check-in", "welcome", "wyższej", "śniadan", "wycieczk"]:
		if low.contains(k): return "SPRZEDAŻ"
	for k in ["pokój", "pokoju", "pobierz", "obciąż", "zamelduj", "zatwierdź", "wiol", "przechowaj", "oddeleguj", "gotowy za", "zwolnij", "kontrakt", "hotelu partner"]:
		if low.contains(k): return "POKÓJ I MELDUNEK"
	return "KONTROLA GOŚCIA"

# Podpowiedzi kolorem są wyłączone: czerwone są tylko odmowy i wezwanie ochrony, reszta wygląda tak samo.
func action_cls(a: Dictionary) -> String:
	var c: String = a.get("cls", "")
	if c == "gold": return c
	var low := (a.label as String).to_lower()
	for k in ["odmów", "odmow", "odeślij", "ochron", "anuluj płatność", "zakończ rozmowę"]:
		if low.contains(k): return "danger"
	return ""

func _disable_buttons(n: Node) -> void:
	for c in n.get_children():
		if c is Button: (c as Button).disabled = true
		_disable_buttons(c)

func build_nego(E: Dictionary) -> Control:
	var n: Dictionary = E.nego
	var p := pc(sb(Color("0c1f19"), Color("2f6b57"), 2, 10))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.add_child(lbl("Cena katalogowa: %s / noc%s · %d n. · %s: „poniżej 80%% katalogu nie schodzimy”" % [U.zl(G.rack(E.type)), (" · %d pokoi" % E.qty) if E.kind == "group" else "", E.nights, G.nm("jol_short")], 13, MUT, true))
	vb.add_child(lbl("Cierpliwość gościa: %s%s · Twoja umiejętność negocjacji: %d (+%d%% do ceny)" % ["●".repeat(maxi(n.pat, 0)), "○".repeat(maxi(n.max - n.pat, 0)), G.S.nego_skill, int(round(1.5 * mini(G.S.nego_skill, 8)))], 13, GOLD, true))
	var h := HBoxContainer.new()
	var sl := HSlider.new()
	sl.min_value = n.lo
	sl.max_value = n.hi
	sl.step = 10
	sl.value = n.value
	sl.custom_minimum_size = Vector2(320, 24)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pl := lbl("   " + U.zl(n.value) + "   ", 22, GOLD)
	sl.value_changed.connect(func(val: float):
		n.value = int(val)
		pl.text = "   " + U.zl(val) + "   ")
	h.add_child(sl)
	h.add_child(pl)
	h.add_child(btn("Zaproponuj cenę", func(): Stay.propose(E, int(n.value)), "gold"))
	vb.add_child(h)
	if n.counter > 0:
		vb.add_child(btn("Przyjmij ofertę gościa: %s" % U.zl(n.counter), func(): Stay.accept_deal(E, int(n.counter)), ""))
	p.add_child(vb)
	return p

func update_rooms() -> void:
	_clear(rooms_grid)
	var tcol := {"QUE": Color("6b7280"), "STD": Color("2f6b57"), "SUP": Color("8c97ee"), "PRM": Color("7fe3ff"), "APT": GOLD}
	for r in G.S.rooms:
		var col := Color("1d4a3d")
		var tx := "czysty"
		if r.occ != null:
			col = Color("5a2a3a")
			tx = "%dn" % r.occ.nightsLeft
			if r.occ.nightsLeft <= 0: tx = "↗" + U.hhmm(r.occ.leave_at)
			elif r.occ.get("ghost", false): tx = "no-show"
		elif r.ooo:
			col = Color("6b5a1a")
			tx = "awaria"
		elif r.ready > G.S.clock:
			col = Color("3a3a22")
			tx = "brud " + U.hhmm(r.ready)
		var p := pc(sb(col, tcol[r.type], 2, 3))
		p.custom_minimum_size = Vector2(46, 0)
		p.tooltip_text = D.TYPES[r.type].n + ((" – %s (%d n., %s)" % [r.occ.name, r.occ.nightsLeft, U.zl(r.occ.rate)]) if r.occ != null else "")
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		var a := lbl(r.id, 12, Color.WHITE)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := lbl(tx, 9, MUT)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(a)
		vb.add_child(b)
		p.add_child(vb)
		rooms_grid.add_child(p)

func update_book() -> void:
	_clear(book_box)
	var S: Dictionary = G.S
	if S.is_empty() or book_tab == "off": return
	if book_tab == "in":
		var n := 0
		for r in S.rooms:
			if r.occ != null and r.occ.nightsLeft > 0 and not r.occ.ghost:
				book_box.add_child(lbl("%s · %s · zostało %d n. · %s/noc" % [r.id, r.occ.name, r.occ.nightsLeft, U.zl(r.occ.rate)], 11, TXT))
				n += 1
		if n == 0: book_box.add_child(lbl("(brak gości w hotelu)", 11, MUT))
	else:
		var n2 := 0
		for res in S.book:
			if res.status in ["booked"] and res.arr >= S.day and res.arr <= S.day + 6:
				book_box.add_child(lbl("%s · %s · %s · %d n. · %s%s" % [D.DAYS3[(res.arr - 1) % 7], U.hhmm(res.arr_t), res.name, res.nights, D.TYPES[res.type].n.get_slice(" ", 0), (" · IHG %s" % D.TIERS[res.tier]) if (res.tier >= 0 and res.tier_shown) else ""], 11, MUT))
				n2 += 1
		if n2 == 0: book_box.add_child(lbl("(brak rezerwacji w oknie 7 dni)", 11, MUT))

func update_plan() -> void:
	_clear(plan_box)
	var S: Dictionary = G.S
	var fc: Array = G.forecast()
	for f in fc:
		var t := "%s%s: przyj. %d · wyj. %d · obł. %d%%%s" % ["DZIŚ " if f.d == S.day else "", f.name, f.arr, f.dep, int(round(f.occ * 100.0 / G.nr_eff(f.d))), (" ⚠ overbooking %d" % f.over) if f.over > 0 else ""]
		plan_box.add_child(lbl(t, 12, NEG if f.over > 0 else (TXT if f.d == S.day else MUT)))
	plan_box.add_child(lbl("Jeszcze dziś przyjadą:", 12, GOLD))
	var n := 0
	for i in range(S.qi, S.queue.size()):
		var it: Dictionary = S.queue[i]
		if it.kind in ["checkin", "noshow"]:
			var rs: Dictionary = it.res
			var tr := (" · IHG %s" % D.TIERS[rs.tier]) if (rs.tier >= 0 and rs.tier_shown) else ""
			plan_box.add_child(lbl("%s %s · %s · %d n.%s" % [U.hhmm(rs.arr_t), rs.name, D.TYPES[rs.type].n.get_slice(" ", 0), rs.nights, tr], 11, MUT))
			n += 1
	if n == 0: plan_box.add_child(lbl("(nikt)", 11, MUT))
	var info: Dictionary = G.overbook_info()
	if info.over > 0:
		plan_box.add_child(btn("⚠ Overbooking: brakuje %d pok. – rozwiąż" % info.over, func(): if not G.modal_open: Bump.open(func(): G.changed.emit()), "danger"))

func update_reviews() -> void:
	_clear(revs_box)
	for r in G.S.reviews.slice(0, 6):
		var col: Color = NEG if r.score <= 4 else (GOLD if r.score <= 7 else POS)
		var p := pc(sb(PANEL, col, 0, 6))
		p.add_theme_stylebox_override("panel", sb(PANEL, col, 1, 6))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		vb.add_child(lbl("%s/10 · %s · %s, doba %d" % [r.score, r.name, r.site, r.day], 12, col))
		vb.add_child(lbl("„%s”" % r.text, 12, TXT, true))
		p.add_child(vb)
		revs_box.add_child(p)

func update_rel() -> void:
	for c in rel_box.get_children():
		rel_box.remove_child(c)
		c.queue_free()
	var S: Dictionary = G.S
	rel_box.add_child(subhead("RELACJE (−10 … +10)", C_TEAM))
	var rows := [[G.nm("tad"), "technik", S.rel.tad], [G.nm("wio"), "sprzątanie", S.rel.wio], [G.nm("pio"), "sprzątanie", S.rel.pio], [G.nm("boz"), "kierowniczka", S.rel.boz], [G.nm("fil"), "prezes", S.rel.fil]]
	for r in rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var nl := lbl("%s" % r[0], 14, TXT)
		nl.custom_minimum_size = Vector2(76, 0)
		h.add_child(nl)
		var rl := lbl(r[1], 11, MUT)
		rl.custom_minimum_size = Vector2(84, 0)
		h.add_child(rl)
		h.add_child(RelBar.new(int(r[2])))
		var vl := lbl("%s%d" % ["+" if r[2] > 0 else "", r[2]], 14, POS if r[2] > 0 else (NEG if r[2] < 0 else MUT))
		vl.custom_minimum_size = Vector2(30, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(vl)
		rel_box.add_child(h)
	var bm: float = G.boz_mood()
	rel_box.add_child(lbl("%s dziś: %s" % [G.nm("boz"), ("czepia się" if (bm > 0.4 or S.boz.alert > 0) else ("ogląda kotki" if bm < -0.35 else "neutralna"))], 13, TXT))
	rel_box.add_child(subhead("TY", C_TEAM))
	rel_box.add_child(lbl("Zdrowie %d%%%s · haki na Bożenę %d · plotki %d" % [S.hp, " (kontuzja)" if S.injury > 0 else "", S.evidence, S.rumors], 13, MUT, true))
	rel_box.add_child(lbl("Portier: %s · prowizje %s · frustracja %d/4" % [D.PORTERS[S.porter].n, U.zl(S.kick), S.frus], 13, MUT, true))
	if S.act == 1:
		rel_box.add_child(lbl("Do awansu: %d/%d pkt · Jolanta %d/%d" % [int(Campaign.raise_score()), int(Campaign.NEED_PROMO), int(S.jol), int(Campaign.NEED_JOL)], 13, POS if Campaign.promo_ok() else GOLD, true))
		rel_box.add_child(btn("Co liczy się do awansu?", func(): if not G.modal_open: Campaign.show_goal()))
	Hotels.init()
	var hs: Array = []
	for hid in Hotels.LIST: hs.append("%s %+d" % [Hotels.LIST[hid].n.split(" ")[0], Hotels.rel(hid)])
	rel_box.add_child(subhead("HOTELE PARTNERSKIE", C_TEAM))
	rel_box.add_child(lbl(" · ".join(hs), 13, MUT, true))
	if S.act == 2:
		rel_box.add_child(subhead("AKT II", C_TEAM))
		rel_box.add_child(lbl("Tydzień %d/4 · pojedynek z %s %d:%d · haki %d · zespół %d · podejrzliwość %d · grafik: %s" % [S.a2_week, G.nm("jol_short"), S.duel_w, S.duel_l, S.ev_jol, S.team, S.susp, {"std": "standard", "extra": "dodatkowa osoba", "save": "cięcia"}[S.sched]], 13, MUT, true))
	if S.affair >= 1: rel_box.add_child(lbl("Gabinet %s: poziom %d · poparcie u %s: %d" % [G.nm("jol_short"), S.affair, G.nm("boz"), S.lobby], 13, MUT, true))
	if S.lobby_dirty: rel_box.add_child(lbl("Lobby jest brudne! Goście to widzą.", 14, NEG))

func _process(_d: float) -> void:
	if scene != null and scene.amb:
		var ph: int = int(Time.get_ticks_msec() / 220) % 2
		if ph != amb_ph:
			amb_ph = ph
			scene.queue_redraw()
	if not G.S.is_empty() and G.S.visitor != null:
		l_banner.text = Chars.visitor_text() + "  [zostało %d s]" % int(ceil(maxf(G.S.visitor.t, 0.0)))
	if G.S.is_empty() or G.E == null or G.E.done: return
	pbar.value = clampf(G.E.pat, 0, 100)
	var col: Color = POS if G.E.pat > 60 else (GOLD if G.E.pat > 30 else NEG)
	(pbar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = col
	var m := mood_of(G.E)
	if m != last_mood:
		last_mood = m
		scene.mood = m
		scene.queue_redraw()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_SPACE and not G.modal_open:
		toggle_pause()

func toggle_pause() -> void:
	G.paused = not G.paused
	pause_lbl.visible = G.paused
	update_actions()   # na pauzie nie da się obsługiwać gości

# ---------------------------------------------------------------- toast i modal
# powiadomienia: na środku lewej kolumny, nad panelem rozmowy; kolorowa ramka wg nadawcy, czas zależy od długości
func toast_color(t: String) -> Color:
	if t.begins_with(G.nm("jol_short")): return GOLD
	if t.begins_with(G.nm("wio")): return Color("e08a2e")
	if t.begins_with(G.nm("pio")): return Color("3fd09a")
	if t.begins_with(G.nm("tad")): return Color("6aa6e8")
	if t.begins_with(G.nm("boz")): return Color("e56fa8")
	if t.begins_with(G.nm("fil")): return Color("b58cf0")
	return Color("8fa89c")

func place_toasts() -> void:
	if toast_box == null or scene == null: return
	var r := scene.get_global_rect()
	if r.size.x < 200.0: r = Rect2(0, 67, 875, 300)
	var w := minf(620.0, r.size.x - 40.0)
	# powiadomienia siadają na zielonych kafelkach lady (dolny pas sceny)
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	toast_box.custom_minimum_size = Vector2(w, 70)
	toast_box.size = Vector2(w, 70)
	toast_box.position = Vector2(r.position.x + (r.size.x - w) / 2.0, r.position.y + 296.0 - 70.0)

func _toast_bottom_align() -> void:
	if toast_box == null or scene == null: return
	var r := scene.get_global_rect()
	if r.size.x < 200.0: r = Rect2(0, 67, 875, 300)
	var h: float = maxf(60.0, toast_box.get_combined_minimum_size().y)
	toast_box.size.y = h
	toast_box.position.y = r.position.y + 296.0 - h
	if G.modal_open and modal_panel != null:   # okno wyniku zostaje na wierzchu, powiadomienie siada pod nim
		var mr := modal_panel.get_global_rect()
		toast_box.position.y = minf(mr.end.y + 8.0, size.y - h - 4.0)

func show_toast(t: String) -> void:
	toast_hist.append("D%d %s  %s" % [int(G.S.get("day", 1)), U.hhmm(int(G.S.get("clock", 0))), t])
	if toast_hist.size() > 40: toast_hist.pop_front()
	place_toasts()
	var col := toast_color(t)
	var p := pc(sb(Color("0c1f19d8"), col, 2, 6))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(toast_box.custom_minimum_size.x, 0)
	var l := lbl(t, 13, TXT, true)
	l.custom_minimum_size = Vector2(toast_box.custom_minimum_size.x - 30.0, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.modulate.a = 0.0
	toast_box.add_child(p)
	toast_box.size = Vector2(toast_box.custom_minimum_size.x, 70)
	_toast_bottom_align.call_deferred()
	get_tree().create_timer(0.08).timeout.connect(_toast_bottom_align)
	var kids: Array = toast_box.get_children()
	for i in range(maxi(0, kids.size() - 1)):
		toast_box.remove_child(kids[i])
		kids[i].queue_free()
	var secs := clampf(1.5 + t.length() * 0.055, 4.0, 10.0)
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 0.86, 0.25)
	tw.tween_interval(secs)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

func show_toast_log() -> void:
	var txt := "\n\n".join(toast_hist.slice(maxi(0, toast_hist.size() - 15)))
	if txt == "": txt = "Na razie nic się nie wydarzyło."
	G.modal({"title": "Ostatnie powiadomienia", "text": txt, "buttons": [{"label": "Zamknij", "cb": func(): pass, "cls": "gold"}]})

func intro() -> void:
	var btns: Array = [{"label": "Rozpocznij zmianę ▶", "cb": func(): G.new_game(), "cls": "gold", "id": "begin"}]
	if G.test_mode():
		btns.append({"label": "Przejdź od razu do Aktu II (test)", "cb": func(): G.new_game_act2(), "cls": "", "id": "act2"})
		btns.append({"label": "Akt II z wątkiem romansu (test)", "cb": func(): G.new_game_act2(true), "cls": "", "id": "act2love"})
	if G.has_save():
		btns.append({"label": "Wczytaj zapis (początek ostatniej doby)", "cb": func(): if not G.load_game(): G.new_game(), "cls": "", "id": "load"})
	G.modal({"title": "PASSPORT, PLEASE!", "text": "RECEPCJA · %s\n\nJesteś Arek. Na recepcji stoisz od lat i widziałeś już wszystko: gości bez rezerwacji, rezerwacje bez gości, kierowników z nowymi pomysłami co miesiąc. Tym razem miarka się przebrała. Po dziesięciu latach w firmie nie dostałeś podwyżki, premia świąteczna wystarczyła na choinkę bez bombek, a w losowaniu pobytu w hotelu za granicą na wigilii pracowniczej wyciągnięto każdego, tylko nie Ciebie.\n\nPostanowiłeś, że od dziś to Ty trzymasz tę recepcję w garści. Albo coś się zmieni, albo składasz wypowiedzenie. Masz na to %d tygodnie. Do awansu na zastępcę potrzebujesz %d punktów i zadowolenia Jolanty na poziomie co najmniej %d, a gdy spadnie ono do zera, wylatujesz. Uważaj też na plotki, bo w tym hotelu potrafią skończyć karierę.\n\nPrzed świętami Kraków pęka w szwach. Jolanta zmienia ceny w ciągu dnia i chce 100%% obłożenia po jak najlepszej cenie. Wiola sprząta i narzeka, Tadek naprawia albo mówi „przecież działa”, Piotr gada, Bożena ma humory, a prezes Filip przysyła gości, którym nie wolno odmówić. Każda decyzja zostawia opinię i zmienia relacje.\n\nSpacja = pauza. Gra fanowska, postacie są fikcyjne." % [G.nm("hotel").to_upper(), Campaign.MAX_WEEKS, int(Campaign.NEED_PROMO), int(Campaign.NEED_JOL)],
		"buttons": btns})

func show_modal(d: Dictionary) -> void:
	_clear(modal_box)
	modal_box.add_child(lbl(d.title, 26, GOLD))
	if d.has("text"):
		modal_box.add_child(lbl(d.text, 16, TXT, true))
	for ln in d.get("lines", []):
		var col: Color = POS if ln.cls == "pos" else (NEG if ln.cls == "neg" else (GOLD if ln.cls == "gold" else TXT))
		modal_box.add_child(lbl(ln.t, 15, col, true))
	if d.has("jolbox"):
		var jb: Dictionary = d.jolbox
		var p := pc(sb(Color("0c1f19"), Color("2f6b57"), 2, 10))
		var h := HBoxContainer.new()
		h.add_child(FaceView.new(jol_look, 4.0))
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_child(lbl(jb.who, 15, GOLD))
		vb.add_child(lbl(jb.text, 15, TXT, true))
		if jb.get("goal", "") != "": vb.add_child(lbl("Cel dnia: " + jb.goal, 14, GOLD, true))
		h.add_child(vb)
		p.add_child(h)
		modal_box.add_child(p)
	if d.has("table"):
		var gr := GridContainer.new()
		gr.columns = 2
		gr.add_theme_constant_override("h_separation", 24)
		for r in d.table:
			var a := lbl(r[0], 14, MUT, true)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gr.add_child(a)
			var b := lbl(r[1], 14, POS if r[2] == "pos" else (NEG if r[2] == "neg" else Color.WHITE), true)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gr.add_child(b)
		modal_box.add_child(gr)
	if d.get("review") != null:
		var r: Dictionary = d.review
		var col: Color = NEG if r.score <= 4 else (GOLD if r.score <= 7 else POS)
		var p := pc(sb(PANEL, col, 2, 8))
		var vb := VBoxContainer.new()
		vb.add_child(lbl("Nowa opinia: %d/10 · %s · %s" % [r.score, r.name, r.site], 14, col))
		vb.add_child(lbl("„%s”" % r.text, 14, TXT, true))
		p.add_child(vb)
		modal_box.add_child(p)
	elif d.get("no_rv_note", false):
		modal_box.add_child(lbl("Opinia pojawi się dopiero po wymeldowaniu gościa.", 13, MUT))
	elif d.has("review"):
		modal_box.add_child(lbl("Gość nie zostawił opinii.", 13, MUT))
	if d.has("rooms"):
		var gr := GridContainer.new()
		gr.columns = 4
		gr.add_theme_constant_override("h_separation", 8)
		gr.add_theme_constant_override("v_separation", 8)
		for r in d.rooms:
			var b := btn("%s · %s\n%s" % [r.id, (D.TYPES[r.type].n as String).get_slice(" ", 0), r.tag], func():
				G.modal_close()
				d.on_room.call(r.id), "")
			b.disabled = not r.ok
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 52)
			gr.add_child(b)
		modal_box.add_child(gr)
	var bh := HFlowContainer.new()
	bh.add_theme_constant_override("h_separation", 10)
	bh.add_theme_constant_override("v_separation", 8)
	for bd in d.get("buttons", []):
		var mb := btn(bd.label, func():
			G.modal_close()
			bd.cb.call(), bd.get("cls", ""))
		mb.disabled = bool(bd.get("dis", false))
		bh.add_child(mb)
	modal_box.add_child(bh)
	modal_layer.show()
	modal_scroll.custom_minimum_size.y = 60
	call_deferred("_fit_modal")

func _fit_modal() -> void:
	await get_tree().process_frame
	modal_scroll.custom_minimum_size.y = minf(modal_box.get_combined_minimum_size().y + 6.0, size.y - 90.0)
