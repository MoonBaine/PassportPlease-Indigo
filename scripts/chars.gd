class_name Chars
# Postacie poboczne i zdarzenia: Wiola (HSK), Tadek (technik), Piotr (sprzątanie), Bożena (kierowniczka), Filip (prezes), awanturnicy z ulicy.

static func look(skin: String, hair: String, style: int, cloth: String, fem: bool, glasses := false, beard := false, stache := false) -> Dictionary:
	return {"skin": Color(skin), "hair": Color(hair), "style": style, "cloth": Color(cloth), "glasses": glasses, "beard": beard, "stache": stache, "wallet": "mid", "fem": fem}

static func staff_look(key: String) -> Dictionary:
	match key:
		"wio":  # czarne włosy do ramion, mundurek w różowe kwiatki
			var l := look("e6b48c", "15110f", 7, "9fb8c8", true)
			l.flowers = true
			l.eye = Color("4a2c15")
			return l
		"pio":  # grubszy, okrągła głowa, okulary, czarna koszulka
			var l := look("f0c9a4", "3a2a22", 8, "17171b", false)
			l.bigglasses = true
			l.eye = Color("7a8a96")
			l.gframe = Color("2a2a33")
			l.heavy = true
			l.round = true
			return l
		"tad":  # stary, z wąsem
			var l := look("cf9569", "9a9a9a", 9, "5a5f3a", false, false, false, true)
			l.old = true
			l.eye = Color("3b7bd6")
			return l
		"jol":  # krótkie kręcone, płowe, bez okularów; butelkowozielony żakiet
			var l := look("f4d3b5", "d2b872", 6, "1f5a40", true)
			l.outfit = 2
			l.acc = Color("f8fafc")
			l.acc2 = Color("7fa6d9")
			l.eye = Color("3f9a5a")
			l.earring = true
			l.fh = l.hair
			return l
		"boz":  # ciemne krótkie, wyraziste okulary
			var l := look("f4d3b5", "1a1410", 8, "7a2e5a", true)
			l.bigglasses = true
			l.gframe = Color("a3173f")
			l.eye = Color("a1752b")
			return l
		"fil": return look("e6b48c", "1c1410", 0, "14172e", false, true)
	return look("f4d3b5", "3b2416", 0, "444444", false)

# ---------------- skarga: pokój za mały ----------------
static func smallroom() -> Dictionary:
	var cands: Array = G.S.rooms.filter(func(r): return r.occ != null and r.occ.nightsLeft > 0 and not r.occ.corp and not r.occ.ghost and (r.type == "QUE" or (r.type == "SUP" and r.occ.get("lux", false))))
	if cands.is_empty(): return wiola()
	var room: Dictionary = U.pick(cands)
	var o: Dictionary = room.occ
	var que: bool = room.type == "QUE"
	var e := G.new_enc("special", o.g)
	e.title = "Skarga: pokój %s za mały" % room.id
	e.hint = "Dwie walizki otwarte na łóżku, bo na podłodze nie ma miejsca."
	e.say = ("„Dzień dobry. Ten pokój jest po prostu za mały. Mamy dużo bagażu, a nie ma gdzie go postawić. Płaciliśmy %s za noc, czyli normalnie!”" if que else "„Dzień dobry. Jak na pokój Superior jest tu naprawdę ciasno. Płaciliśmy %s za noc, spodziewałem się czegoś większego.”") % U.zl(o.rate)
	e.issue = {"k": "none", "fraud": false}
	e.flags.no_walkout = true
	var move := func(nr: Dictionary, sat: float):
		nr.occ = o
		room.occ = null
		G.mark_dirty(room, G.S.clock)
		o.sat = clampf(o.sat + sat, 1.0, 10.0)
		o.tags.append("kind")
	var bigger := func() -> Array:
		var cur: int = D.TYPES[room.type].tier
		var c: Array = G.S.rooms.filter(func(r): return G.sellable(r) and D.TYPES[r.type].tier > cur)
		c.sort_custom(func(a, b): return D.TYPES[a.type].tier < D.TYPES[b.type].tier)
		return c
	e.menu = func():
		return [
			{"label": "Przenieś do większego pokoju gratis", "cls": "good", "cb": func():
				var c: Array = bigger.call()
				if c.is_empty():
					G.say("Nie ma teraz wolnego, czystego pokoju wyższej kategorii.")
					return
				move.call(c[0], 2.2)
				G.S.today.freeUp += 1
				G.end(e, {"txt": "Przeniosłeś gości do pokoju %s (%s). Wdzięczni, ale to darmowy upgrade i pokój wypadł ze sprzedaży." % [c[0].id, D.TYPES[c[0].type].n], "sat": 8, "jol": 0, "no_review": true, "tags": ["kind"]})},
			{"label": "Zaproponuj większy pokój za dopłatą 80 zł/noc", "cls": "", "cb": func():
				var c: Array = bigger.call()
				if c.is_empty():
					G.say("Nie ma teraz wolnego, czystego pokoju wyższej kategorii.")
					return
				var p: float = {"budget": 0.15, "mid": 0.45, "rich": 0.75}[o.wallet]
				if randf() < p:
					move.call(c[0], 1.2)
					o.rate += 80
					G.S.today.upsells += 1
					G.end(e, {"txt": "Goście przyjęli dopłatę 80 zł/noc i przenieśli się do pokoju %s. Problem rozwiązany i jeszcze na tym zarobiłeś." % c[0].id, "sat": 7.5, "jol": 3, "no_review": true})
				else:
					e.pat -= 8
					o.sat -= 0.4
					G.say("„Dopłata za to, że pokój jest za mały? Nie, dziękuję.”")},
			{"label": "Przeproś i zaproponuj 10% rabatu na resztę pobytu", "cls": "", "cb": func():
				o.rate = U.r10(o.rate * 0.9)
				o.sat = clampf(o.sat + 0.8, 1.0, 10.0)
				G.end(e, {"txt": "Rabat 10% na resztę pobytu. Goście nadal mają ciasno, ale czują się wysłuchani.", "sat": 6.5, "jol": 0, "no_review": true})},
			{"label": "Wyjaśnij, że pokój jest zgodny z rezerwacją", "cls": "danger", "cb": func():
				o.sat = clampf(o.sat - 1.8, 1.0, 10.0)
				if not o.tags.has("small"): o.tags.append("small")
				G.end(e, {"txt": "Technicznie rzecz biorąc masz rację. Goście wychodzą z miną człowieka, który zapamięta to w opinii.", "sat": 4, "jol": 0, "no_review": true, "tags": ["rude"]})},
		]
	return e

static func staff_guest(key: String, label: String) -> Dictionary:
	var g := G.mk_guest("mid")
	g.name = label
	g.first = label
	g.sur = "X"
	g.flag = ""
	g.look = staff_look(key)
	g.id.look = g.look
	return g

