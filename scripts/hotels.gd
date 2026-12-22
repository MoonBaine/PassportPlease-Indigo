class_name Hotels
# Sieć hoteli w Krakowie: relacje (−10…+10), zapełnienie zależne od profilu i dnia, telefony przy overbookingu,
# prośby innych hoteli o przyjęcie ich gości. Używamy tylko nazw hoteli, bez postaci.

const LIST := {
	"wawel": {"n": "Indigo Wawel Castle", "prof": "wknd", "pm": 0.9, "charm": "chetna", "sis": true},
	"puro": {"n": "Puro", "prof": "wknd", "pm": 0.85, "charm": "chetna"},
	"mercure": {"n": "Mercure", "prof": "corp", "pm": 0.9, "charm": "oschla"},
	"andels": {"n": "Andel's", "prof": "grp", "pm": 1.15, "charm": "cwaniak"},
	"holiday": {"n": "Holiday Inn", "prof": "corp", "pm": 0.8, "charm": "chetna"},
	"sheraton": {"n": "Sheraton", "prof": "grp", "pm": 1.3, "charm": "oschla"},
}
const PROF := {
	"corp": [0.9, 0.95, 0.95, 0.85, 0.3, 0.2, 0.4],
	"wknd": [0.3, 0.35, 0.4, 0.7, 0.95, 0.95, 0.7],
	"grp": [0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5],
}

static func mem(id: String) -> Dictionary:
	init()
	if not G.S.hmem.has(id):
		G.S.hmem[id] = {"sent": 0, "taken": 0, "declined": 0, "refused": 0, "calls": 0, "last_day": -99, "last_f": -1.0, "last_d": -99}
	return G.S.hmem[id]

# codziennie: relacje powoli wracają do zera, jeśli nie było kontaktu
static func daily() -> void:
	init()
	for id in LIST:
		var m: Dictionary = mem(id)
		var r: int = G.S.hrel[id]
		if r == 0 or G.S.day - m.last_day < 3: continue
		if randf() < (0.35 if r < 0 else 0.2):
			G.S.hrel[id] = r - signi(r)

static func init() -> void:
	var s: Dictionary = G.S
	if not s.has("hmem"): s.hmem = {}
	if not s.has("hrel"):
		s.hrel = {}
		s.hfull = {}
		s.hcalls = {}
		for k in LIST: s.hrel[k] = 0

static func rel(id: String) -> int:
	init()
	return G.S.hrel[id]

static func rel_add(id: String, d: int) -> void:
	init()
	G.S.hrel[id] = clampi(G.S.hrel[id] + d, -5, 5)

static func full(id: String) -> float:
	init()
	var key := str(G.S.day)
	if not G.S.hfull.has(key):
		G.S.hfull[key] = {}
	var day: Dictionary = G.S.hfull[key]
	if not day.has(id):
		var h: Dictionary = LIST[id]
		var base: float = PROF[h.prof][(G.S.day - 1) % 7]
		if h.prof == "grp" and randf() < 0.3: base = 0.95
		var f: float = base + U.rnd(-0.15, 0.15) + (0.1 if G.S.season == "high" else 0.0)
		day[id] = clampf(f, 0.05, 1.0)
	return day[id]

static func chance(id: String) -> float:
	var h: Dictionary = LIST[id]
	var p: float = 1.0 - full(id) * 0.95 + rel(id) * 0.08 + {"chetna": 0.08, "oschla": -0.08, "cwaniak": 0.0}[h.charm]
	p += 0.06 * minf(mem(id).taken, 3)
	p -= 0.05 * minf(mem(id).refused, 3)
	if id == "wawel":
		if rel(id) <= -3: return 0.0
		if rel(id) <= -2: p *= 0.3
	return clampf(p, 0.03, 0.95)

static func price(id: String) -> int:
	return int(U.r10(200.0 * LIST[id].pm * (1.0 + full(id))))

# jedna odpowiedź na dobę: hotel albo ma pokój, albo nie ma (bez „jednak nie”); po odmowie tego samego dnia nie można dzwonić drugi raz
static func day_answer(id: String) -> Dictionary:
	init()
	var s: Dictionary = G.S
	if not s.has("hday"): s["hday"] = {}
	var key := str(s.day)
	if not s.hday.has(key): s.hday[key] = {}
	return s.hday[key]

