class_name Incidents
# Rzadkie zdarzenia losowe: nagłe zachorowanie gościa i goście dołączający do kogoś w pokoju.

const BF_FEE := 65

static func ends(g: Dictionary, m: String, f: String) -> String:
	return f if g.get("fem", false) else m

# ---------------- pogotowie ----------------
static func medical() -> Dictionary:
	var g := G.mk_guest(U.pick(["mid", "mid", "rich", "budget"]), {})
	var e := G.new_enc("special", g)
	var fem: bool = g.get("fem", false)
	e.title = "Ktoś źle się czuje"
	e.hint = "Gość jest blady i oddycha płytko. Liczy się każda minuta."
	e.say = "„Proszę o pomoc… coś jest nie tak z moim sercem… kręci mi się w głowie…” (osuwa się na ladę)"
	e.issue = {"k": "none", "fraud": false}
	e.flags = {"step": 0, "called": false}
	e.pat = 100.0
	var fin := func(txt: String, sat: int, jol: int, eta: int, err: bool):
		if eta > 0:
			G.S.amb = {"from": G.S.clock + eta, "to": G.S.clock + eta + 35}
		G.end(e, {"txt": txt, "sat": sat, "jol": jol, "always": true, "err": err, "tags": ["medical"], "rel": {"boz": 1 if not err else -1}})
	e.menu = func():
		var m: Array = []
		var who: String = g.first
		m.append({"label": "Zadzwoń pod 112 i opisz rzetelnie, co widzisz", "cls": "", "cb": func():
			fin.call("Dyspozytor zadał kilka pytań i wysłał zespół. Karetka przyjechała po kilkunastu minutach. %s została zabrana na badania, a po powrocie podziękowała za spokój i konkret." % who if fem else "Dyspozytor zadał kilka pytań i wysłał zespół. Karetka przyjechała po kilkunastu minutach. %s został zabrany na badania, a po powrocie podziękował za spokój i konkret." % who, 8, 2, 12, false)})
		m.append({"label": "Zgłoś mocniej: upadek, brak kontaktu (karetka szybciej)", "cls": "danger", "cb": func():
			if randf() < 0.7:
				fin.call("Dyspozytor potraktował zgłoszenie jako pierwszy priorytet. Karetka stała pod drzwiami po sześciu minutach, a niebieskie światła zalały lobby. Zespół uznał, że to był dobry moment na wezwanie.", 9, 3, 6, false)
			else:
				fin.call("Dyspozytor dopytał o szczegóły i usłyszał o różnicy między „nieprzytomny” a „blady i gada”. Zespół przyjechał dopiero po kwadransie, a Ty musiałeś się tłumaczyć z wyolbrzymienia.", 6, -2, 16, true)})
		m.append({"label": "Wezwij portera z apteczką i defibrylatorem, potem dzwoń", "cls": "", "cb": func():
			G.send_porter(15)
			fin.call("Portier przyniósł apteczkę, ale defibrylator okazał się niepotrzebny. Pomoc przyjechała po kwadransie, a gość trzymał się nieźle dzięki Waszej obecności.", 8, 1, 14, false)})
		m.append({"label": "Zawołaj Wiolę (miała kurs pierwszej pomocy)", "cls": "", "cb": func():
			G.S.rel.wio = clampi(G.S.rel.wio + 1, -10, 10)
			fin.call("%s przybiegła, ułożyła gościa w bezpiecznej pozycji i mówiła do niego aż do przyjazdu zespołu. Karetka dotarła po kilkunastu minutach." % G.nm("wio"), 9, 2, 13, false)})
		m.append({"label": "Poczekaj, może mu przejdzie, i obsłuż kolejnego gościa", "cls": "danger", "cb": func():
			fin.call("Po dwudziestu minutach stan się pogorszył i ktoś z lobby sam zadzwonił po pogotowie. Nikt nie powiedział tego głośno, ale cała recepcja wie, co zaszło.", 2, -8, 8, true)})
		return m
	return e

