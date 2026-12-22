class_name Events
# Zdarzenia dnia: goście bez rezerwacji, telefony o anulację, późne wymeldowanie.

const LATE_T := [840, 960, 1080]

static func tariff(res: Dictionary) -> String:
	return "bezzwrotna (nonref)" if res.get("nonref", false) else "elastyczna (anulacja do 16:00 w dniu przyjazdu)"

# ---------------- gość „z rezerwacją”, której nie ma ----------------
static func noresv() -> Dictionary:
	var kind: String = U.pick(["wawel", "wawel", "wrongdate", "fake"])
	var wallet: String = G.pick_wallet()
	var g: Dictionary = G.mk_guest(wallet)
	var e := G.new_enc("noresv", g)
	e.type = U.pick(["STD", "STD", "SUP", "QUE"] if wallet != "rich" else ["SUP", "PRM", "APT"])
	e.nights = U.ri(1, 3)
	e.lux = randf() < 0.25
	e.nonref = randf() < 0.5
	e.nk = kind
	e.checked = false
	e.tries = 0
	e.issue = {"k": "none", "fraud": false}
	e.title = "„Mam rezerwację” (której nie widać)"
	e.hint = U.pick(D.HINTS[wallet])
	var today: int = (G.S.day - 1) % 7
	var rows: Array = []
	match kind:
		"wawel":
			rows = [["Hotel", "Hotel Indigo Kraków Wawel Castle", false], ["Gość", g.name, false], ["Pobyt", "%s → %s (%d n.)" % [D.DAYS3[today], D.DAYS3[(today + e.nights) % 7], e.nights], false], ["Taryfa", tariff({"nonref": e.nonref}), false]]
			e.say = Talk.nores(g)
		"wrongdate":
			var later: int = (today + U.ri(3, 6)) % 7
			rows = [["Hotel", "Hotel Indigo Kraków Old Town", false], ["Gość", g.name, false], ["Pobyt", "%s → %s (%d n.)" % [D.DAYS3[later], D.DAYS3[(later + e.nights) % 7], e.nights], false], ["Taryfa", tariff({"nonref": e.nonref}), false]]
			e.say = Talk.q(U.pick(["{hi}, mam rezerwację na %s. {mid}jak to Pan nie widzi? Przecież jest potwierdzenie!", "{hi}! Rezerwacja na %s, na pewno na dzisiaj. {mid}proszę sprawdzić jeszcze raz{tag}.", "{hi}. Na %s, na ten tydzień. Mam wszystko w mailu, nie rozumiem, o co chodzi{tag}."]) % g.sur, g)
		_:
			rows = [["Hotel", "Hotel Indigo Kraków Old Town", false], ["Gość", g.name, false], ["Pobyt", "%s → %s (%d n.)" % [D.DAYS3[today], D.DAYS3[(today + e.nights) % 7], e.nights], false], ["Kanał", "Booking.com", false], ["Numer", "IK%d" % U.ri(10000, 99999), false]]
			e.say = Talk.q(U.pick(["{hi}, rezerwacja z Bookingu na %s. {mid}szybko poproszę, bo jestem po locie.", "{hi}! Booking, nazwisko %s. Cała doba w drodze, proszę o klucz{tag}.", "{hi}. Rezerwowa{łem|łam} przez Bookinga na %s. Mam potwierdzenie w aplikacji."]) % g.sur, g)
			g.card_bad = true
			e.issue = {"k": "none", "fraud": true}
	e.docs = func(): return [{"t": "id", "g": e.g, "nophoto": false}, {"t": "paper", "title": "POTWIERDZENIE (z telefonu gościa)", "rows": rows}]
	e.menu = func(): return noresv_menu(e)
	return e