static func build(it: Dictionary) -> Dictionary:
	match it.id:
		"wiola": return wiola()
		"breakdown": return breakdown()
		"filip": return filip()
		"outsider": return outsider()
		"returner_bad": return returner_bad(it)
		"smallroom": return smallroom()
		"jol_visit": return jol_visit()
		"jet2_noise": return jet2_noise()
		"h_investor", "h_planner", "h_corpo", "h_dispute": return Hidden.build(it.id)
	return returner_good(it)

# ---------------- Wiola, HSK ----------------
static func wiola() -> Dictionary:
	var g := staff_guest("wio", G.nm("wio") + " (HSK)")
	var e := G.new_enc("special", g)
	e.title = "%s z housekeepingu" % G.nm("wio")
	e.hint = "Wiecznie zmęczona i wiecznie niezadowolona. Pracuje za trzy."
	e.say = "„Znowu sprzedają pokoje, których jeszcze nie posprzątałam! Wymeldowania na jedenastą, pokojowych o dwie za mało, a ja mam tylko dwie ręce. I jak zwykle wszystko spada na HSK.”"
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.menu = func():
		return [
			{"label": "Podziękuj za ciężką pracę i zapytaj, czego potrzebuje", "cls": "good", "cb": func():
				G.end(e, {"txt": "%s mruknęła, że „i tak za mało”, ale dostała dwa nowe wózki i trochę szacunku. Od jutra sprząta szybciej. Narzekać nie przestała." % G.nm("wio"), "jol": 0, "rel": {"wio": 1}, "no_review": true})},
			{"label": "Poproś o priorytet dla pokoju (Jolanta chce 100%)", "cls": "", "cb": func():
				var best = null
				for r in G.S.rooms:
					if r.occ == null and r.ready > G.S.clock and (best == null or r.ready < best.ready): best = r
				if best == null:
					G.end(e, {"txt": "Wszystkie pokoje są już gotowe, a %s i tak coś znalazła do narzekania." % G.nm("wio"), "jol": 0, "no_review": true})
					return
				best.ready = G.S.clock + 10
				G.end(e, {"txt": "Pokój %s będzie gotowy za 10 minut. %s: „Ale to nie znaczy, że ktoś mi coś odpuści!” Zeszło jej to z twarzy dopiero przy windzie." % [best.id, G.nm("wio")], "jol": 1, "rel": {"wio": -1}, "no_review": true})},
			{"label": "Zbagatelizuj: „Jakoś to będzie”", "cls": "danger", "cb": func():
				for r in G.S.rooms:
					if r.occ == null and r.ready > G.S.clock: r.ready += 25
				G.end(e, {"txt": "%s odeszła w milczeniu. Pokoje sprzątane będą wolniej i, o dziwo, nikt nie był zaskoczony." % G.nm("wio"), "jol": -1, "rel": {"wio": -1}, "no_review": true})},
		]
	return e

# ---------------- Tadek, technik ----------------
static func breakdown() -> Dictionary:
	var occ: Array = G.S.rooms.filter(func(r): return r.occ != null and r.occ.nightsLeft > 0 and not r.occ.ghost)
	if occ.is_empty(): return wiola()
	var room: Dictionary = U.pick(occ)
	var fault: String = U.pick(["klimatyzacja nie działa", "zamek w drzwiach się zacina", "prysznic leje tylko zimną wodą", "telewizor nie łapie żadnego programu", "Wi-Fi w pokoju nie działa"])
	var g := G.mk_guest(room.occ.wallet)
	g.name = room.occ.name
	g.first = (room.occ.name as String).split(" ")[0]
	var e := G.new_enc("special", g)
	e.title = "Awaria w pokoju %s" % room.id
	e.hint = "Gość w pokoju %s zgłasza usterkę: %s." % [room.id, fault]
	e.say = "„Przepraszam, w pokoju %s: %s. Mógłby ktoś przyjść i to naprawić? Najlepiej od razu.”" % [room.id, fault]
	e.flags.coffee = false
	e.flags.tries = 0
	e.issue = {"k": "none", "fraud": false}
	var adj := func(o: Dictionary, sat: float):
		o.sat = clampf(o.sat + (sat - 6.0) * 0.5, 1.0, 10.0)
		if not o.tags.has("fair"): o.tags.append("fair")
	var fixed := func(txt: String, sat: float, jol: int, rev: int = 0, rel: Dictionary = {}):
		if room.occ != null: adj.call(room.occ, sat)
		G.end(e, {"txt": txt + " Opinia gościa pojawi się po wymeldowaniu.", "sat": sat, "jol": jol, "rev": rev, "rel": rel, "tags": ["fair"], "no_review": true})
	var broken := func(txt: String, bsat: float = 3.5, bjol: int = -2):
		room.ooo = true
		room.ooo_until = G.S.day + (2 if G.S.rel.tad < 0 else 1)
		G.S.fault_debt += 1
		if room.occ != null: adj.call(room.occ, bsat - 1.0)
		G.end(e, {"txt": txt + " Pokój wypadnie z puli po wyjeździe gościa.", "sat": bsat, "jol": bjol, "tags": ["fair"], "err": bjol <= -2, "no_review": true})
	e.menu = func():
		var m: Array = []
		if not e.flags.coffee:
			m.append({"label": "Zanieś %s kawę z automatu i uprzejmie poproś" % G.nm("tad"), "cls": "", "cb": func():
				e.flags.coffee = true
				G.coffee_given()
				G.S.rel.tad = clampi(G.S.rel.tad + 1, -5, 5)
				e.pat -= 6
				G.say("%s wziął kawę i mruknął: „No dobra, zobaczymy.” To już coś." % G.nm("tad"))})
		m.append({"label": "Zadzwoń do %s" % G.nm("tad"), "cls": "", "cb": func():
			e.flags.tries += 1
			var p: float = clampf(0.2 + 0.13 * G.S.rel.tad + (0.2 if e.flags.coffee else 0.0) - 0.1 * (e.flags.tries - 1), 0.05, 0.95)
			if randf() < p:
				fixed.call("%s przyszedł z wąsem i kluczem francuskim, mruknął „przecież działało” i naprawił w pięć minut." % G.nm("tad"), 8.0, 1)
			else:
				e.pat -= 12
				if e.flags.tries >= 2: G.S.rel.tad = clampi(G.S.rel.tad - 1, -5, 5)
				G.say("%s: „Przecież działa. U mnie działa. Nie ma mnie.” (rozłączył się)" % G.nm("tad"))})
		m.append({"label": "Wyślij portiera (%s) z narzędziami" % D.PORTERS[G.S.porter].n, "cls": "", "cb": func():
			G.send_porter(25)
			var r := randf()
			var pn: String = D.PORTERS[G.S.porter].n
			if G.S.porter == "grz":
				if r < 0.85: fixed.call("%s mruknął „przecież to się robi tak” i naprawił w pięć minut. Przy okazji pogadał z gościem o Krakowie. Gość zachwycony." % pn, 8.0, 0)
				else:
					e.pat -= 10
					G.say("%s: „Ja tu jestem od dwudziestu lat, ale to wymaga części. Zgłoś do Tadka.”" % pn)
			elif G.S.porter == "bog":
				if r < 0.6: fixed.call("%s przybiegł z walizką narzędzi i dokręcił wszystko co trzeba. Gość zadowolony." % pn, 7.5, 0)
				elif r < 0.9: broken.call("%s bardzo się starał, ale przy okazji urwał coś jeszcze." % pn)
				else:
					e.pat -= 10
					G.say("%s: „Szefie, ja to zaraz ogarnę!” (i znowu znikł)" % pn)
			elif G.S.porter == "pat":
				if r < 0.25: fixed.call("Patryk poczytał instrukcję w telefonie i jakimś cudem naprawił.", 7.0, 0)
				else: broken.call("Patryk coś ruszył i teraz jest gorzej. Ale tak sympatycznie przepraszał i żartował, że gość jest w miarę zadowolony.", 5.5, -1)
			else:
				if r < 0.55: fixed.call("Marcinek szybko i konkretnie. Gość trochę przestraszony tempem, ale działa.", 6.5, 0)
				elif r < 0.85: broken.call("Marcinek uderzył w obudowę kluczem i teraz jest gorzej.")
				else:
					e.pat -= 10
					G.say("Marcinek: „Nie będę się z tym szarpał.” (poszedł)")})
		m.append({"label": "Przenieś gościa do innego pokoju", "cls": "", "cb": func():
			var fr: Array = G.free_rooms()
			if fr.is_empty():
				G.say("Nie ma wolnego pokoju do przeniesienia.")
				return
			var nr: Dictionary = fr[0]
			nr.occ = room.occ
			room.occ = null
			room.ooo = true
			room.ooo_until = G.S.day + 1
			G.S.fault_debt += 1
			adj.call(nr.occ, 7.5)
			G.end(e, {"txt": "Przeniosłeś gościa do pokoju %s. Pewne rozwiązanie, ale pokój %s wypadł ze sprzedaży." % [nr.id, room.id], "sat": 7.5, "jol": 0, "tags": ["fair"], "no_review": true})})
		m.append({"label": "Wezwij zewnętrzny serwis (−220 zł)", "cls": "", "cb": func():
			fixed.call("Serwis przyjechał po godzinie i naprawił. Drogo, ale pewnie.", 6.5, 0, -220)})
		m.append({"label": "Zignoruj i uspokój gościa", "cls": "danger", "cb": func():
			broken.call("Zbagatelizowałeś zgłoszenie.")})
		return m
	return e