# ---------------- gość, który „dopiero przyjechał” ----------------
static func joiner_new() -> Dictionary:
	var cands: Array = G.S.rooms.filter(func(r): return r.occ != null and not r.occ.ghost and not r.occ.corp and r.occ.nightsLeft > 0)
	if cands.is_empty(): return Chars.wiola()
	var room: Dictionary = U.pick(cands)
	var host: Dictionary = room.occ.g
	var g := G.mk_guest(room.occ.wallet, {"nat": host.get("nat", "PL")})
	g.sur = host.sur
	var e := G.new_enc("special", g)
	e.title = "Gość „z rezerwacją”"
	e.hint = "Mówi pewnie, że właśnie przyjechał i chce się zameldować."
	e.say = "„Dzień dobry, jestem nowy, chcę się zameldować. Nazwisko %s. Rezerwacja będzie na pewno.”" % g.sur
	e.issue = {"k": "none", "fraud": false}
	var f: Dictionary = {"step": 0, "verified": false, "fraud": randf() < 0.22, "called": false}
	e.flags = f
	var bb: bool = room.occ.get("board", "RO") == "BB" and int(room.occ.get("pax", 1)) >= 2
	e.menu = func():
		var m: Array = []
		if f.step == 0:
			m.append({"label": "Sprawdź rezerwację w systemie", "cls": "", "cb": func():
				f.step = 1
				e.hint = "W systemie nie ma żadnej nowej rezerwacji na to nazwisko, ale jest już gość o tym nazwisku w domu."
				G.say("„No dobrze… właściwie to nie ma rezerwacji. Dołączam do osoby z pokoju %s, ale nie chciałem mówić na głos.”" % room.id)})
			m.append({"label": "Zameldowanie bez weryfikacji: „proszę, klucz”", "cls": "danger", "cb": func():
				G.end(e, {"txt": "Dałeś klucz komuś, kto nie istnieje w systemie. Gość z pokoju %s dowiedział się o tym od innych gości i zrobił awanturę o bezpieczeństwo." % room.id, "sat": 3, "jol": -5, "err": true, "no_review": true})})
			return m
		m.append({"label": "Zadzwoń do pokoju %s i potwierdź" % room.id, "dis": f.called, "cls": "", "cb": func():
			f.called = true
			if f.fraud:
				G.say("Gość z pokoju %s mówi, że nikogo nie oczekuje." % room.id)
			else:
				f.verified = true
				G.say("Gość z pokoju %s potwierdza: „Tak, to mój znajomy, proszę dać mu dublet klucza.”" % room.id)
			G.changed.emit()})
		m.append({"label": "Zarejestruj dodatkową osobę i wydaj dublet klucza", "cls": "gold", "cb": func():
			if f.fraud and not f.verified:
				G.end(e, {"txt": "Obcy wszedł do pokoju %s i nie chciał wyjść. Wezwana ochrona wyprowadziła go po godzinie, a gość zażądał rekompensaty." % room.id, "sat": 2, "jol": -6, "err": true, "no_review": true})
				return
			var fee: int = 0 if bb else BF_FEE
			room.occ.sat = clampf(room.occ.sat + 0.3, 1.0, 10.0)
			G.end(e, {"txt": "Dopisałeś osobę do pokoju %s. %s" % [room.id, "Śniadanie dla dwojga już było w cenie." if bb else "Za dodatkowe śniadanie doliczyłeś %s." % U.zl(fee)], "sat": 8, "jol": 1, "rev": fee, "no_review": true})})
		m.append({"label": "Odmów wydania klucza bez zgody gościa z pokoju", "cls": "", "cb": func():
			G.end(e, {"txt": "Poprosiłeś, żeby gość z pokoju zszedł do recepcji. Przyszedł po dwudziestu minutach i problem rozwiązano, choć nowa osoba miała kwaśną minę.", "sat": 5, "jol": 0, "no_review": true})})
		return m
	return e