static func noresv_menu(e: Dictionary) -> Array:
	var m: Array = []
	var kind: String = e.nk
	m.append({"label": "Sprawdź w systemie po numerze i nazwisku", "cls": "good", "dis": e.checked, "cb": func():
		e.checked = true
		e.pat -= 6
		if kind == "wawel": G.say("W PMS: brak rezerwacji. Z potwierdzenia wynika, że gość ma rezerwację w innym hotelu sieci: Indigo Wawel Castle.")
		elif kind == "wrongdate": G.say("W PMS: jest rezerwacja na to nazwisko, ale na inny termin (kilka dni później).")
		else: G.say("W PMS: numer potwierdzenia nie istnieje ani u nas, ani w kanale Booking.com.")})
	m.append({"label": "Wytłumacz pomyłkę i odeślij gościa (wskaż drogę)", "cls": "", "cb": func():
		if kind == "fake": G.end(e, {"txt": "Odesłałeś osobę z fałszywym potwierdzeniem. Brak szkód, brak zysków.", "sat": 4, "jol": 1, "no_review": true})
		elif kind == "wawel": G.end(e, {"txt": "Gość podziękował za wskazanie drogi i poszedł do Wawel Castle. Zrobiłeś, co do Ciebie należy.", "sat": 7, "jol": 0, "no_review": true})
		else: G.end(e, {"txt": "Wyjaśniłeś, że rezerwacja jest na inny termin. Gość poszedł się zastanowić.", "sat": 5.5, "jol": 0, "no_review": true})})
	for opt in [[1.0, "Zaproponuj pokój u nas (%s, cena katalogowa)"], [0.9, "Zaproponuj pokój u nas (−10%%)"], [0.8, "Zaproponuj pokój u nas (−20%%)"]]:
		var mul: float = opt[0]
		var lab: String = opt[1] % D.TYPES[e.type].n if opt[0] == 1.0 else opt[1]
		m.append({"label": lab, "cls": "", "cb": func(): offer(e, mul)})
	m.append({"label": "Wezwij ochronę", "cls": "danger", "cb": func():
		if kind == "fake": G.end(e, {"txt": "Ochrona wyprowadziła oszusta z fałszywym potwierdzeniem. Jolanta doceniła czujność.", "sat": 2, "jol": 4, "tags": ["secure"], "no_review": true})
		else: G.end(e, {"txt": "Ochrona wyprowadziła zagubionego gościa. To była pomyłka, a nie atak. Opinia będzie.", "sat": 1, "jol": -5, "tags": ["rude", "secure"], "always": true, "err": true})})
	return m

static func offer(e: Dictionary, mul: float) -> void:
	e.pat -= 8
	e.tries += 1
	var kind: String = e.nk
	if G.free_rooms(e.type).is_empty() and G.free_rooms().is_empty():
		G.say("Nie masz teraz wolnego, czystego pokoju. (Nic tu nie sprzedasz.)")
		return
	var p: float = {"budget": 0.35, "mid": 0.45, "rich": 0.4}[e.g.wallet] + (1.0 - mul) * 2.5
	if kind == "fake": p = 0.85
	elif e.nonref: p *= 0.12
	if randf() < p:
		var price: int = U.r10(G.rack(e.type) * mul)
		G.E = Stay.walkin_from(e, price)
		G.changed.emit()
	elif e.tries >= 2 or e.pat <= 15:
		var txt := "Gość odmówił i poszedł do swojego hotelu."
		if e.nonref and kind != "fake": txt = "Gość ma rezerwację bezzwrotną w drugim hotelu i nie chce jej tracić. Poszedł tam, gdzie go oczekują."
		G.end(e, {"txt": txt, "sat": 5.5, "jol": 0, "no_review": true})
	else:
		G.say(("„Mam już zapłacone, nie mogę tego zmienić.”" if (e.nonref and kind != "fake") else "„Hm, nie wiem. Za dużo zachodu.”"))

