class_name Act2
# Akt II: zastępca kierownika recepcji. Więcej presji czasu (grafik, kolejki, terminy grup), pojedynek sprzedażowy z Jolantą,
# dalszy ciąg romansu (większe ryzyko, podejrzliwość Jolanty) i kilka dróg do przejęcia hotelu, z Filipem jako ostatnim słowem.

const MAXW := 4

static func setup() -> void:
	var s: Dictionary = G.S
	s.act = 2
	s.a2_week = 1
	s.sched = "std"
	s.team = 0
	s.ev_jol = 0
	s.susp = 0
	s.duel_w = 0
	s.duel_l = 0
	s.grp = []
	s.raised = true
	s.rumors = maxi(s.rumors - 1, 0)

static func ct_mul() -> float:
	if G.S.act != 2: return 1.0
	return {"extra": 0.8, "std": 1.0, "save": 1.25}[G.S.sched]

static func decay_mul() -> float:
	if G.S.act != 2: return 1.0
	return {"extra": 0.88, "std": 1.05, "save": 1.2}[G.S.sched]

# ---------------- wejście do aktu II ----------------
static func intro(kind: String) -> void:
	var s: Dictionary = G.S
	var jn: String = G.nm("jol_short")
	var bn: String = G.nm("boz")
	var love: bool = kind == "deputy_love"
	var t := "Zastępca kierownika recepcji. Nowa plakietka, nowy grafik i %s, która „wspiera Cię na każdym kroku”." % bn
	if s.affair >= 1: t += "\n%s patrzy na Ciebie dłużej niż to wymaga służbowo. Romans można kontynuować, ale teraz ryzyko jest większe: Piotr widzi więcej, %s liczy plotki, a %s zaczyna się zastanawiać, czy Ty nie jesteś dla niej zagrożeniem." % [jn, bn, jn]
	if love: t += "\nWszyscy wiedzą, skąd poparcie. Nikt nie powie tego głośno."
	t += "\n\nCel Aktu II: przejąć kontrolę nad hotelem. Masz %d tygodnie. Filip (prezes) ma ostatnie słowo. Drogi do celu: wyniki (pojedynek sprzedażowy z %s), haki na %s, poparcie zespołu albo wspólny plan z nią (jeśli łączy Was coś więcej)." % [MAXW, jn, jn]
	G.modal({"title": "Akt II: nowe obowiązki", "text": t, "buttons": [{"label": "Zaczynamy ▶", "cls": "gold", "id": "nextday", "cb": func():
		setup()
		G.S.week += 1
		G.S.day += 1
		schedule_modal(func(): G.start_day())}]})

static func schedule_modal(next: Callable) -> void:
	var s: Dictionary = G.S
	var b: Array = []
	var pick := func(k: String):
		s.sched = k
		G.modal_close()
		next.call()
	b.append({"label": "Standardowa obsada (bez zmian)", "cls": "", "cb": func(): pick.call("std")})
	b.append({"label": "Dodatkowa osoba po południu (−450 zł/dobę, szybsze sprzątanie, spokojniejsi goście)", "cls": "good", "cb": func(): pick.call("extra")})
	b.append({"label": "Cięcia (+250 zł/dobę, wolniejsze sprzątanie, więcej kolejek, zespół kręci nosem)", "cls": "danger", "cb": func(): pick.call("save")})
	G.modal({"title": "Grafik na tydzień %d (Akt II)" % s.a2_week, "text": "Jako zastępca układasz obsadę. Sprzątanie po południu, cierpliwość gości w kolejce i nastrój zespołu zależą od tej decyzji. %s patrzy na koszty." % G.nm("jol_short"), "buttons": b})

static func next_week() -> void:
	var s: Dictionary = G.S
	s.a2_week += 1
	s.week += 1
	s.day += 1
	schedule_modal(func(): G.start_day())