# ---------------- osoba dołączająca po cichu ----------------
static func joiner_late() -> Dictionary:
	var cands: Array = G.S.rooms.filter(func(r): return r.occ != null and r.occ.get("silent_joiner", false) and r.occ.nightsLeft > 0)
	if cands.is_empty(): return Chars.wiola()
	var room: Dictionary = cands[0]
	var host: Dictionary = room.occ.g
	var others: Array = G.S.rooms.filter(func(r): return r.occ != null and r != room and not r.occ.ghost and not r.occ.corp and r.occ.nightsLeft > 0)
	others.shuffle()
	var opts: Array = [room] + others.slice(0, 2)
	opts.shuffle()
	var g := G.mk_guest("mid", {"nat": host.get("nat", "PL")})
	var e := G.new_enc("special", g)
	e.title = "Ktoś szuka gościa"
	e.hint = "Wygląda na to, że idzie na śniadanie do restauracji."
	e.say = "„Dzień dobry, ja do %s. Nie pamiętam numeru pokoju. Mamy to samo nazwisko, no, prawie. Przyjechałem w nocy, a teraz idę na śniadanie.”" % host.first
	e.issue = {"k": "none", "fraud": false}
	var f: Dictionary = {"tried": [], "found": false}
	e.flags = f
	e.menu = func():
		var m: Array = []
		for r in opts:
			var rr: Dictionary = r
			m.append({"label": "Zadzwoń do pokoju %s" % rr.id, "dis": f.tried.has(rr.id) or f.found, "cls": "", "cb": func():
				f.tried.append(rr.id)
				if rr == room:
					f.found = true
					G.say("Gość z pokoju %s mówi: „Tak, czekamy na niego, proszę go wpuścić.”" % rr.id)
				else:
					rr.occ.sat = clampf(rr.occ.sat - 0.4, 1.0, 10.0)
					G.say("Pokój %s: „Nikogo nie oczekujemy.” Głos brzmi na zirytowany." % rr.id)
				G.S.clock += 3
				G.changed.emit()})
		m.append({"label": "Zarejestruj osobę i pobierz opłatę za śniadanie (%s)" % U.zl(BF_FEE), "dis": not f.found, "cls": "gold", "cb": func():
			var fee: int = 0 if room.occ.get("board", "RO") == "BB" and int(room.occ.get("pax", 1)) >= 2 else BF_FEE
			room.occ.silent_joiner = false
			G.end(e, {"txt": "Dopisałeś osobę do pokoju %s. %s" % [room.id, "Śniadanie było już w cenie." if fee == 0 else "Dolicz %s za śniadanie." % U.zl(fee)], "sat": 8, "jol": 2, "rev": fee, "no_review": true})})
		m.append({"label": "Powiedz, że nie podajesz informacji o gościach", "cls": "", "cb": func():
			room.occ.silent_joiner = false
			var paid: bool = randf() < 0.5
			G.end(e, {"txt": "Gość zadzwonił do kogoś ze swojego telefonu i po chwili poszli razem na śniadanie. %s" % ("Gość z pokoju przyznał się do dodatkowej osoby i zapłacił." if paid else "Śniadanie dla drugiej osoby nie zostało nigdzie naliczone."), "sat": 7, "jol": 1 if paid else -1, "rev": BF_FEE if paid else 0, "no_review": true})})
		m.append({"label": "Wpuść bez sprawdzania", "cls": "danger", "cb": func():
			G.end(e, {"txt": "Gość poszedł na śniadanie i nikt nie sprawdził, czy w ogóle był zameldowany. Księgowość znajdzie to dopiero przy zamknięciu doby.", "sat": 7, "jol": -3, "err": true, "no_review": true})})
		return m
	return e