# ---------------- Filip, prezes (goście specjalni) ----------------
static func filip() -> Dictionary:
	var g := G.mk_guest("rich")
	g.name = "Goście prezesa"
	g.first = "Goście"
	g.sur = "Prezesa"
	g.flag = ""
	var e := G.new_enc("special", g)
	e.title = "Goście specjalni prezesa %s" % G.nm("fil")
	e.hint = "Trzech panów i dwie panie w nastroju „weekend”. Dzwonił sam prezes. Nie odmawiasz. Nie pobierasz opłat."
	e.say = "„Dzień dobry, jesteśmy od prezesa %s. Pokoje na %s, bez papierów, tak jak zawsze. Jest jakiś ładny Suite? Prezes mówił, że będzie.”" % [G.nm("fil"), G.nm("firm")]
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.docs = func(): return [{"t": "paper", "title": "ZLECENIE – %s" % G.nm("firm"), "rows": [["Zleceniodawca", "Prezes %s" % G.nm("fil"), false], ["Faktura na", G.nm("firm"), false], ["Płatność przy recepcji", "NIE POBIERAĆ", true], ["Odmowa", "nie przewidziano", true]]}]
	var place := func(label: String, order: Array, mul: float, sat_f: int, jol: int):
		var n := 0
		var typs: Array = order
		for t in typs:
			if n >= 2: break
			n += G.sell_rooms(t, 2 - n, 2, U.r10(G.rack(t) * 0.6), "Goście prezesa", "rich", true)
		if n == 0:
			G.say("Hotel pełny! Nie ma gdzie ich zakwaterować. Prezes nie przyjmuje „nie ma”.")
			return
		if randf() < 0.5: G.S.later.append("noise")
		G.end(e, {"txt": "%s Zakwaterowałeś %d pokoje prezesa (faktura na %s po cenie wewnętrznej ok. 60%% katalogu)." % [label, n, G.nm("firm")], "sat": 8, "jol": jol, "rel": {"fil": sat_f}, "no_review": true, "tags": []})
	e.menu = func():
		return [
			{"label": "Najlepsze dostępne pokoje (Apartament, potem Premium)", "cls": "good", "cb": func(): place.call("Prezes będzie zadowolony.", ["APT", "PRM", "SUP", "STD"], 1.0, 1, 1)},
			{"label": "Dwa Standardy (oszczędzaj Apartament dla płacących)", "cls": "", "cb": func():
				if randf() < 0.45:
					G.S.rel.fil = clampi(G.S.rel.fil - 1, -5, 5)
					G.S.today.incidents += 0
					G.S.jol = clampf(G.S.jol - 6.0, -20, 100)
					G.toast("%s zadzwonił do Jolanty: „co to za Standardy dla moich ludzi?!” (−6 pkt)" % G.nm("fil"))
				place.call("Poszło po cichu.", ["STD", "SUP"], 1.0, 0, 2)},
			{"label": "Przenieś płacącego gościa do hotelu partnerskiego (−350 zł), zwolnij Apartament", "cls": "", "cb": func():
				var ste: Array = G.S.rooms.filter(func(r): return r.type == "APT" and r.occ != null)
				if ste.is_empty():
					G.say("Apartament nie jest zajęty przez płacących gości.")
					return
				var r: Dictionary = ste[0]
				r.occ = null
				G.mark_dirty(r, G.S.clock)
				G.S.today.extra -= 350
				place.call("Płacący gość został „zaopiekowany” w hotelu partnerskim. Niezbyt elegancko.", ["APT", "PRM"], 1.0, 1, 0)},
			{"label": "Poproś o dokumenty i dane do faktury", "cls": "danger", "cb": func():
				G.end(e, {"txt": "Goście prezesa spojrzeli na Ciebie, jakbyś poprosił o zdjęcie z dzieciństwa. Prezes dowie się o wszystkim jeszcze dziś.", "sat": 3, "jol": -3, "rel": {"fil": -2}, "no_review": true, "err": true})},
		]
	return e