# ---------------- codzienne ----------------
static func daily() -> void:
	var s: Dictionary = G.S
	if s.act != 2: return
	var cost: int = {"extra": -450, "std": 0, "save": 250}[s.sched]
	if cost != 0: s.today.extra += cost
	if s.sched == "save" and randf() < 0.3 and s.team > -3:
		s.team -= 1
	# grupy przyjeżdżające dziś: odpadnięcia
	var keep: Array = []
	for gr in s.grp:
		if gr.arr == s.day:
			var lost := 0
			for r in gr.res:
				if r.status == "booked" and r.arr == gr.arr and randf() < gr.attr:
					G.cancel_res(r, 0.3)
					lost += 1
			if lost > 0: s.pay_lines.append("Grupa %s przyjeżdża, ale %d pokoi odpadło (zgodnie z klauzulą)." % [gr.label, lost])
			else: s.pay_lines.append("Grupa %s przyjeżdża w komplecie." % gr.label)
		elif gr.arr > s.day: keep.append(gr)
	s.grp = keep

static func schedule_items(q: Array) -> void:
	var s: Dictionary = G.S
	if s.act != 2: return
	if randf() < 0.45: q.append({"kind": "a2group", "t": U.ri(570, 1100)})
	if randf() < 0.5: q.append({"kind": "a2boz", "t": U.ri(600, 1200)})
	if randf() < 0.3: q.append({"kind": "a2fil", "t": U.ri(840, 1250)})
	if s.ev_jol < 4 and randf() < 0.22: q.append({"kind": "a2papers", "t": U.ri(600, 900)})
	for gr in s.grp:
		if gr.arr - 1 == s.day: q.append({"kind": "a2rooming", "t": U.ri(660, 1000), "gr": gr})

# ---------------- rezerwacja grupowa ----------------
const GROUPS := [
	{"n": "wesele (goście pana młodego)", "type": "STD", "rooms": 6, "nights": 2, "mul": 0.85, "wallet": "mid", "attr": 0.2},
	{"n": "drużyna sportowa", "type": "QUE", "rooms": 6, "nights": 2, "mul": 0.78, "wallet": "budget", "attr": 0.15},
	{"n": "konferencja farmaceutyczna", "type": "SUP", "rooms": 5, "nights": 3, "mul": 0.9, "wallet": "rich", "attr": 0.25},
	{"n": "wycieczka autokarowa", "type": "QUE", "rooms": 7, "nights": 1, "mul": 0.72, "wallet": "budget", "attr": 0.1},
	{"n": "zjazd absolwentów", "type": "STD", "rooms": 5, "nights": 2, "mul": 0.88, "wallet": "mid", "attr": 0.3},
]