# ---------------- skarga na hałas między dwoma prawdziwymi gośćmi ----------------
static func noise() -> Dictionary:
	var occs: Array = G.S.rooms.filter(func(r): return r.occ != null and not r.occ.ghost and not r.occ.corp and r.occ.nightsLeft > 0 and r.occ.g.flag != "")
	if occs.size() < 2: return Chars.wiola()
	var party: Array = occs.filter(func(r): return r.occ.get("stag", false) or r.occ.get("jet2", false))
	var noisy: Dictionary = U.pick(party) if not party.is_empty() else U.pick(occs)
	var rest: Array = occs.filter(func(r): return r != noisy)
	var room: Dictionary = U.pick(rest)
	var g: Dictionary = room.occ.g
	var nz: Dictionary = noisy.occ
	var is_party: bool = not party.is_empty()
	var e := G.new_enc("special", g)
	e.title = "Skarga na hałas: pokój %s" % room.id
	e.hint = "Hotelowy szlafrok i wściekłość w oczach." + (" Z korytarza słychać śpiewy." if is_party else "")
	e.say = "„Jest po pierwszej w nocy, a w %s trwa impreza! Nie śpię od północy. Płacę za ciszę w sercu Krakowa!”" % noisy.id
	e.issue = {"k": "none", "fraud": false}
	e.flags.no_walkout = true
	var fin := func(txt: String, sat: float, jol: int, rev: int, tags: Array, norm: float):
		room.occ.sat = clampf(sat, 1.0, 10.0)
		nz.sat = clampf(nz.sat - norm, 1.0, 10.0)
		if not room.occ.tags.has("noise"): room.occ.tags.append("noise")
		G.end(e, {"txt": txt, "sat": sat, "jol": jol, "rev": rev, "tags": tags, "store": room.occ})
	e.menu = func():
		var free_any: bool = D.ORDER.any(func(t): return not G.free_rooms(t).is_empty())
		var m: Array = []
		m.append({"label": "Zadzwoń do pokoju %s z ostrzeżeniem" % noisy.id, "cls": "", "cb": func():
			if randf() < (0.35 if is_party else 0.55):
				fin.call("Rozmowa pomogła, w %s ucichło." % noisy.id, 6.5, 0, 0, ["noise"], 0.3)
			else:
				fin.call("Zignorowali telefon. W %s impreza trwa w najlepsze." % noisy.id, 3.0, -1, 0, ["noise"], 0.0)})
		m.append({"label": "Idź osobiście z ochroną do pokoju %s" % noisy.id, "cls": "good", "cb": func():
			fin.call("Ochrona i Ty wyprowadziliście towarzystwo z korytarza. Cisza wróciła, a gość z %s dostał przeprosiny." % noisy.id, 8.0, 1, 0, ["noise"], 0.8)})
		m.append({"label": "Przenieś skarżącego do cichego pokoju", "dis": not free_any, "cls": "", "cb": func():
			fin.call("Przeniosłeś gościa do spokojnego skrzydła. Śpi jak niemowlę.", 9.0, 0, 0, ["noise", "kind"], 0.0)})
		m.append({"label": "Zaproponuj 30% rabatu", "cls": "", "cb": func():
			fin.call("Rabat załagodził sytuację, ale nie dał ciszy.", 7.5, -1, -int(room.occ.rate * 0.3), ["refund"], 0.0)})
		return m
	return e

# ---------------- donos jednego gościa na drugiego ----------------
const TIP_KINDS := ["smoke", "pet", "extra", "tv", "balcony"]