# ---------------- awanturnicy z ulicy ----------------
static func outsider() -> Dictionary:
	var kind: String = U.pick(["toilet", "drunk", "drunk", "dirty"])
	var g := G.mk_guest("budget", {"fem": false})
	g.name = "Nieznajomy"
	g.first = "Nieznajomy"
	g.sur = "X"
	g.flag = ""
	g.look = G.make_look("budget", false, U.ri(30, 66), "PL", "street")
	g.id.look = g.look
	var e := G.new_enc("special", g)
	e.title = "Ktoś z ulicy w lobby"
	e.flags = {"kind": kind, "aggro": 1 if kind == "drunk" else 0, "sec": false, "eta": 0, "porter": false, "no_walkout": true}
	e.issue = {"k": "none", "fraud": false}
	match kind:
		"toilet":
			e.hint = "Zmarznięty, trzyma się za brzuch."
			e.say = "„Dzień dobry… przepraszam, mogę tylko do toalety? Na chwilkę. Zimno na dworze, a nigdzie nie wpuszczają.”"
		"drunk":
			e.hint = "Czuć od niego z daleka. Chwieje się, ale oczy ma bystre."
			e.say = "„Ty! Recepcjonista! Mam prawo do toalety, to publiczne miejsce! Nie będziesz mi mówił, co mam robić!”"
		_:
			e.hint = "Zdecydowanie szuka najbliższego kąta. Dosłownie."
			e.say = "„Pilnie. Bardzo pilnie. Gdzie tu jest… no gdzie?!” (rozgląda się po lobby)"
	var step := func():
		var f: Dictionary = e.flags
		if f.sec:
			f.eta -= 1
			if f.eta <= 0:
				G.end(e, {"txt": "Przyjechała ochrona i spokojnie wyprowadziła nieproszonego gościa. Zdążyli, zanim cokolwiek się stało.", "jol": 2, "no_review": true, "tags": ["secure"]})
				return
		if f.porter and G.S.porter == "mar" and f.aggro >= 1 and randf() < 0.45 and not f.sec_done:
			f.sec_done = true
			G.S.today.incidents += 1
			G.end(e, {"txt": "Marcinek nie wytrzymał: „Wyjdź, bo cię wyniosę!” i popchnął pijanego na drzwi. Szyba w wejściu pękła, ktoś w lobby krzyczy, a Ty już nie zdążyłeś załatwić tego po dobroci.", "jol": -5, "no_review": true, "err": true, "tags": ["secure"]})
			return
		if f.kind == "drunk" and f.aggro >= 3:
			if f.porter:
				G.end(e, {"txt": "Pijany ruszył na Ciebie, ale portier stał obok – dwóch na jednego. Awantura skończyła się, zanim się zaczęła, a ochrona przyjechała dokończyć.", "jol": 3, "no_review": true, "tags": ["secure"]})
			else:
				G.S.hp = maxi(0, G.S.hp - 35)
				G.S.injury = 2
				G.S.today.incidents += 1
				G.end(e, {"txt": "Pijany rzucił się na Ciebie, zanim ochrona zdążyła dojechać. Oberwałeś (-35 zdrowia), ale go odciągnięto. Przez dwa dni będziesz wolniejszy.", "jol": -5, "no_review": true, "err": true, "tags": ["secure"]})
			return
		G.changed.emit()
	e.menu = func():
		var f: Dictionary = e.flags
		var m: Array = []
		m.append({"label": "Pogadaj polubownie", "cls": "", "cb": func():
			e.pat = 100.0
			var pp := 0.55
			if f.porter and G.S.porter == "grz": pp += 0.25
			if f.porter and G.S.porter == "pat": pp += 0.1
			if randf() < pp:
				f.aggro -= 1
				if f.aggro <= 0:
					G.end(e, {"txt": "Rozmowa poskutkowała: nieznajomy burknął „no dobra” i wyszedł. Zero szkód.", "jol": 2, "no_review": true})
					return
				G.say("Trochę się uspokoił, ale nadal pyskuje.")
			else:
				f.aggro += 1
				G.say("„Nie będziesz mi mówił!” Robi się głośniej i bliżej.")
			step.call()})
		m.append({"label": "Pozwól skorzystać z toalety", "cls": "", "cb": func():
			var dirty: bool = (f.kind == "dirty" and randf() < 0.8) or (f.kind == "drunk" and randf() < 0.5) or (f.kind == "toilet" and randf() < 0.2)
			if dirty:
				G.S.lobby_dirty = true
				G.end(e, {"txt": "Nie dotarł do toalety. Lobby wymaga sprzątania – a goście to zobaczą i napiszą. Posprzątaj sam albo zawołaj Piotra.", "jol": -1, "no_review": true})
			else:
				G.end(e, {"txt": "Skorzystał, podziękował i wyszedł. Dobry uczynek bez konsekwencji.", "jol": 0, "no_review": true})})
		m.append({"label": "Odmów grzecznie", "cls": "", "cb": func():
			var leaves: bool = (f.kind == "toilet" and randf() < 0.85) or (f.kind == "dirty" and randf() < 0.5)
			if leaves:
				G.end(e, {"txt": "Poszedł dalej, mamrocząc coś o braku serca.", "jol": 0, "no_review": true})
				return
			f.aggro += 1
			G.say("„Co to znaczy nie? Ja się nigdzie nie ruszam!”")
			step.call()})
		if not f.porter:
			m.append({"label": "Skinąć na portiera (2 na 1)", "cls": "", "cb": func():
				f.porter = true
				G.say("Portier (%s) stanął dwa kroki za Tobą, ręce wzdłuż ciała. %s" % [D.PORTERS[G.S.porter].n, "Marcinek zaciska pięści. Szybko, polubownie, póki jeszcze można." if G.S.porter == "mar" else "Spojrzenie mówi „ja tu tylko stoję”."])})
		if not f.sec:
			m.append({"label": "Wezwij ochronę (dojedzie za kilka minut)", "cls": "", "cb": func():
				f.sec = true
				f.eta = U.ri(2, 4)
				G.say("Ochrona w drodze. Musisz jakoś wytrzymać do ich przyjazdu.")})
		return m
	return e