static func group_req(it: Dictionary) -> Dictionary:
	var spec: Dictionary = U.pick(GROUPS)
	var s: Dictionary = G.S
	var g: Dictionary = G.mk_guest(spec.wallet)
	var e := G.new_enc("special", g)
	var arr: int = s.day + U.ri(2, 4)
	var rooms: int = spec.rooms
	e.title = "Zapytanie grupowe: %s" % spec.n
	e.hint = "Telefon/mail od organizatora. %d pokoi %s, %d n., przyjazd za %d dni." % [rooms, D.TYPES[spec.type].n, spec.nights, arr - s.day]
	e.say = "„Dzień dobry, %s. Potrzebujemy %d pokoi na %d noce. Cena grupowa, rozumiemy. Odpowiedź dziś, bo pytamy też inne hotele.”" % [spec.n, rooms, spec.nights]
	e.flags.no_walkout = true
	e.decay = 0.5
	e.issue = {"k": "none", "fraud": false}
	var rate0: int = U.r10(D.TYPES[spec.type].base * G.day_mul(arr) * spec.mul)
	var book := func(mul: float, attr: float, txt: String):
		var res: Array = []
		for i in rooms:
			if G.can_add(arr, spec.type, spec.nights, 0):
				var r: Dictionary = G.add_booking(arr, spec.type, spec.nights, {"channel": "Grupa", "pay": "invoice", "wallet": spec.wallet, "corp": false, "biz": false, "nonref": false, "tier": -1, "tier_shown": false})
				r.rate = U.r10(rate0 * mul)
				r.group = spec.n
				res.append(r)
		if res.is_empty():
			G.end(e, {"txt": "Na te dni nie masz już wolnych pokoi tego typu. Organizator rozmawia z kimś innym.", "jol": -1, "sat": 5, "no_review": true})
			return
		s.grp.append({"label": spec.n, "arr": arr, "res": res, "attr": attr})
		s.groups_won += 1
		G.end(e, {"txt": txt + " Rezerwacja: %d z %d pokoi, %s/noc." % [res.size(), rooms, U.zl(U.r10(rate0 * mul))], "jol": 3 if res.size() >= rooms else 1, "sat": 7, "no_review": true})
	e.menu = func():
		return [
			{"label": "Przyjmij ofertę (cena grupowa %s/noc, odpadnięcia do %d%%)" % [U.zl(rate0), int(spec.attr * 100)], "cls": "good", "cb": func(): book.call(1.0, spec.attr, "Zamknięte z uśmiechem organizatora.")},
			{"label": "Przyjmij z depozytem i terminem rooming list (bez odpadnięć, ostrożniej)", "cls": "", "cb": func():
				if randf() < 0.65: book.call(1.0, 0.0, "Depozyt wpłacony, rooming list w terminie.")
				else: G.end(e, {"txt": "Organizator nie chce depozytu i odchodzi do konkurencji.", "jol": -1, "sat": 5, "no_review": true})},
			{"label": "Negocjuj +10%% (umiejętność: %d)" % s.nego_skill, "cls": "", "cb": func():
				if randf() < clampf(0.45 + 0.03 * s.nego_skill, 0.2, 0.8): book.call(1.1, spec.attr, "Udało się wynegocjować wyższą stawkę.")
				else:
					e.pat -= 30
					G.end(e, {"txt": "Organizator: „Za drogo.” Rozmowa się urywa.", "jol": -1, "sat": 5, "no_review": true})},
			{"label": "Odmów (nie chcesz blokować pokoi)", "cls": "danger", "cb": func(): G.end(e, {"txt": "Odmówiłeś. W wysokim sezonie to bywa dobra decyzja, w niskim kosztowna.", "jol": -2 if s.season == "low" else 0, "sat": 5, "no_review": true})}]
	return e

static func rooming(it: Dictionary) -> Dictionary:
	var gr: Dictionary = it.gr
	var s: Dictionary = G.S
	var g: Dictionary = G.mk_guest("mid")
	var e := G.new_enc("special", g)
	e.title = "Rooming list: %s" % gr.label
	e.hint = "Jutro przyjeżdża grupa. Organizator dzwoni z prośbą o zmiany."
	e.say = "„Dzień dobry, jutro przyjeżdżamy. Mamy dwie osoby więcej i prośbę o wcześniejszy check-in o 10:00 dla wszystkich.”"
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.menu = func():
		return [
			{"label": "Potwierdź bez zmian", "cls": "good", "cb": func(): G.end(e, {"txt": "Bez zmian. Organizator niezadowolony, ale to zgodne z umową.", "jol": 0, "sat": 6, "no_review": true})},
			{"label": "Dołóż 2 pokoje (jeśli są)", "cls": "", "cb": func():
				var added := 0
				for i in 2:
					var r0: Dictionary = gr.res[0]
					if G.can_add(gr.arr, r0.type, r0.nights, 0):
						var r: Dictionary = G.add_booking(gr.arr, r0.type, r0.nights, {"channel": "Grupa", "pay": "invoice", "wallet": r0.wallet, "tier": -1, "tier_shown": false})
						r.rate = r0.rate
						r.group = gr.label
						gr.res.append(r)
						added += 1
				G.end(e, {"txt": "Dołożono %d pokoi do grupy." % added, "jol": added, "sat": 7, "no_review": true})},
			{"label": "Obiecaj check-in o 10:00 dla całej grupy (ryzyko niegotowych pokoi)", "cls": "danger", "cb": func():
				s.team -= 1
				G.end(e, {"txt": "Obiecałeś. Wiola już planuje, jak Ci to wypomnieć.", "jol": 2, "sat": 8, "no_review": true})}]
	return e