static func decided(id: String) -> bool:
	return day_answer(id).has(id)

static func has_room(id: String) -> bool:
	return bool(day_answer(id).get(id, false))

static func decide(id: String) -> bool:
	var d: Dictionary = day_answer(id)
	if not d.has(id):
		var ok: bool = randf() < chance(id)
		d[id] = ok
		if not ok: mem(id).refused += 1
	return d[id]

static func answer(id: String) -> String:
	var ok: bool = decide(id)
	var ch: String = LIST[id].charm
	var r := rel(id)
	if id == "wawel" and r <= -3: return "„Znowu pan? Od tygodni podbieracie nam gości. Nie.” (rozłącza się)"
	var base := ""
	if ok:
		var f := full(id)
		if f < 0.4: base = "„Mamy sporo wolnych pokoi, proszę przysyłać.”"
		elif f < 0.75: base = "„Dwa, trzy pokoje się znajdą, ale nie za darmo.”"
		else: base = "„Ostatnie pokoje, drogo, ale da się.”"
	else:
		base = U.pick(["„Jesteśmy pełni.”", "„Niestety, nic nie mamy, nawet pod schodami.”", "„Wszystko zajęte, bardzo mi przykro.”"])
	var tail: String = {"chetna": " Miło się z panem rozmawia.", "oschla": " Mam drugą linię, proszę się streszczać.", "cwaniak": " A co pan nam za to? Wiadomo, że nie za friko." if ok else " Spróbujcie u konkurencji."}[ch]
	if r >= 2: tail += " (Znamy się, dla pana coś załatwię.)" if ok else " (Dla pana bym znalazł, ale naprawdę nie mam.)"
	elif r <= -2: tail += " (Nie najlepiej się dogadujemy.)"
	return base + tail

# --- wybór hotelu przy overbookingu -----------------------------------
static func pick(res: Dictionary, comp: int, done: Callable, cancel: Callable, note: String = "") -> void:
	init()
	var btns: Array = []
	for id in LIST:
		var h: Dictionary = LIST[id]
		var calls: int = G.S.hcalls.get(id, 0)
		var tail := ""
		var mm0: Dictionary = mem(id)
		if calls >= 2 and not decided(id): tail = " · szansa ok. %d%%" % int(chance(id) * 100)
		var memo := ""
		if mm0.calls >= 3: memo += " · profil: %s" % {"corp": "korporacyjny", "wknd": "weekendowy", "grp": "grupowy"}[h.prof]
		if mm0.last_d >= 0 and mm0.last_d < G.S.day: memo += " · dz. %d: %s" % [mm0.last_d, "pełni" if mm0.last_f >= 0.8 else ("luzy" if mm0.last_f < 0.5 else "różnie")]
		if mm0.taken > 0: memo += " · wzięli od nas %d×" % mm0.taken
		var known := ""
		if decided(id): known = " · dziś: MAJĄ POKÓJ" if has_room(id) else " · dziś odmówili"
		var refused_today: bool = decided(id) and not has_room(id)
		btns.append({"label": "☎ %s · relacja %+d%s%s%s%s" % [h.n, rel(id), memo, (" · rozmów: %d" % calls) if calls > 0 else "", tail, known], "cls": "", "dis": refused_today, "cb": func():
			var first_call: bool = not decided(id)
			if first_call:
				G.S.hcalls[id] = calls + 1
				var mm: Dictionary = mem(id)
				mm.calls += 1
				mm.last_day = G.S.day
				mm.last_d = G.S.day
				mm.last_f = full(id)
				G.S.clock += 5
				G.changed.emit()
			var txt: String = answer(id)
			var b2: Array = []
			if has_room(id):
				b2.append({"label": "Poproś o przyjęcie gościa (ok. %s)" % U.zl(price(id)), "cls": "good", "cb": func(): try_send(id, res, comp, done, cancel, note)})
			b2.append({"label": "Zadzwoń gdzie indziej", "cls": "", "cb": func(): pick(res, comp, done, cancel, note)})
			G.modal({"title": "Rozmowa: %s" % h.n, "text": ("Telefon trwa, a gość stoi i się niecierpliwi (−5 min).\n" if first_call else "Hotel potwierdza to, co już ustaliliście.\n") + txt, "buttons": b2})})
	btns.append({"label": "Anuluj przeniesienie", "cls": "", "cb": cancel})
	G.modal({"title": "Dokąd przenieść gościa?", "text": note + "Który hotel zadzwonić? Każdy hotel odpowiada raz na dobę: jeśli mówi, że ma pokój, to ma, a po odmowie nie ma sensu dzwonić drugi raz. Telefon to 5 minut. Hotel w pełnym sezonie bierze nawet 2× więcej.", "buttons": btns})

