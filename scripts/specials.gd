class_name Specials
# Silnik scenariuszy z pliku JSON (data/specials.json). Nowe scenariusze = nowe wpisy w JSON.

static var defs: Dictionary = {}
static var order: Array = []

const CODED := ["wiola", "breakdown", "repair", "filip", "outsider", "returner_bad", "returner_good", "smallroom", "jol_visit", "h_investor", "h_planner", "h_corpo", "h_dispute", "jet2_noise", "noise", "tip", "medical", "joiner_new", "joiner_late"]

static func time_for(id: String) -> int:
	load_defs()
	match id:
		"wiola", "smallroom": return U.ri(470, 700)
		"breakdown": return U.ri(480, 700) if randf() < 0.65 else U.ri(780, 1300)
		"filip": return U.ri(800, 1300)
		"outsider": return U.ri(500, 1380)
		"medical": return U.ri(500, 1300)
		"tip": return U.ri(560, 1300)
		"noise": return U.ri(1380, 1500)
		"joiner_new": return U.ri(560, 1200)
		"joiner_late": return U.ri(480, 640)
	if defs.has(id):
		var d: Dictionary = defs[id]
		var tl: String = d.get("time", "")
		if tl != "":
			var m: int = int(tl.get_slice(":", 0)) * 60 + int(tl.get_slice(":", 1))
			if m < 360: m += 1440
			return m
		if d.get("phase", "") == "morning": return U.ri(470, 700)
	return U.ri(780, 1320)

static func load_defs() -> void:
	if not defs.is_empty(): return
	var f := FileAccess.open("res://data/specials.json", FileAccess.READ)
	if f == null: return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_ARRAY: return
	for d in parsed:
		defs[d.id] = d
		order.append(d.id)

static func ids() -> Array:
	load_defs()
	return order.duplicate()

static func build(it: Dictionary) -> Dictionary:
	load_defs()
	if it.id == "drunk": return build_drunk()
	if it.id in CODED:
		return Chars.build(it)
	return build_json(defs[it.id])

static func build_json(def: Dictionary) -> Dictionary:
	var o := {}
	if def.get("nat", "") != "": o.nat = def.nat
	if def.has("fem"): o.fem = def.fem
	if def.has("age"): o.age = int(def.age)
	var g := G.mk_guest(def.get("wallet", "mid"), o)
	if def.get("card_bad", false): g.card_bad = true
	var e := G.new_enc("special", g)
	e.title = def.get("title", def.id)
	e.sid = def.id
	e.hint = def.get("hint", "")
	e.say = def.say
	e.time_label = def.get("time", "")
	e.issue = {"k": "none", "fraud": false}
	for k in def.get("init", {}): e.flags[k] = randf() < float(def.init[k])
	if def.get("id_check", false):
		if e.flags.get("minor", false): g.id.dob = G.today_u() - int(17.0 * 365.25 * 86400) - U.ri(0, 200) * 86400
		e.docs = func(): return [{"t": "id", "g": g, "nophoto": false}] + def.get("docs", [])
	else:
		e.docs = func(): return def.get("docs", [])
	e.menu = func():
		if e.pay != null: return G.pay_menu(e)
		var m: Array = []
		for op in def.options:
			if op.has("hide_if") and e.flags.get(op.hide_if, false): continue
			m.append({"label": op.label, "cls": op.get("cls", ""), "cb": func(): run_option(e, op)})
		return m
	return e

static func _match(when: Dictionary, flags: Dictionary) -> bool:
	for k in when:
		if bool(flags.get(k, false)) != bool(when[k]): return false
	return true