# ---------------- obowiązki zastępcy ----------------
static func boz_task(it: Dictionary) -> Dictionary:
	var s: Dictionary = G.S
	var k: String = U.pick(["spor", "budzet", "gosc", "urlop"])
	var g := Chars.staff_guest("boz", G.nm("boz") + " (deleguje)")
	if k == "gosc": g = G.mk_guest("mid")
	var e := G.new_enc("special", g)
	e.flags.no_walkout = true
	e.decay = 0.5
	e.issue = {"k": "none", "fraud": false}
	match k:
		"spor":
			e.title = "Spór w zespole: Wiola kontra Piotr"
			e.hint = "%s: „Skoro jest Pan zastępcą, proszę to rozstrzygnąć.”" % G.nm("boz")
			e.say = "„%s twierdzi, że %s znowu zostawił mokrą podłogę w lobby. %s twierdzi, że to jej piętro. Rozstrzygnij.”" % [G.nm("wio"), G.nm("pio"), G.nm("pio")]
			e.menu = func(): return [
				{"label": "Stań po stronie %s" % G.nm("wio"), "cls": "", "cb": func():
					s.rel.wio = clampi(s.rel.wio + 1, -10, 10); s.rel.pio = clampi(s.rel.pio - 1, -10, 10)
					G.end(e, {"txt": "Wiola zadowolona (pierwszy raz w historii), Piotr obrażony.", "jol": 0, "no_review": true})},
				{"label": "Stań po stronie %s" % G.nm("pio"), "cls": "", "cb": func():
					s.rel.pio = clampi(s.rel.pio + 1, -10, 10); s.rel.wio = clampi(s.rel.wio - 1, -10, 10)
					G.end(e, {"txt": "Piotr dziękuje długą opowieścią. Wiola przestała z Tobą rozmawiać.", "jol": 0, "no_review": true})},
				{"label": "Ustal sprawiedliwy grafik sprzątania (20 min)", "cls": "good", "cb": func():
					s.team += 1
					s.clock += 20
					G.end(e, {"txt": "Grafik ustalony. Zespół widzi, że potrafisz rządzić. Straciłeś trochę czasu.", "jol": 0, "no_review": true})}]
		"budzet":
			e.title = "%s prosi o budżet" % G.nm("tad")
			e.hint = "Rury w piwnicy, które „przecież działają”."
			e.say = "„Panie zastępco, potrzebuję dwóch tysięcy na rury. Inaczej coś pęknie. A jak pęknie, to będzie moja wina, jakby co.”"
			e.menu = func(): return [
				{"label": "Zatwierdź (−300 zł dziś, mniej usterek)", "cls": "good", "cb": func():
					s.today.extra -= 300; s.rel.tad = clampi(s.rel.tad + 2, -10, 10); s.fault_debt = 0
					G.end(e, {"txt": "Tadek wzrusza ramionami i idzie naprawiać. Po raz pierwszy z własnej woli.", "jol": -1, "no_review": true})},
				{"label": "Odmów („przecież działa”)", "cls": "", "cb": func():
					s.rel.tad = clampi(s.rel.tad - 1, -10, 10); s.fault_debt += 1
					G.end(e, {"txt": "Tadek: „To jak pęknie, to proszę pamiętać, kto mówił.”", "jol": 1, "no_review": true})},
				{"label": "Odeślij do Filipa (traci Twój czas, wizerunek)", "cls": "", "cb": func():
					s.clock += 15; s.rel.fil = clampi(s.rel.fil - 1, -10, 10)
					G.end(e, {"txt": "Filip nie lubi, gdy zastępca przerzuca drobiazgi na prezesa.", "jol": 0, "no_review": true})}]
		"urlop":
			e.title = "Urlopy w zespole"
			e.hint = "Dwóch portierów chce wolne w tym samym dniu."
			e.say = "„Panie zastępco, Grzegorz i Bogus oboje chcą wolne w piątek. Kto?”"
			e.menu = func(): return [
				{"label": "Zgódź się na oba (zespół zadowolony, obsada rzadsza)", "cls": "good", "cb": func():
					s.team += 1; s.sched = "save" if s.sched == "std" else s.sched
					G.end(e, {"txt": "Zespół Cię lubi. Piątek będzie ciężki.", "jol": 0, "no_review": true})},
				{"label": "Zgódź się na jeden (losowanie)", "cls": "", "cb": func(): G.end(e, {"txt": "Rzut monetą. Nikt nie jest szczęśliwy, nikt nie jest wściekły.", "jol": 0, "no_review": true})},
				{"label": "Odmów obu (grafik ma być pełny)", "cls": "danger", "cb": func():
					s.team -= 1
					G.end(e, {"txt": "Pełna obsada. Zespół ma o Tobie nową opinię.", "jol": 1, "no_review": true})}]
		_:
			e.title = "Gość żąda rozmowy z kierownikiem"
			e.hint = "Eskalacja trafiła do Ciebie, bo %s „jest na szkoleniu”." % G.nm("boz")
			e.say = "„Chcę rozmawiać z kierownikiem! W nocy był hałas z korytarza, a nikt nie raczył zareagować.”"
			e.sat = 4.0
			e.menu = func(): return [
				{"label": "Przeproś i zaproponuj rekompensatę (−150 zł)", "cls": "good", "cb": func(): G.end(e, {"txt": "Gość uspokojony. Opinia będzie znośna.", "sat": 7, "jol": 0, "rev": -150, "no_review": true})},
				{"label": "Wyjaśnij procedury", "cls": "", "cb": func(): G.end(e, {"txt": "Gość wyszedł, ale niezadowolony.", "sat": 4, "jol": 0, "no_review": true})},
				{"label": "Zwal na %s" % G.nm("boz"), "cls": "danger", "cb": func():
					s.rel.boz = clampi(s.rel.boz - 1, -10, 10)
					G.end(e, {"txt": "Gość zadowolony, Bożena dowie się o tym od Piotra.", "sat": 7, "jol": 0, "no_review": true})}]
	return e