# ---------------- telefon: anulacja rezerwacji ----------------
static func cancel_call() -> Dictionary:
	var cands: Array = G.S.book.filter(func(r): return r.status == "booked" and (r.arr == G.S.day or (r.arr == G.S.day + 1 and randf() < 0.4)) and not r.noshow and not r.get("stored", false))
	if cands.is_empty(): return Chars.wiola()
	var res: Dictionary = U.pick(cands)
	var g: Dictionary = G.mk_guest(res.wallet, {"nat": res.nat, "fem": res.fem, "first": res.first, "sur": res.sur, "eth": res.get("eth", "")})
	g.look = {}
	var e := G.new_enc("special", g)
	e.title = "Telefon: chce anulować rezerwację %s" % res.code
	e.hint = "Dzwoni z lotniska, w tle komunikaty. Nie widać twarzy."
	var flex_ok: bool = not res.nonref and (res.arr > G.S.day or G.S.clock < 960)
	e.say = "„Dzień dobry, dzwonię w sprawie rezerwacji %s na nazwisko %s (%s, %d n.). Muszę anulować, zmieniły się plany.”" % [res.code, res.name, D.TYPES[res.type].n, res.nights]
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.docs = func(): return [{"t": "res", "r": res, "show_tier": res.tier_shown}, {"t": "paper", "title": "WARUNKI", "rows": [["Taryfa", tariff(res), false], ["Teraz", U.hhmm(G.S.clock), false], ["Bezpłatna anulacja", "tak" if flex_ok else "nie (po terminie lub nonref)", false]]}]
	var cancel_done := func(txt: String, fee: int, jol: int, sat: float, premium: float):
		G.cancel_res(res, premium)
		if fee > 0: G.S.today.extra += fee
		G.end(e, {"txt": txt, "jol": jol, "sat": sat, "no_review": true})
	e.menu = func():
		var m: Array = []
		if flex_ok:
			m.append({"label": "Anuluj bezpłatnie (zgodnie z warunkami)", "cls": "good", "cb": func():
				G.S.today.cancel_acc += 1
				cancel_done.call("Rezerwacja anulowana bez opłat, zgodnie z warunkami. Pokój wraca do puli, a czy pojawi się walk-in, nie wiadomo.", 0, 0, 7, 0.4)})
			m.append({"label": "Zaproponuj zmianę terminu zamiast anulacji%s" % (" – nie chce" if e.flags.get("moved", false) else ""), "cls": "", "dis": e.flags.get("moved", false), "cb": func():
				if e.flags.get("moved", false): return
				e.flags["moved"] = true
				if randf() < 0.45:
					var today: bool = res.arr == G.S.day
					var nd: int = G.reschedule_res(res)
					if nd == 0:
						G.say("„Chętnie, ale kiedy?” W najbliższych dniach nie ma już wolnego pokoju tej kategorii. „To proszę anulować.”")
						return
					G.end(e, {"txt": "Gość przeniósł rezerwację na dobę %d (%s). %s pokój wraca do puli, a sprzedaż zostaje w hotelu." % [nd, D.DAYN[(nd - 1) % 7], "Dzisiejszy" if today else "Jutrzejszy"], "jol": 2, "sat": 7, "no_review": true})
				else:
					e.pat -= 8
					G.say("„Nie, dziękuję, nie dam rady. Proszę po prostu anulować.”")})
		else:
			m.append({"label": "Przypomnij o warunkach (brak zwrotu) i namów na przyjazd%s" % (" – nie pomogło" if e.flags.get("moved", false) else ""), "cls": "good", "dis": e.flags.get("moved", false), "cb": func():
				if e.flags.get("moved", false): return
				e.flags["moved"] = true
				var r := randf()
				if r < 0.4: G.end(e, {"txt": "Gość westchnął: „Dobrze, w takim razie przyjadę.” Rezerwacja zostaje.", "jol": 1, "sat": 6, "no_review": true})
				elif r < 0.8:
					G.make_noshow(res)
					G.end(e, {"txt": "„To trudno, nie przyjadę.” Rezerwacja została, ale gościa pewnie nie będzie. O 22:30 będziesz mógł obciążyć pierwszą noc.", "jol": 1, "sat": 5, "no_review": true})
				else:
					e.pat -= 8
					G.say("„To skandal, żądam anulacji bez opłat! Znam swoje prawa.”")})
			m.append({"label": "Anuluj, pobierz pierwszą noc (%s)" % U.zl(res.rate), "cls": "", "cb": func():
				cancel_done.call("Anulacja z opłatą pierwszej nocy zgodnie z taryfą. Hotel zarabia na pustym pokoju, a pokój może pójść drożej.", res.rate, 2, 4.5, 0.65 if res.get("nonref", false) else 0.4)})
			m.append({"label": "Anuluj bez opłaty (gest dobrej woli)", "cls": "", "cb": func():
				G.S.today.cancel_acc += 1
				cancel_done.call("Anulowałeś bez opłaty, mimo że warunki tego nie przewidywały. Gość szczęśliwy, Jolanta mniej.", 0, -1, 9, 0.3)})
		m.append({"label": "Odmów anulacji", "cls": "danger", "cb": func():
			# odmowa ma skutek: gość albo nie przyjedzie, albo przyjedzie z pretensją
			if randf() < 0.5: G.make_noshow(res)
			else: res["grudge"] = true
			if flex_ok:
				G.end(e, {"txt": "Warunki pozwalały na bezpłatną anulację, a Ty odmówiłeś. Gość rozłączył się w pół słowa. Może nie przyjedzie, a jeśli przyjedzie, to z pretensją.", "jol": -1, "why": "odmowa wbrew warunkom rezerwacji", "sat": 2.5, "tags": ["rude"], "always": true})
			else:
				G.end(e, {"txt": "Gość został przy rezerwacji z niezadowoleniem. Może nie przyjedzie, a jeśli przyjedzie, to z pretensją.", "jol": 0, "sat": 4, "no_review": true})})
		return m
	return e