static func run_option(e: Dictionary, op: Dictionary) -> void:
	if op.has("reveal") or op.has("info"):
		e.flags[op.get("set", "chk")] = true
		e.pat -= float(op.get("pat", 5))
		G.S.clock += int(op.get("time", 0))
		if op.has("reveal"): G.say(op.t if e.flags.get(op.reveal, false) else op.f)
		else: G.say(op.info)
		return
	if op.get("needs_id", false) and e.flags.get("minor", false):
		G.S.today.incidents += 1
		if e.flags.get("idchk", false):
			G.end(e, {"txt": "Wiedziałeś, że jedna z osób ma 17 lat, i mimo to wynająłeś pokój. Bożena i Jolanta dowiedzą się o tym jeszcze dziś.", "sat": 5, "jol": -6, "err": true, "no_review": true})
		else:
			G.end(e, {"txt": "Nie sprawdziłeś dokumentów, a jedna z osób okazała się niepełnoletnia. Ktoś zgłosił to do Bożeny. Incydent.", "sat": 4, "jol": -4, "err": true, "no_review": true})
		return
	if op.get("dayuse", false):
		if G.free_rooms("").is_empty():
			G.say(op.get("need_msg", "Brak wolnego pokoju."))
			return
		var end_t: int = G.S.clock + 180
		var late_ok: bool = G.piotr_late_ok()
		if end_t >= 960 and not late_ok and not e.flags.get("dayuse_warned", false):
			e.flags["dayuse_warned"] = true
			G.say("Uwaga: pokój skończy się po 16:00, a Wiola już nie pracuje i Piotr dziś nie ma czasu na sprzątanie. Pokój będzie czysty dopiero jutro (wypada ze sprzedaży na dzisiejszą noc). Jeśli mimo to chcesz, wybierz ponownie.")
			return
		if not e.get("paid", false):
			G.ask_pay(e, int(op.pay), "Day Use 3h", func(): run_option(e, op), func(): G.say("Płatność anulowana. Para czeka."))
			return
		var rooms: Array = G.free_rooms("")
		rooms.sort_custom(func(a, b): return D.TYPES[a.type].tier < D.TYPES[b.type].tier)
		var dr: Dictionary = rooms[0]
		G.mark_dirty(dr, end_t, false, end_t >= 960 and late_ok)
	var cands: Array = []
	for oc in op.outcomes:
		if _match(oc.get("when", {}), e.flags): cands.append(oc)
	if cands.is_empty(): return
	var tot := 0.0
	for c in cands: tot += float(c.get("p", 1.0))
	var r := randf() * tot
	var oc: Dictionary = cands[0]
	for c in cands:
		r -= float(c.get("p", 1.0))
		if r < 0.0:
			oc = c
			break
	if oc.has("say") and not oc.has("txt"):
		G.say(oc.say)
		return
	if op.has("need_free"):
		var need: String = op.need_free
		if G.free_rooms("" if need == "any" else need).is_empty():
			G.say(op.get("need_msg", "Brak wolnego pokoju."))
			return
	var txt: String = oc.txt
	if oc.has("sell") and defs.has(e.get("sid", "")) and defs[e.sid].get("pick_rooms", false):
		var sp: Dictionary = oc.sell
		var rt: int = U.r10(G.rack(sp.get("rate_of", sp.type)) * float(sp.get("rate_mul", 1.0))) + int(sp.get("rate_add", 0))
		var args := {"txt": txt.replace("{n}", str(int(sp.qty))), "sat": oc.get("sat", 7), "jol": oc.get("jol", 0), "rev": oc.get("rev", 0), "tags": oc.get("tags", []), "no_review": oc.get("no_review", false)}
		if oc.has("later"): args["later"] = oc.later
		pick_group(e, sp, rt, args, int(sp.qty), int(sp.qty))
		return
	if oc.has("sell"):
		var s: Dictionary = oc.sell
		var base: String = s.get("rate_of", s.type)
		var rate: int = U.r10(G.rack(base) * float(s.get("rate_mul", 1.0))) + int(s.get("rate_add", 0))
		var n: int = G.sell_rooms(s.type, int(s.qty), int(s.nights), rate, s.name, s.wallet)
		if n == 0:
			G.no_room(e)
			return
		txt = txt.replace("{n}", str(n))
	var T: Dictionary = G.S.today
	if oc.has("upsell"): T.upsells += int(oc.upsell)
	if oc.has("free_up"): T.freeUp += int(oc.free_up)
	if oc.has("deep"): T.deepDisc += int(oc.deep)
	if oc.has("incident"): T.incidents += int(oc.incident)
	if oc.has("lost"): T.lost += int(oc.lost)
	if oc.has("buzz"): G.S.buzz += int(oc.buzz)
	G.end(e, {"txt": txt, "sat": oc.get("sat", 7), "jol": oc.get("jol", 0), "rev": oc.get("rev", 0), "tags": oc.get("tags", []), "always": oc.get("always", false),
		"no_review": oc.get("no_review", false), "later": oc.get("later", null), "err": oc.get("err", false)} if oc.has("later") else
		{"txt": txt, "sat": oc.get("sat", 7), "jol": oc.get("jol", 0), "rev": oc.get("rev", 0), "tags": oc.get("tags", []), "always": oc.get("always", false),
		"no_review": oc.get("no_review", false), "err": oc.get("err", false)})


# ---- grupa: gracz sam wybiera pokoje (normalne zameldowanie), pokoje faktycznie się zajmują ----
static func pick_group(e: Dictionary, sp: Dictionary, rate: int, args: Dictionary, left: int, total: int) -> void:
	var cur: int = D.TYPES[sp.type].tier
	var rooms: Array = []
	var any_ok := false
	for r in G.S.rooms:
		var st := "free"
		var tag := "wybierz"
		var ok := true
		if r.occ != null: st = "occ"; tag = "zajęty"; ok = false
		elif r.ooo: st = "ooo"; tag = "awaria"; ok = false
		elif r.ready > G.S.clock: st = "dirty"; tag = "brud %s" % U.hhmm(r.ready); ok = false
		elif D.TYPES[r.type].tier < cur: tag = "niższa kat."; ok = false
		if ok: any_ok = true
		rooms.append({"id": r.id, "type": r.type, "st": st, "tag": tag, "ok": ok})
	if not any_ok:
		if left == total: G.no_room(e)
		else:
			args.txt += " (Zabrakło pokoi: zameldowano %d z %d.)" % [total - left, total]
			G.end(e, args)
		return
	G.modal({"title": "Zameldowanie grupy · pokój %d z %d" % [total - left + 1, total], "text": "Wybierz pokój dla grupy (%s). Czyste pokoje zajmą się naprawdę." % D.TYPES[sp.type].n,
		"rooms": rooms,
		"on_room": func(id):
			for r in G.S.rooms:
				if r.id == id:
					var g := G.mk_guest(sp.get("wallet", "mid"))
					g.name = sp.name
					g.first = (sp.name as String).get_slice(" ", 0)
					g.sur = (sp.name as String).get_slice(" ", 1)
					var o := G.mk_occ(g, int(sp.nights), rate, {"sat": 7.5, "stag": e.get("sid", "") == "stag"})
					r.occ = o
					if D.TYPES[r.type].tier >= 3: G.S.today.premium += 1
					break
			if left > 1: pick_group(e, sp, rate, args, left - 1, total)
			else: G.end(e, args),
		"buttons": []})