static func fil_favor(it: Dictionary) -> Dictionary:
	var s: Dictionary = G.S
	var g := Chars.staff_guest("fil", G.nm("fil") + " (prezes)")
	var e := G.new_enc("special", g)
	e.title = "Prezes %s dzwoni z prośbą" % G.nm("fil")
	e.hint = "Prezes nie pyta, czy można. Pyta, czy zastępca „ogarnie”."
	e.say = "„Panie %s! Wieczorem będę z gośćmi. Trzy pokoje, najlepsze, jak zwykle na SAO. I żeby nikt nie zadawał pytań.”" % G.nm("me_voc")
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.menu = func(): return [
		{"label": "Załatw wszystko osobiście (−200 zł amenities, +2 u prezesa)", "cls": "good", "cb": func():
			s.rel.fil = clampi(s.rel.fil + 2, -10, 10); s.today.extra -= 200; s.clock += 15
			G.end(e, {"txt": "Prezes zadowolony. „Ten chłopak ma głowę.” (zapamiętał)", "jol": -1, "no_review": true})},
		{"label": "Wpisz na SAO bez pytań (+1)", "cls": "", "cb": func():
			s.rel.fil = clampi(s.rel.fil + 1, -10, 10)
			G.end(e, {"txt": "Bez problemu. Jolanta zobaczy niższy ADR i będzie dopytywać.", "jol": -2, "no_review": true})},
		{"label": "Powiedz Jolancie (−2 u prezesa)", "cls": "", "cb": func():
			s.rel.fil = clampi(s.rel.fil - 2, -10, 10)
			G.end(e, {"txt": "Jolanta ceni lojalność. Prezes dowiaduje się, kto doniósł.", "jol": 3, "no_review": true})},
		{"label": "Odmów (−2 u prezesa)", "cls": "danger", "cb": func():
			s.rel.fil = clampi(s.rel.fil - 2, -10, 10)
			G.end(e, {"txt": "Prezes zatrzymuje się na chwilę. „Zapamiętam.”", "jol": 0, "no_review": true})}]
	return e