# ---------------- Bożena ----------------
static func boz_check() -> Dictionary:
	var g := staff_guest("boz", G.nm("boz") + " (kierowniczka)")
	var e := G.new_enc("special", g)
	var mood := G.boz_mood()
	e.title = "%s sprawdza wydruki" % G.nm("boz")
	e.hint = "Humor: %s." % ("czepia się wszystkiego" if mood > 0.4 else ("ogląda kotki w telefonie" if mood < -0.35 else "neutralna"))
	var names: Array = []
	for r in G.S.rooms:
		if r.occ != null and not r.occ.ghost and not r.occ.corp: names.append([r.id, r.occ.name, r.occ.rate])
	var nm1: Array = U.pick(names) if not names.is_empty() else ["201", "pan Kowalski", 380]
	var finds: Array = [
		"gość %s (pokój %s) nie zapłacił za pierwszą noc. Pobranie przeoczone." % [nm1[1], nm1[0]],
		"w pokoju %s (%s) pobrano złą kwotę: %s zamiast %s za noc." % [nm1[0], nm1[1], U.zl(int(nm1[2]) - 40), U.zl(nm1[2])],
		"%s (pokój %s) nie ma wpisanego depozytu na karcie, a miał być." % [nm1[1], nm1[0]],
		"śniadania sprzedane, ale nie wpisane do rachunku pokoju %s." % nm1[0],
		"wczesny check-in %s nie został naliczony, a gość podobno zapłacił gotówką." % nm1[1],
		"brakuje numeru IHG w profilu gościa z pokoju %s." % nm1[0],
		"zła kategoria pokoju w rezerwacji %s: gość dostał inny, a zmiana nie wpisana." % nm1[1],
		"dokument gościa z pokoju %s nie został zeskanowany, a to wymóg." % nm1[0],
	]
	var find: String = U.pick(finds)
	if mood < -0.35:
		e.say = "%s odrywa się od filmiku z kotkami: „No… coś znalazłam: %s Ale dziś mi się nie chce. Napraw to jakoś.”" % [G.nm("boz"), find]
	else:
		e.say = "%s kładzie wydruk na ladzie: „Patrz: %s I zobaczmy, co jeszcze znajdę. Zawsze coś się znajdzie.”" % [G.nm("boz"), find]
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.menu = func():
		var m: Array = []
		m.append({"label": "Przyznaj się i popraw błąd", "cls": "good", "cb": func():
			G.S.boz.alert = 0
			G.end(e, {"txt": "Przyznałeś się i poprawiłeś. %s kiwnęła głową: „No właśnie tak.” Alert zdjęty." % G.nm("boz"), "jol": 0, "rel": {"boz": 1}, "no_review": true})})
		m.append({"label": "Wykręć się: „to wina systemu”", "cls": "", "cb": func():
			if randf() < 0.5:
				G.S.boz.alert = 0
				G.end(e, {"txt": "%s westchnęła: „Ten system…”. Odpuściła." % G.nm("boz"), "jol": 0, "no_review": true})
			else:
				G.S.boz.alert = 3
				G.end(e, {"txt": "%s sprawdziła logi. Wykręt się nie udał. Będzie Cię teraz prześwietlać." % G.nm("boz"), "jol": -3, "rel": {"boz": -1}, "no_review": true})})
		m.append({"label": "Zwal na %s („on tego nie naprawił”)" % G.nm("tad"), "cls": "danger", "cb": func():
			if randf() < 0.6:
				G.S.boz.alert = 0
				G.end(e, {"txt": "%s zanotowała „zgłosić do Tadka”. Ty wychodzisz czysty, Tadek nie będzie zachwycony." % G.nm("boz"), "jol": 0, "rel": {"tad": -1}, "no_review": true})
			else:
				G.end(e, {"txt": "%s: „Przecież to była Twoja zmiana.” Wpadka podwójna." % G.nm("boz"), "jol": -2, "rel": {"boz": -1, "tad": -1}, "no_review": true})})
		if mood < -0.2:
			m.append({"label": "Cichcem zrób zdjęcie jej filmikom z kotkami (haki)", "cls": "danger", "cb": func():
				G.S.evidence += 1
				if randf() < 0.3:
					G.end(e, {"txt": "Zrobiłeś zdjęcie, ale %s zauważyła błysk. Cisza, spojrzenie, nic nie powiedziała. To najgorsze." % G.nm("boz"), "jol": -3, "rel": {"boz": -2}, "no_review": true, "err": true})
				else:
					G.S.boz.alert = 0
					G.end(e, {"txt": "Masz zdjęcie ekranu z filmikami. Niewiele, ale to już coś na Bożenę.", "jol": 0, "no_review": true})})
		return m
	return e

# ---------------- Piotr (nakładka na obsługę gościa) ----------------
static func piotr_menu() -> Array:
	var s: Dictionary = G.S
	return [
		{"label": "Wysłuchaj jego historii do końca", "cls": "", "cb": func():
			s.piotr_active = false
			s.rel.pio = clampi(s.rel.pio + 1, -5, 5)
			G.E.pat -= 14
			if randf() < 0.12 and s.evidence < 5:
				s.evidence += 1
				G.toast("%s przy okazji wspomina, kto i kiedy ogląda kotki zamiast pracować. Masz haka na Bożenę." % G.nm("pio"))
			else:
				G.toast("%s opowiedział wszystko ze szczegółami i odszedł szczęśliwy. Gość czekał." % G.nm("pio"))
			G.changed.emit()},
		{"label": "Poproś Piotra o deep cleaning toalety na dole", "cls": "good", "cb": func():
			s.piotr_active = false
			var n: int = int(s.get("pio_deep", 0)) + 1
			s["pio_deep"] = n
			var dirty: bool = s.lobby_dirty
			if n == 1 or (n == 2 and dirty):
				s.rel.pio = clampi(s.rel.pio + 1, -5, 5)
				s.lobby_dirty = false
				G.E.pat -= 3
				G.toast("%s pobiegł z mopem. Szczęśliwy człowiek." % G.nm("pio"))
			elif n == 2:
				G.E.pat -= 4
				G.toast("%s: „Przecież dopiero co szorowałem… no dobra, jeszcze raz.” Westchnął, ale poszedł." % G.nm("pio"))
				s.lobby_dirty = false
			elif n == 3:
				s.rel.pio = clampi(s.rel.pio - 1, -5, 5)
				G.E.pat -= 6
				s.lobby_dirty = false
				G.toast("%s: „Trzeci raz dzisiaj?! Bez przesady, mam też inne obowiązki.” Poszedł, ale z miną obrażonej królowej." % G.nm("pio"))
			else:
				s.rel.pio = clampi(s.rel.pio - 2, -5, 5)
				G.E.pat -= 8
				G.toast("%s: „Nie! Dość! Toaleta jest czysta, a ja nie jestem Twoim służącym.” Nie ruszył palcem." % G.nm("pio"))
			G.changed.emit()},
		{"label": "Daj mu kawę i zagadaj: „Wpadnij później, pogadamy”", "cls": "", "cb": func():
			s.piotr_active = false
			s.rel.pio = clampi(s.rel.pio + 1, -5, 5)
			G.E.pat -= 8
			G.coffee_given()
			G.toast("%s odszedł zadowolony. Kawa zrobiła robotę." % G.nm("pio"))
			G.changed.emit()},
		{"label": "Powiedz stanowczo, że masz gości", "cls": "danger", "cb": func():
			if randf() < 0.6:
				s.piotr_active = false
				s.rel.pio = clampi(s.rel.pio - 1, -5, 5)
				G.toast("%s odszedł obrażony." % G.nm("pio"))
			else:
				s.rel.pio = clampi(s.rel.pio - 2, -5, 5)
				G.E.pat -= 6
				G.toast("%s urażony zostaje i opowiada, że kiedyś to były czasy." % G.nm("pio"))
			G.changed.emit()},
	]

static func clean_self() -> void:
	G.S.lobby_dirty = false
	G.S.clock += 30
	if G.E != null: G.E.pat -= 15
	G.toast("Posprzątałeś lobby sam. Pachnie środkiem, a Ty masz minus pół godziny.")
	G.changed.emit()