static func build_drunk() -> Dictionary:
	var occs: Array = G.S.rooms.filter(func(r): return r.occ != null and r.occ.nightsLeft > 0 and not r.occ.ghost and not r.occ.corp)
	var real: bool = not occs.is_empty() and randf() < 0.5
	var room: Dictionary = {}
	var g: Dictionary = G.mk_guest("mid")
	var said_name: String = g.name
	if real:
		room = U.pick(occs)
		g = room.occ.g
		said_name = room.occ.name
	elif not occs.is_empty() and randf() < 0.65:
		said_name = Stay.typo_of(U.pick(occs).occ.name)   # pułapka: nazwisko podobne do prawdziwego
	var e := G.new_enc("special", g)
	e.title = "Gość bez klucza"
	e.hint = "Zapach ginu z dwóch metrów. Uśmiecha się rozbrajająco."
	e.say = "„Paaanie… nie mam kluuucza… Nazywam się %s… pokój… numer… no taki… z… cztery? Jestem gościem, serio!”" % said_name
	e.time_label = "03:05"
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	var actual: String = room.id if real else ""
	e.docs = func(): return [{"t": "paper", "title": "PRZY LADZIE · NOC", "rows": [["Gość podaje nazwisko", said_name, false], ["Dokument", "brak (został w pokoju)", false], ["Klucz", "brak", false], ["Sprawdź w KSIĄŻCE (Goście w hotelu), czy takie nazwisko jest w systemie", "", false]]}]
	var bad_for_real := func(d: float):
		if real and room.occ != null: room.occ.sat = clampf(room.occ.sat + d, 1.0, 10.0)
	e.menu = func():
		return [
			{"label": "Poproś o dokument i kartę z pokoju", "cls": "", "dis": e.flags.get("doc", false), "cb": func():
				e.flags["doc"] = true
				e.pat -= 4
				G.say("„Dokument? W pokoju, przecież mówię… zaraz, w którym? Karty też nie mam.” (nic nie pokazuje)")},
			{"label": "Zapytaj, na którym piętrze i jaka końcówka numeru pokoju", "cls": "", "dis": e.flags.get("floor", false), "cb": func():
				e.flags["floor"] = true
				e.pat -= 4
				if real: G.say("„Na końcu… chyba %s. Tak, %s!”" % [actual.substr(actual.length() - 1), actual.substr(actual.length() - 1)])
				else: G.say("„Na końcu… %d? Albo %d. Cztery, może pięć…” (strzela)" % [U.ri(1, 8), U.ri(1, 8)])},
			{"label": "Wydaj nowy klucz do pokoju gościa o tym nazwisku", "cls": "", "cb": func():
				if real:
					G.end(e, {"txt": "Nazwisko było w systemie, klucz wydany. Gość wymamrotał „dziękuję, jak brat” i poszedł spać.", "sat": 7, "jol": 1, "no_review": true})
				else:
					G.S.today.incidents += 1
					G.end(e, {"txt": "To nie był gość! Wszedł do cudzego pokoju na podstawie klucza z recepcji. Policja, awantura, reklamacja.", "sat": 1, "jol": -12, "no_review": true, "err": true})},
			{"label": "Wezwij ochronę", "cls": "", "cb": func():
				if real:
					bad_for_real.call(-3.0)
					G.end(e, {"txt": "Ochrona wyprowadziła prawdziwego gościa przed hotel, bo nazwisko było w systemie. Rano będzie o tym pamiętał (opinia po wymeldowaniu).", "sat": 3, "jol": -3, "no_review": true, "err": true})
				else:
					G.end(e, {"txt": "Ochrona wyprowadziła intruza. Nazwiska nie było w systemie, więc dobra decyzja.", "sat": 7, "jol": 3, "no_review": true})},
			{"label": "Poproś, żeby wrócił rano z dokumentem", "cls": "", "cb": func():
				if real:
					bad_for_real.call(-2.5)
					G.end(e, {"txt": "Prawdziwy gość został na korytarzu bez klucza. Spał na kanapie w lobby, rano wspomni to w opinii.", "sat": 4, "jol": -1, "no_review": true})
				else:
					G.end(e, {"txt": "Mężczyzna ponarzekał i poszedł. Nic się nie stało.", "sat": 6, "jol": 1, "no_review": true})},
		]
	return e