static func papers(it: Dictionary) -> Dictionary:
	var s: Dictionary = G.S
	var jn: String = G.nm("jol_short")
	var g := Chars.staff_guest("jol", "Wydruk przy drukarce")
	var e := G.new_enc("special", g)
	e.title = "Dokumenty przy drukarce"
	e.hint = "Ktoś zostawił wydruk. Z nagłówkiem działu sprzedaży."
	e.say = "To zestawienie cen dla korporacji. Są tu „różnice konsultacyjne” na rachunek pośrednika i podpis %s." % jn
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.menu = func(): return [
		{"label": "Skopiuj po cichu (haki +1, 35% że ktoś zauważy)", "cls": "good", "cb": func():
			s.ev_jol += 1
			if randf() < 0.35: s.susp += 1
			G.end(e, {"txt": "Masz kopię. Teraz trzeba z niej umiejętnie skorzystać.", "jol": 0, "no_review": true})},
		{"label": "Odłóż, nie widziałeś", "cls": "", "cb": func(): G.end(e, {"txt": "Nic nie widziałeś. Spokojny sen.", "jol": 0, "no_review": true})},
		{"label": "Zanieś Bożenie (haki +1, ale Jolanta się dowie)", "cls": "danger", "cb": func():
			s.ev_jol += 1; s.susp += 2; s.rel.boz = clampi(s.rel.boz + 1, -10, 10)
			G.end(e, {"txt": "Bożena oczy otworzyła szerzej, niż przez rok. Jolanta usłyszy o tym pewnie jeszcze dziś.", "jol": -2, "no_review": true})}]
	return e

# ---------------- koniec tygodnia ----------------
static func week_results() -> Dictionary:
	var s: Dictionary = G.S
	var rows: Array = s.hist.filter(func(x): return x.day > (s.week - 1) * 7)
	var mine := 0.0
	for x in rows: mine += x.ratio
	mine /= maxi(rows.size(), 1)
	var jf := 1.0 + U.rnd(-0.06, 0.06) + 0.02 * mini(s.duel_l, 4)
	if s.affair >= 2 and not s.affair_off: jf *= 0.92
	elif s.affair == 0: jf *= 1.06
	return {"mine": mine, "jol": jf}

static func week_end() -> void:
	var s: Dictionary = G.S
	var r := week_results()
	var jn: String = G.nm("jol_short")
	var txt := "Tydzień %d Aktu II za Tobą.\nPojedynek sprzedażowy: Ty %d%% planu, %s %d%%." % [s.a2_week, int(r.mine * 100), jn, int(r.jol * 100)]
	if r.mine > r.jol:
		s.duel_w += 1
		txt += "\nWygrywasz tydzień. %s zaciska usta." % jn
	else:
		s.duel_l += 1
		txt += "\n%s wygrywa tydzień." % jn
	if s.affair >= 2 and not s.affair_off: txt += "\n(Dziwnie często „omawiała wyniki” zamiast sprzedawać.)"
	if s.susp >= 3:
		s.jol = clampf(s.jol - 8.0, -20, 100)
		s.team -= 1
		txt += "\n%s zaczyna działać: odbiera Ci część obowiązków i miesza w grafiku (−8 pkt, zespół −1)." % jn
	if s.susp >= 5:
		s.rel.fil = clampi(s.rel.fil - 3, -10, 10)
		txt += "\nDo prezesa dotarła wersja %s o Tobie (−3 u prezesa)." % jn
	txt += "\n\nBilans: wygrane %d, przegrane %d · haki na %s: %d · zespół: %d · prezes: %+d · plotki: %d." % [s.duel_w, s.duel_l, jn, s.ev_jol, s.team, s.rel.fil, s.rumors]
	var b: Array = []
	if s.a2_week >= MAXW:
		b.append({"label": "Ostateczna rozmowa z prezesem ▶", "cls": "gold", "id": "final", "cb": func(): final_meeting(true)})
	else:
		b.append({"label": "Kolejny tydzień (%d z %d) ▶" % [s.a2_week + 1, MAXW], "cls": "gold", "id": "nextday", "cb": func(): next_week()})
		if s.a2_week >= 2: b.append({"label": "Poproś prezesa o rozmowę o stanowisku dyrektora", "cls": "danger", "cb": func(): final_meeting(false)})
	G.modal({"title": "Koniec tygodnia · Akt II", "text": txt, "buttons": b})