static func call_piotr() -> void:
	G.S.lobby_dirty = false
	G.S.piotr_pending = true
	G.S.rel.pio = clampi(G.S.rel.pio + 1, -5, 5)
	G.toast("%s już biegnie z wiadrem. (I zaraz zacznie gadać.)" % G.nm("pio"))
	G.changed.emit()

# ---------------- wracający goście ----------------
static func returner_bad(it: Dictionary) -> Dictionary:
	var src: Dictionary = it.who.g
	var e := G.new_enc("special", src)
	e.title = "Wraca niezadowolony gość"
	e.hint = "Wraca z miną człowieka, który czekał na tę rozmowę od wczoraj."
	e.say = "„Dzień dobry. Wczoraj miałem u was sprawę (%s) i potraktowano mnie fatalnie. Wracam po satysfakcję – albo wystawię taką opinię, że ją zapamiętacie.”" % it.who.ctx
	e.issue = {"k": "none", "fraud": false}
	e.menu = func():
		return [
			{"label": "Przeproś szczerze i wysłuchaj", "cls": "good", "cb": func(): G.end(e, {"txt": "Przeprosiłeś, wysłuchałeś i zanotowałeś. Gość trochę ochłonął.", "sat": 7.5, "jol": 3, "tags": ["kind", "fair"]})},
			{"label": "Przeprosiny + upgrade + voucher na śniadanie", "cls": "", "cb": func():
				G.S.today.freeUp += 1
				G.end(e, {"txt": "Pakiet przeprosinowy zadziałał. Gość wychodzi z uśmiechem.", "rev": -79, "sat": 9.5, "jol": 0, "tags": ["kind", "fair", "upgrade"]})},
			{"label": "„Nic więcej nie da się zrobić”", "cls": "danger", "cb": func(): G.end(e, {"txt": "Gość wystawił 1★ i oznaczył hotel w mediach społecznościowych.", "sat": 1, "jol": -6, "tags": ["rude"], "always": true})},
			{"label": "Wezwij kierowniczkę (Jolantę)", "cls": "", "cb": func(): G.end(e, {"txt": "Jolanta przyszła z uśmiechem, który nie sięgał oczu. Gość się uspokoił, Ty zostałeś skomentowany.", "sat": 6, "jol": -5, "tags": ["fair"]})},
		]
	return e

static func returner_good(it: Dictionary) -> Dictionary:
	var src: Dictionary = it.who.g
	var e := G.new_enc("special", src)
	e.title = "Stały gość wraca!"
	e.hint = "Uśmiecha się szeroko i wita Cię po imieniu."
	e.say = "„Dzień dobry! Znowu my – ostatnio było tak cudownie, że wróciliśmy na weekend. Ten sam pokój co poprzednio?”"
	e.issue = {"k": "none", "fraud": false}
	e.menu = func():
		return [
			{"label": "Sprzedaj najlepszy dostępny pokój w cenie katalogowej", "cls": "good", "cb": func():
				var t := "APT" if not G.free_rooms("APT").is_empty() else ("PRM" if not G.free_rooms("PRM").is_empty() else "SUP")
				var n: int = G.sell_rooms(t, 1, 2, G.rack(t), e.g.name, "rich")
				if n == 0:
					G.no_room(e)
					return
				G.end(e, {"txt": "Sprzedałeś %s w pełnej cenie stałym gościom. To jest lojalność, która się opłaca." % D.TYPES[t].n, "sat": 9, "jol": 4 + (2 if t == "APT" else 0), "tags": ["kind"], "always": true})},
			{"label": "Daj im „ich” pokój z kartką od zespołu", "cls": "", "cb": func():
				var n: int = G.sell_rooms("SUP", 1, 2, U.r10(G.rack("SUP") * 0.95), e.g.name, "mid")
				if n == 0:
					G.no_room(e)
					return
				G.end(e, {"txt": "Powitalne ciastko i odręczna kartka. Gość wzruszony.", "sat": 10, "jol": 2, "tags": ["kind"], "always": true})},
			{"label": "Zaproponuj pakiet śniadanie + spa (260 zł)", "cls": "", "cb": func():
				var n: int = G.sell_rooms("SUP", 1, 2, G.rack("SUP"), e.g.name, "mid")
				if n == 0:
					G.no_room(e)
					return
				if randf() < 0.6:
					G.S.today.upsells += 1
					G.end(e, {"txt": "Pakiet kupiony od ręki.", "rev": 260, "sat": 9, "jol": 4, "tags": ["kind"]})
				else:
					G.end(e, {"txt": "Pakiet odrzucony, ale pokój sprzedany.", "sat": 8, "jol": 1, "tags": ["kind"]})},
		]
	return e