# ---------------- późne wymeldowanie ----------------
static func latecheck(it: Dictionary) -> Dictionary:
	var o: Dictionary = it.occ
	var r: Dictionary = it.room
	var g: Dictionary = o.g
	var e := G.new_enc("special", g)
	var desire: int = U.pick(LATE_T) if o.wallet != "rich" else U.pick([960, 1080, 1080])
	var desperate: float = randf()
	e.title = "Prośba o późne wymeldowanie · pokój %s" % r.id
	e.hint = U.pick(D.HINTS[o.wallet])
	var say := {840: "Mam spotkanie po południu, do drugiej mi wystarczy.", 960: "Do czwartej bym się wyrobił.", 1080: "Mam wylot dopiero wieczorem, najlepiej do szóstej."}
	e.say = "„Dzień dobry, czy mogę się wymeldować później niż o dwunastej? %s”" % say[desire]
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	var tier_txt: String = D.TIERS[o.tier] if o.tier >= 0 else "brak"
	e.docs = func(): return [{"t": "paper", "title": "POBYT · POKÓJ %s" % r.id, "rows": [["Gość", o.name, false], ["Stawka", U.zl(o.rate), false], ["IHG One Rewards", tier_txt, false], ["Standardowy check-out", "12:00", false], ["Teraz", U.hhmm(G.S.clock), false]]}]
	var grant := func(T: int, fee: int):
		var need: bool = desire >= T
		o.leave_at = T
		o.piotr_clean = T >= 960
		# Wiola: za dużo późnych wymeldowań = „moje dziewczyny nie wyrobią”
		var ln: int = int(G.S.today.get("late_n", 0)) + 1
		G.S.today["late_n"] = ln
		if ln == 2:
			G.toast("%s przez telefon: „Dwa późne wymeldowania? Moje dziewczyny dopiero zaczynają…”" % G.nm("wio"))
		elif ln >= 3:
			G.S.rel.wio = clampi(G.S.rel.wio - 1, -10, 10)
			G.S["wio_ask"] = int(G.S.get("wio_ask", 0)) + 3
			G.toast("%s: „Trzy późne wymeldowania?! Moje dziewczyny nie wyrobią ze sprzątaniem! Nie licz na szybkie pokoje.”" % G.nm("wio"))
		var ds: float = 1.0 if need else -float(desire - T) / 120.0 * 0.8
		if T < desire: ds = -float(desire - T) / 120.0 * 0.8
		o.sat = clampf(o.sat + ds, 1.0, 10.0)
		if fee > 0:
			G.S.today.extra += fee * 0.9
			G.S.kick += int(round(fee * 0.1))
			G.S.kick_risk += 0.3
		var txt := "Zgodziłeś się na wymeldowanie do %s%s." % [U.hhmm(T), (" za %s (hotel dostaje 90%%, 10%% trafia do recepcji)" % U.zl(fee)) if fee > 0 else " bez opłaty"]
		if T >= 960: txt += " Pokój posprząta Piotr po południu, bo %s już nie pracuje." % G.nm("wio")
		if o.tier >= 0 and T >= 840 and fee == 0: o.tags.append("recog")
		G.end(e, {"txt": txt, "sat": 7, "jol": 1 if fee > 0 else 0, "no_review": true})
	var mf: float = 0.7 if o.tier >= 0 else 1.0   # członkowie IHG płacą mniej
	var late_pay := func(T: int, frac: float):
		var fee: int = U.r10(o.rate * frac * mf)
		if T >= 960 and not G.piotr_late_ok():
			G.say("%s dziś po południu nie ma czasu na sprzątanie. Po 14:00 nie mogę Ci tego załatwić." % G.nm("pio"))
			return
		var wf: float = {"budget": 0.5, "mid": 0.85, "rich": 1.1}[o.wallet]
		e.pat -= 5
		if T - desire >= 60:
			# gość nie potrzebuje aż tak długo: to wygląda na próbę naciągnięcia
			o.sat = clampf(o.sat - 0.8, 1.0, 10.0)
			e.pat -= 8
			if randf() < 0.12: grant.call(T, fee)
			else: G.say("„Do %s?! Potrzebuję tylko do %s. Co to za próba naciągnięcia mnie na dopłatę?” (gość zirytowany)" % [U.hhmm(T), U.hhmm(desire)])
			return
		var p: float = (0.8 if desire >= T else 0.3) * wf * (0.7 + 0.6 * desperate)
		if randf() < clampf(p, 0.02, 0.95): grant.call(T, fee)
		else:
			if T > 840 and randf() < 0.5:
				e.flags["counter"] = T - 60
				G.say("„Za %s? To za drogo. A może do %s i bez opłaty?”" % [U.zl(fee), U.hhmm(T - 60)])
			else:
				G.say("„Za %s? Nie, dziękuję.”" % U.zl(fee))
	e.menu = func():
		var extra: Array = []
		if o.tier < 0:
			extra.append({"label": "Do 14:00 bez opłaty w zamian za zapis do IHG One Rewards%s" % ("" if not e.flags.get("su", false) else " – zgoda" if o.tier >= 0 else " – odmowa"), "cls": "", "dis": e.flags.get("su", false), "cb": func():
				e.flags["su"] = true
				e.pat -= 4
				if randf() < 0.6:
					o.tier = 0
					G.S.signups += 1
					G.S.today.signups += 1
					G.S.rel.boz = clampi(G.S.rel.boz + 1, -10, 10)
					o.tags.append("recog")
					grant.call(840, 0)
				else:
					o.sat = clampf(o.sat - 0.2, 1.0, 10.0)
					G.say("„Nie, dziękuję, nie zapisuję się do żadnych programów.” (późne wymeldowanie dalej możliwe na innych warunkach)")})
		if e.flags.has("counter"):
			extra.append({"label": "Zgódź się na %s bez opłaty (pokój może nie być gotowy dla kolejnego gościa)" % U.hhmm(int(e.flags.counter)), "cls": "", "cb": func(): grant.call(int(e.flags.counter), 0)})
		return extra + [
			{"label": "Zgódź się do 14:00 bez opłaty", "cls": "", "cb": func(): grant.call(840, 0)},
			{"label": "Zaproponuj do 16:00 za %s (%d%% stawki)" % [U.zl(U.r10(o.rate * 0.3 * mf)), int(30 * mf)], "cls": "", "cb": func(): late_pay.call(960, 0.3)},
			{"label": "Zaproponuj do 18:00 za %s (%d%% stawki)" % [U.zl(U.r10(o.rate * 0.6 * mf)), int(60 * mf)], "cls": "", "cb": func(): late_pay.call(1080, 0.6)},
			{"label": "Odmów: standardowy check-out o 12:00", "cls": "danger", "cb": func():
				o.leave_at = 720
				o.sat = clampf(o.sat - (1.5 if o.tier >= 0 else 0.8), 1.0, 10.0)
				if o.tier >= 0: o.tags.append("recog")
				G.end(e, {"txt": "Odmówiłeś. Gość wymeldowuje się o dwunastej z niewyraźną miną%s." % (", a członkowie IHG zwykle liczą na darmowe 14:00" if o.tier >= 0 else ""), "sat": 5, "jol": 0, "no_review": true})},
		]
	return e