static func tip() -> Dictionary:
	var occs: Array = G.S.rooms.filter(func(r): return r.occ != null and not r.occ.ghost and not r.occ.corp and r.occ.nightsLeft > 0 and r.occ.g.flag != "")
	if occs.size() < 2: return Chars.wiola()
	occs.shuffle()
	var ra: Dictionary = occs[0]
	var rb: Dictionary = occs[1]
	var g: Dictionary = ra.occ.g
	var gb: Dictionary = rb.occ.g
	var kind: String = U.fresh("tip_kind", TIP_KINDS, 2)
	var truth: bool = randf() < 0.6
	var e := G.new_enc("special", g)
	var fee: int = {"smoke": 400, "pet": 150, "extra": 120, "tv": 0, "balcony": 0}[kind]
	e.title = "Zgłoszenie na sąsiada: pokój %s" % rb.id
	e.hint = "Gość z pokoju %s mówi cicho, jakby się bał, że ktoś usłyszy." % ra.id
	match kind:
		"smoke": e.say = "„Nie chcę donosić, ale z pokoju %s tak czuć papierosy, że nie da się oddychać. Mam alergię na dym. Ten pokój jest niepalący, prawda?”" % rb.id
		"pet": e.say = "„Z pokoju %s od wieczora słychać szczekanie. Chyba mają tam psa. Regulamin hotelu zabrania zwierząt, prawda?”" % rb.id
		"extra": e.say = "„W pokoju %s mieszka więcej osób, niż jest zameldowanych. Dwie osoby nosiły walizki o północy. Pytam, bo my płacimy za siebie.”" % rb.id
		"tv": e.say = "„W pokoju %s telewizor gra na cały regulator od wieczora. Nie mogę zasnąć, a to przecież czwarta w nocy.”" % rb.id
		_: e.say = "„Ktoś z pokoju %s pije na balkonie i krzyczy na całą ulicę. Nie wiem, kto, ale to ten pokój.”" % rb.id
	e.issue = {"k": "none", "fraud": false}
	e.flags.no_walkout = true
	e.flags.known = false
	e.flags.evidence = false
	var wrong_name: String = ("pani " if gb.get("fem", false) else "pan ") + gb.sur
	var done := func(txt: String, a_sat: float, jol: int, rev: int, b_sat: float, err: bool):
		ra.occ.sat = clampf(a_sat, 1.0, 10.0)
		if rb.occ != null: rb.occ.sat = clampf(b_sat, 1.0, 10.0)
		G.end(e, {"txt": txt, "sat": a_sat, "jol": jol, "rev": rev, "err": err, "store": ra.occ, "tags": ["fair"] if jol >= 0 else ["rude"]})
	e.menu = func():
		var m: Array = []
		m.append({"label": "Poproś portiera o dyskretne sprawdzenie korytarza przy pokoju %s" % rb.id, "dis": e.flags.known or G.porter_busy(), "cls": "", "cb": func():
			G.send_porter(20)
			e.flags.known = true
			e.pat -= 6
			var sees: bool = (randf() < 0.85) == truth   # portier rzadko się myli
			e.flags.evidence = sees
			G.say("Portier wrócił: „%s” " % ("Szefie, potwierdzam, wyraźnie to czuć / słychać." if sees else "Nic nie zauważyłem, wszystko cicho.") + "(Dowód nie jest pewny: portier przeszedł tylko korytarzem.)")})
		m.append({"label": "Zadzwoń do pokoju %s i grzecznie zapytaj" % rb.id, "cls": "", "cb": func():
			if truth:
				if randf() < 0.7:
					done.call("Gość z %s przyznał się i obiecał przestać. Sąsiad z %s dostał przeprosiny w imieniu hotelu." % [rb.id, ra.id], 7.5, 1, 0, rb.occ.sat - 0.4, false)
				else:
					done.call("Gość z %s zaprzeczył i odłożył słuchawkę. Nic się nie zmieniło, a skarżący jest niezadowolony." % rb.id, 4.5, -1, 0, rb.occ.sat - 0.5, false)
			else:
				done.call("Gość z %s był oburzony, że ktoś go o to podejrzewa. Skarżący dowiedział się, że to jednak nie z tego pokoju, i też jest skwaszony." % rb.id, 5.5, 0, 0, 5.0, false)})
		if fee > 0:
			m.append({"label": "Naliczyć opłatę %s (%s)" % [{"smoke": "za palenie w pokoju", "pet": "za zwierzę", "extra": "za dodatkową osobę"}[kind], U.zl(fee)], "dis": not e.flags.known, "cls": "danger", "cb": func():
				if e.flags.evidence and truth:
					if rb.occ != null and not rb.occ.tags.has("strict"): rb.occ.tags.append("strict")
					done.call("Naliczyłeś opłatę. Gość z %s zrzędził, ale zapłacił. Skarżący dostał wyrazy wdzięczności." % rb.id, 8.5, 2, fee, 3.5, false)
				elif truth:
					done.call("Naliczyłeś opłatę bez twardego dowodu. Gość z %s zrobił awanturę i opłata poszła do anulowania. Skarżący mimo to ma rację, ale hotel wyszedł na amatorów." % rb.id, 6.0, -3, 0, 2.5, true)
				else:
					done.call("Naliczyłeś opłatę niewinnemu gościowi z %s. Gość zagroził recenzją i prawnikiem, więc opłatę cofnąłeś." % rb.id, 5.0, -4, 0, 2.0, true)})
		m.append({"label": "Przeproś skarżącego i zaproponuj przeniesienie do cichszego pokoju", "dis": not D.ORDER.any(func(t): return not G.free_rooms(t).is_empty()), "cls": "", "cb": func():
			done.call("Przeniosłeś gościa z %s do wolnego pokoju na innym piętrze. Podziękował i nie drążył tematu." % ra.id, 8.5, 0, 0, rb.occ.sat, false)})
		m.append({"label": "Odpowiedz, że hotel nie komentuje zachowania innych gości", "cls": "", "cb": func():
			done.call("Skarżący usłyszał standardową formułkę i nie był zadowolony. „Czyli nic z tym nie zrobicie?”", 4.0, -1, 0, rb.occ.sat, false)})
		return m
	return e