# ---------------- Jolanta zagląda na recepcję ----------------
static func jol_visit() -> Dictionary:
	var g := staff_guest("jol", G.nm("jol_short") + " (Dyrektor Sprzedaży)")
	var e := G.new_enc("special", g)
	e.title = "%s zagląda na recepcję" % G.nm("jol_short")
	e.hint = "Przechodziła korytarzem. Przypadkiem. Z tabletem w ręku."
	e.say = "„Panie %s, jak tam dzisiaj? Widzę liczby, ale chcę usłyszeć, co Pan o tym sądzi.”" % G.nm("me_voc")
	e.flags.no_walkout = true
	e.decay = 0.3
	e.issue = {"k": "none", "fraud": false}
	var me: String = G.nm("me_voc")
	e.menu = func():
		var m: Array = []
		m.append({"label": "Zdaj rzetelny raport (obłożenie, ceny, plan na wieczór)", "cls": "good", "cb": func():
			var load := float(G.occupied_count() + G.expected_remaining()) / G.NR
			var goal: float = D.OCC_GOAL[G.S.season]
			if load >= goal + (0.04 if G.S.raised else 0.0):
				G.end(e, {"txt": "Raport jasny i konkretny. %s: „Dobrze, panie %s. Tak ma to wyglądać. Proszę trzymać cenę.”" % [G.nm("jol_short"), me], "jol": 3, "no_review": true})
			elif load >= goal - 0.12:
				G.end(e, {"txt": "%s: „Prawie, panie %s. Wieczorem walk-iny mają zrobić różnicę, proszę ich nie rozdawać za półdarmo.”" % [G.nm("jol_short"), me], "jol": 1, "no_review": true})
			else:
				G.end(e, {"txt": "%s: „Za mało, panie %s. Pusty pokój jest tym droższy, im dłużej stoi pusty. Proszę działać.”" % [G.nm("jol_short"), me], "jol": -1, "no_review": true})})
		m.append({"label": "Zażartuj, że przy takim wyniku należałaby się podwyżka", "cls": "", "cb": func():
			if G.S.raised:
				G.end(e, {"txt": "%s: „Panie %s, dopiero co dostał Pan podwyżkę. Proszę mi najpierw pokazać, za co.”" % [G.nm("jol_short"), me], "jol": -3, "no_review": true})
				return
			var good: bool = G.S.jol >= 70 and (G.S.hist.is_empty() or G.S.hist[G.S.hist.size() - 1].ratio >= 1.0)
			if good:
				G.S.raise_hint += 1
				G.end(e, {"txt": "%s uśmiechnęła się kącikiem ust: „Zobaczymy po remanencie, panie %s. Ale niech Pan nie przeciąga struny.” Wygląda na to, że żart wylądował." % [G.nm("jol_short"), me], "jol": 1, "no_review": true})
			elif G.S.jol >= 45:
				G.end(e, {"txt": "%s: „Panie %s, pan tylko o tych pieniądzach, też bym chciała dostać podwyżkę.” Po chwili dodała: „Przynieś mi lepszy ADR, to pogadamy.”" % [G.nm("jol_short"), me], "jol": 0, "no_review": true})
			else:
				G.end(e, {"txt": "%s: „Panie %s, pan tylko o tych pieniądzach, też bym chciała dostać podwyżkę.” Śmiechu nie było. Zła pora na żarty." % [G.nm("jol_short"), me], "jol": -2, "no_review": true})})
		if G.S.thank_ready:
			m.append({"label": "Podziękuj za dobrą decyzję przy overbookingu (przeniesiony gość był zadowolony)", "cls": "good", "cb": func():
				G.S.thank_ready = false
				G.end(e, {"txt": "%s: „Proszę bardzo, panie %s, jestem tutaj od tego, żeby Pana uczyć, proszę korzystać.” (zapisała sobie, że słucha)" % [G.nm("jol_short"), me], "jol": 3, "no_review": true})})
		m.append({"label": "Poproś o radę w sprawie cen na wieczór", "cls": "", "cb": func():
			e.pat -= 6
			var sp: int = G.spare_total()
			if sp <= 2: G.say("„Zostało %d wolnych po rezerwacjach. Walk-iny proszę sprzedawać drożej, nawet o 30–50%%. Niech sami zrezygnują, jak im nie pasuje.”" % sp)
			elif sp <= 5: G.say("„Wolnych po rezerwacjach: %d. Cena katalogowa, bez obniżek. Upgrade’y tylko dla członków Gold wzwyż.”" % sp)
			else: G.say("„Mamy %d wolnych po rezerwacjach, więc można trochę zejść z ceny. Ale pamiętaj o 80%% katalogu.”" % sp)})
		m.append({"label": "Wymigaj się: „mam kolejkę gości”", "cls": "danger", "cb": func():
			G.end(e, {"txt": "%s zmarszczyła brwi i poszła dalej. „Porozmawiamy po zmianie, panie %s.”" % [G.nm("jol_short"), me], "jol": -2, "no_review": true})})
		return m
	return e

# ---------------- goście Jet2Holiday: nocna burda ----------------
static func jet2_noise() -> Dictionary:
	var cands: Array = G.S.rooms.filter(func(r): return r.occ != null and r.occ.jet2 and r.occ.nightsLeft > 0)
	if cands.is_empty(): return wiola()
	var room: Dictionary = U.pick(cands)
	var o: Dictionary = room.occ
	var g: Dictionary = o.g
	var e := G.new_enc("special", g)
	e.title = "Hałas w pokoju %s (Jet2Holiday)" % room.id
	e.hint = "Zgłoszenia z sąsiednich pokoi. Z korytarza słychać śpiewy po angielsku i brzęk butelek."
	e.say = "Sąsiedzi dzwonią już trzeci raz: „Tu jest impreza, nie hotel! Jest pierwsza w nocy!”"
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	var neighbors := func():
		var others: Array = G.S.rooms.filter(func(r): return r.occ != null and r != room and not r.occ.ghost and not r.occ.corp)
		others.shuffle()
		for i in mini(2, others.size()):
			others[i].occ.sat = clampf(others[i].occ.sat - 1.5, 1.0, 10.0)
			others[i].occ.tags.append("noise")
	var calm := func(txt: String, jol: int):
		G.end(e, {"txt": txt, "sat": 7, "jol": jol, "no_review": true})
	e.menu = func():
		var pn: String = D.PORTERS[G.S.porter].n
		return [
			{"label": "Idź sam i poproś o ciszę", "cls": "", "cb": func():
				if randf() < 0.55:
					o.sat -= 0.3
					calm.call("Poszedłeś, uśmiechnąłeś się, wytłumaczyłeś. „Sorry, mate, we'll keep it down.” Cisza zapadła do rana.", 1)
				else:
					G.S.clock += 20
					neighbors.call()
					calm.call("Obiecali ciszę, a po dwudziestu minutach było głośniej niż wcześniej. Sąsiedzi nie spali.", -1)},
			{"label": "Wyślij portiera (%s)" % pn, "cls": "", "cb": func():
				G.send_porter(30)
				var p: float = {"grz": 0.85, "bog": 0.6, "pat": 0.5, "mar": 0.35}[G.S.porter]
				if randf() < p:
					calm.call("%s pogadał z nimi po męsku (i trochę po angielsku). Zrobiło się cicho." % pn, 1)
				elif G.S.porter == "mar":
					o.sat = clampf(o.sat - 2.5, 1.0, 10.0)
					G.S.today.incidents += 1
					neighbors.call()
					G.end(e, {"txt": "Marcinek zaczął od „cisza, bo wywalę”, a skończyło się szarpaniną na korytarzu. Gość z 3. piętra będzie miał o tym do powiedzenia na Booking.com.", "sat": 3, "jol": -4, "no_review": true, "err": true})
				else:
					neighbors.call()
					calm.call("%s próbował, ale impreza trwa dalej." % pn, -1)},
			{"label": "Wezwij ochronę", "cls": "", "cb": func():
				o.sat = clampf(o.sat - 2.0, 1.0, 10.0)
				calm.call("Ochrona w kilka minut uciszyła pokój. Sąsiedzi spokojni, goście Jet2 obrażeni, ale cisza jest.", 0)},
			{"label": "Zignoruj i liczyć na to, że przejdzie", "cls": "danger", "cb": func():
				neighbors.call()
				G.end(e, {"txt": "Nie zrobiłeś nic. Hałas trwał do trzeciej nad ranem, a sąsiedzi zapamiętają to w opiniach.", "sat": 3, "jol": -2, "no_review": true})},
		]
	return e

# ---------------- interludia: ktoś inny przy ladzie (presja czasu) ----------------
static func spawn_visitor() -> void:
	var occ: Array = G.S.rooms.filter(func(r): return r.occ != null and r.occ.nightsLeft > 0 and not r.occ.ghost and not r.occ.corp)
	if occ.is_empty(): return
	var room: Dictionary = U.pick(occ)
	var kind: String = U.pick(["keys", "flowers", "askroom"])
	G.S.today.visitors += 1
	G.S.visitor = {"kind": kind, "room": room, "t": 10.0, "who": U.pick(["młoda kobieta", "starszy pan", "chłopak z plecakiem", "kurier"]), "taken": false,
		"inroom": randf() < 0.55, "urgent": randf() < 0.35, "surprise": randf() < 0.8, "shady": randf() < 0.1, "checked": false}
	G.toast("Ktoś nowy stanął przy ladzie i czeka. Masz chwilę, żeby się nim zająć.")