static func try_send(id: String, res: Dictionary, comp: int, done: Callable, cancel: Callable, note: String) -> void:
	var h: Dictionary = LIST[id]
	mem(id).last_day = G.S.day
	mem(id).sent += 1
	done.call(price(id), h.n)

# --- hotele przenoszą do nas -------------------------------------------
static func incoming() -> Dictionary:
	init()
	var id: String = U.pick(LIST.keys())
	var h: Dictionary = LIST[id]
	var wallet: String = G.pick_wallet()
	var g: Dictionary = G.mk_guest(wallet)
	var e := G.new_enc("special", g)
	var ty: String = U.pick(["STD", "STD", "SUP", "QUE"] if wallet != "rich" else ["SUP", "PRM"])
	e.title = "Telefon z hotelu %s" % h.n
	e.hint = "Recepcja innego hotelu prosi o przyjęcie ich gościa (%s)." % D.TYPES[ty].n
	e.say = "„Dzień dobry, tu recepcja %s. Mamy problem z pokojem (awaria), czy przyjmiecie naszego gościa, %s? %s”" % [h.n, g.name, {"chetna": "Będziemy bardzo wdzięczni.", "oschla": "Proszę o szybką decyzję.", "cwaniak": "Przecież nic wam nie ubędzie."}[h.charm]]
	e.docs = func(): return []
	var go := func(prem: float, txt: String, jol: int, relup: int):
		var from := {"g": g, "type": ty, "nights": U.ri(1, 3), "lux": randf() < 0.25, "hint": U.pick(D.HINTS[wallet]), "price": U.r10(G.rack(ty) * prem), "hotel": h.n}
		G.queue_at({"kind": "walkin", "t": G.S.clock + U.ri(40, 150), "from": from})
		rel_add(id, relup)
		mem(id).taken += 1
		mem(id).last_day = G.S.day
		G.end(e, {"txt": txt, "jol": jol, "sat": 7, "no_review": true})
	e.menu = func():
		var m: Array = []
		m.append({"label": "Przyjmij gościa (cena katalogowa)", "cls": "good", "cb": func(): go.call(1.0, "Przyjąłeś gościa z %s. Relacja z hotelem rośnie, a sprzedaż też." % h.n, 1, 1)})
		m.append({"label": "Przyjmij, ale poproś o +20% (dopłata za przysługę)", "cls": "", "cb": func():
			if randf() < clampf(0.55 + 0.1 * rel(id) - 0.3 * full(id), 0.1, 0.9): go.call(1.2, "%s zgodził się na wyższą cenę. Przyjmujesz gościa." % h.n, 2, 0)
			else:
				rel_add(id, -1)
				G.end(e, {"txt": "„Dziękujemy, poszukamy gdzie indziej.” Relacja z %s spadła." % h.n, "jol": 0, "sat": 6, "no_review": true})})
		m.append({"label": "Odrzuć", "cls": "danger", "cb": func():
			mem(id).declined += 1
			mem(id).last_day = G.S.day
			var was: int = rel(id)
			rel_add(id, -2 if was >= 2 else -1)
			G.end(e, {"txt": "Odmówiłeś. Relacja z %s spada%s." % [h.n, " mocniej, bo to był lojalny partner" if was >= 2 else ""], "jol": 0, "sat": 5, "no_review": true})})
		return m
	return e