static func final_meeting(forced: bool) -> void:
	var s: Dictionary = G.S
	var jn: String = G.nm("jol_short")
	var fil: int = s.rel.fil
	var fm := 0.5 if fil <= -2 else (1.15 if fil >= 3 else 1.0)
	var avg := Campaign.avg_ratio()
	var b: Array = []
	var pn := clampf((0.35 + 0.12 * s.duel_w + 0.06 * fil + (0.1 if avg >= 1.0 else 0.0) - 0.08 * s.susp) * fm, 0.05, 0.9)
	if s.duel_w >= 2:
		b.append({"label": "Przedstaw wyniki (wygrane tygodnie: %d, szansa ok. %d%%)" % [s.duel_w, int(pn * 100)], "cls": "good", "cb": func(): resolve("a2_numbers", pn, forced)})
	var pd := clampf((0.3 + 0.15 * s.ev_jol + 0.05 * fil - (0.25 if (s.affair >= 1 and s.rumors >= 2) else 0.0) - 0.05 * s.susp) * fm, 0.05, 0.85)
	if s.ev_jol >= 2:
		b.append({"label": "Połóż na biurku zebrane materiały o %s (haki: %d, ryzyko!)" % [jn, s.ev_jol], "cls": "danger", "cb": func(): resolve("a2_dirt", pd, forced, true)})
	var pt := clampf((0.35 + 0.1 * s.team + 0.05 * fil) * fm, 0.05, 0.85)
	if s.team >= 3:
		b.append({"label": "Przyjdź z poparciem zespołu (zespół: %d, szansa ok. %d%%)" % [s.team, int(pt * 100)], "cls": "good", "cb": func(): resolve("a2_team", pt, forced)})
	if s.affair >= 2 and not s.affair_off and s.susp <= 1 and s.jol >= 70:
		b.append({"label": "Wspólny plan z %s: ona awansuje do centrali, Ty zostajesz dyrektorem (ryzyko zdrady)" % jn, "cls": "gold", "cb": func():
			if randf() < 0.7: resolve("a2_love", 1.0, forced)
			else: Campaign.ending("a2_betrayed")})
	if b.is_empty():
		var txt := "Prezes patrzy w stół. „Panie %s, jeszcze nie ma Pan argumentów. Ani liczb, ani ludzi, ani niczego, co mógłbym pokazać zarządowi.”" % G.nm("me_voc")
		if forced: Campaign.ending("a2_stuck")
		else: G.modal({"title": "Prezes: jeszcze nie", "text": txt, "buttons": [{"label": "Kolejny tydzień ▶", "cls": "gold", "id": "nextday", "cb": func(): next_week()}]})
		return
	G.modal({"title": "Rozmowa z prezesem %s" % G.nm("fil"), "text": "Prezes ma ostatnie słowo. %s czeka na korytarzu, udając, że przegląda tablet.\nRelacja z prezesem: %+d. Wybierz argument." % [jn, fil], "buttons": b})

static func resolve(kind: String, p: float, forced: bool, risky: bool = false) -> void:
	var s: Dictionary = G.S
	if randf() < p:
		Campaign.ending(kind)
		return
	if risky and randf() < 0.5:
		Campaign.ending("a2_fired")
		return
	s.susp += 1
	if forced: Campaign.ending("a2_stuck")
	else: G.modal({"title": "Prezes: nie tym razem", "text": "Prezes słucha, kiwa głową, po czym zmienia temat na wyjazd w góry. Nie zapadła żadna decyzja.", "buttons": [{"label": "Kolejny tydzień ▶", "cls": "gold", "id": "nextday", "cb": func(): next_week()}]})