static func visitor_text() -> String:
	var v: Dictionary = G.S.visitor
	var o: Dictionary = v.room.occ
	match v.kind:
		"keys": return "%s: „Dzień dobry, mam klucze od samochodu dla pana %s z pokoju %s. Mogę je zostawić?”" % [v.who, o.name, v.room.id]
		"flowers": return "%s: „Dostarczam kwiaty dla %s, pokój %s. Ma być niespodzianka.”" % [v.who, o.name, v.room.id]
	return "%s: „Przepraszam, w którym pokoju mieszka %s? Mam dla niego sprawę.”" % [v.who, o.name]

static func visitor_done(good: bool, txt: String, d_addr: float, d_cur: float = 0.0, jol: int = 0) -> void:
	var v: Dictionary = G.S.visitor
	G.S.visitor = null
	if v.room.occ != null:
		v.room.occ.sat = clampf(v.room.occ.sat + d_addr, 1.0, 10.0)
		if d_addr < 0 and not v.room.occ.tags.has("wait"): v.room.occ.tags.append("wait")
	if G.E != null:
		G.E.sat += d_cur
		G.E.pat -= 6 if good else 0
	if jol != 0:
		G.S.jol = clampf(G.S.jol + jol, -20, 100)
	G.toast(txt)
	G.changed.emit()

static func visitor_expired() -> void:
	visitor_done(false, "Osoba przy ladzie nie doczekała się obsługi i wyszła. Adresat będzie niezadowolony, a gość przy ladzie widział całą scenę. (−1 pkt)", -1.5, -0.5, -1)

static func visitor_menu() -> Array:
	var v: Dictionary = G.S.visitor
	var m: Array = []
	if v.kind == "askroom":
		m.append({"label": "Nie podawaj numeru pokoju: zaproponuj zostawienie wiadomości lub kontakt przez recepcję", "cls": "", "cb": func(): visitor_done(true, "Zapisałeś wiadomość i obiecałeś, że gość oddzwoni. Dyskrecja zachowana.", 0.4)})
		m.append({"label": "Zadzwoń do pokoju i zapytaj gościa, czy chce rozmawiać", "cls": "", "cb": func():
			if v.inroom and randf() < 0.7: visitor_done(true, "Gość odebrał i zgodził się zejść. Rozmowa na ladzie, bez wiedzy o numerze pokoju.", 0.3)
			else: visitor_done(true, "Nikt nie odebrał albo gość nie miał ochoty. Osoba zostawiła wiadomość. Trochę zeszło.", -0.3)})
		m.append({"label": "Podaj numer pokoju (to tylko chwila)", "cls": "", "cb": func():
			if randf() < 0.5: visitor_done(false, "Pod pokojem zrobiła się awantura: to nie był znajomy. Gość zgłasza naruszenie prywatności.", -2.5, 0.0, -3)
			else: visitor_done(false, "Nic się nie stało, ale to było nieostrożne i niezgodne z procedurą.", -0.3)})
		return m
	var what := "klucze" if v.kind == "keys" else "kwiaty"
	var porter_ok: bool = not G.porter_busy()
	m.append({"label": "Zadzwoń do gościa w pokoju", "cls": "", "cb": func():
		if not v.inroom:
			visitor_done(true, "Nikt nie odbiera. Zostawiłeś %s w depozycie z notatką.%s" % [what, " Gość akurat ich potrzebował." if (v.kind == "keys" and v.urgent) else ""], -0.9 if (v.kind == "keys" and v.urgent) else -0.1)
		elif v.kind == "flowers" and v.surprise:
			visitor_done(true, "Gość zszedł, ale niespodzianka została zepsuta („Ach, to miało być niespodzianką…”).", -0.7)
		else:
			visitor_done(true, "Gość zszedł, odebrał %s i podziękował." % what, 0.8)})
	m.append({"label": "Przyjmij do depozytu, wpisz do księgi i zostaw wiadomość", "cls": "", "cb": func():
		if v.kind == "keys" and v.urgent: visitor_done(true, "Klucze czekają w depozycie, ale gość potrzebował ich od razu i dowiedział się za późno.", -1.0)
		elif v.kind == "flowers" and v.surprise: visitor_done(true, "Kwiaty w chłodni, karteczka przy kluczu. Gość wraca i ma niespodziankę. Perfekcyjnie.", 1.0)
		else: visitor_done(true, "%s w depozycie, gość odebrał przy najbliższej okazji. Bez fajerwerków." % what.capitalize(), 0.4)})
	m.append({"label": "Poproś portiera, żeby zaniósł do pokoju%s" % ("" if porter_ok else " (jest zajęty na zleceniu)"), "cls": "", "cb": func():
		if not porter_ok:
			G.say("Portier jest teraz na zleceniu i nie ma go przy recepcji. Musisz wybrać coś innego.")
			return
		G.send_porter(10)
		var r := randf()
		if r < 0.1: visitor_done(false, "Portier zapukał pod zły numer. Pomyłka wyszła dopiero po godzinie.", -1.3)
		elif not v.inroom: visitor_done(true, "Portier zostawił %s pod drzwiami: nikogo nie było. Trochę niepewnie, ale dotarło." % what, 0.1)
		elif v.kind == "flowers" and not v.surprise: visitor_done(true, "Portier zaniósł kwiaty. Gość się ucieszył.", 0.9)
		else: visitor_done(true, "Portier zaniósł %s do drzwi. Gość zadowolony z obsługi." % what, 0.8)})
	if not v.checked:
		m.append({"label": "Sprawdź, kto to jest i od kogo (ok. 3 min)", "cls": "", "cb": func():
			v.checked = true
			G.S.clock += 3
			if v.shady:
				visitor_done(true, "Osoba plącze się w zeznaniach: nie ma żadnego zlecenia. Odesłana. Dobrze, że zapytałeś.", 0.2, 0.0, 2)
			else:
				if G.E != null: G.E.pat -= 4
				G.say("„Przecież to zwykła dostawa…” (osoba lekko się zżyma, ale wszystko się zgadza; tracisz trochę czasu)")})
	m.append({"label": "Poproś o chwilę cierpliwości i dokończ obecną rozmowę", "cls": "", "cb": func():
		v.t -= 6.0
		G.say("„Dobrze, poczekam.” (osoba przy ladzie patrzy na zegarek)")})
	m.append({"label": "Odeślij: „nie przyjmujemy rzeczy od osób trzecich”", "cls": "danger", "cb": func():
		if v.kind == "keys" and not v.urgent: visitor_done(false, "Odesłałeś osobę. Gość dostał klucze od innej osoby, ale mruknął coś o „sztywnych zasadach”.", -0.5)
		else: visitor_done(false, "Odesłałeś osobę z niczym. Adresat dowie się o tym od kogoś innego i nie będzie zadowolony.", -1.2, 0.0, 0)})
	return m
