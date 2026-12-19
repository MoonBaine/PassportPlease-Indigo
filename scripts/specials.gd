class_name Specials
# Silnik scenariuszy z pliku JSON (data/specials.json). Nowe scenariusze = nowe wpisy w JSON.

static var defs: Dictionary = {}
static var order: Array = []

const CODED := ["wiola", "breakdown", "filip", "outsider", "returner_bad", "returner_good", "smallroom", "jol_visit", "h_investor", "h_planner", "h_corpo", "h_dispute", "jet2_noise"]

static func time_for(id: String) -> int:
	load_defs()
	match id:
		"wiola", "smallroom": return U.ri(470, 700)
		"breakdown": return U.ri(480, 700) if randf() < 0.65 else U.ri(780, 1300)
		"filip": return U.ri(800, 1300)
		"outsider": return U.ri(500, 1380)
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
	var arr: Array = JSON.parse_string(f.get_as_text())
	for d in arr:
		defs[d.id] = d
		order.append(d.id)

static func ids() -> Array:
	load_defs()
	return order.duplicate()

static func build(it: Dictionary) -> Dictionary:
	load_defs()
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
