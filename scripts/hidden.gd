class_name Hidden
# Ukryci goście: na początku wyglądają na kłopot, a ich wpływ widać dopiero kilka dób później.

const IDS := ["h_investor", "h_planner", "h_corpo", "h_dispute"]

static func person(first: String, sur: String, wallet: String, fem: bool, poor := false) -> Dictionary:
	var g: Dictionary = G.mk_guest(wallet, {"first": first, "sur": sur, "fem": fem, "nat": "PL"})
	g.name = first + " " + sur
	if poor: g.look.cloth = Color("6b6b5a")
	return g

static func later(kind: String, delay: int, p: float = 1.0) -> void:
	if randf() < p: G.S.payoffs.append({"day": G.S.day + delay, "kind": kind})

static func fin(e: Dictionary, txt: String, sat: float, jol: int, kind: String = "", delay: int = 2, p: float = 1.0) -> void:
	later(kind, delay, p) if kind != "" else null
	G.end(e, {"txt": txt, "sat": sat, "jol": jol, "no_review": true})

static func sell(e: Dictionary, type: String, mul: float, nights: int) -> bool:
	var n: int = G.sell_rooms(type, 1, nights, U.r10(G.rack(type) * mul), e.g.name, e.g.wallet)
	if n == 0:
		G.no_room(e)
		return false
	return true

static func build(id: String) -> Dictionary:
	match id:
		"h_investor": return investor()
		"h_planner": return planner()
		"h_corpo": return corpo()
	return dispute()

static func investor() -> Dictionary:
	var g := person("Wiktor", "Lis", "budget", false, true)
	var e := G.new_enc("special", g)
	e.title = "Dziwny gość w płaszczu"
	e.hint = "Ubrany byle jak, ale zegarek ma za dobry. Pyta o rzeczy, o które zwykły gość nie pyta."
	e.say = "„Poproszę najtańszy pokój, ale najpierw chcę go zobaczyć. A, i kto właściwie jest właścicielem tego budynku? Nie, nie z ciekawości. Proszę nie pytać.”"
	e.issue = {"k": "none", "fraud": false}
	e.docs = func(): return [{"t": "paper", "title": "ZAPYTANIE", "rows": [["Oczekiwany pokój", "najtańszy", false], ["Pobyt", "2 noce", false], ["Pytania o właściciela", "3", false]]}]
	e.menu = func():
		return [
			{"label": "Pokaż pokój, odpowiadaj rzeczowo, pytania o właściciela uprzejmie omiń", "cls": "good", "cb": func():
				if sell(e, "STD", 0.9, 2): fin(e, "Obejrzał pokój, pokiwał głową i zapisał coś w telefonie. „Dobra obsługa. Odezwę się.” Nie powiedział, kim jest.", 8, 0, "invest", 3)},
			{"label": "Daj mu upgrade gratis, bo wygląda na kogoś ważnego", "cls": "", "cb": func():
				if sell(e, "SUP", 0.7, 2):
					G.S.today.freeUp += 1
					fin(e, "„Nie lubię prezentów. Kto coś daje za darmo, ten czegoś chce.” Zostaje, ale z miną człowieka, który ocenia.", 6.5, 0, "invest", 3, 0.35)},
			{"label": "Wyjaśnij, że pokój pokazujemy po zameldowaniu i płatności", "cls": "", "cb": func():
				if sell(e, "STD", 1.0, 2): fin(e, "Zapłacił bez słowa, ale pytania o właściciela przestały padać. Obserwuje lobby jeszcze chwilę.", 6.5, 0, "invest", 3, 0.2)},
			{"label": "Odmów: „nie pokazujemy pokoi przed płatnością”, a jego pytania zignoruj", "cls": "danger", "cb": func():
				fin(e, "Wyszedł bez słowa. Pewnie nic się nie stało. Pewnie.", 4, 0)},
		]
	return e

static func planner() -> Dictionary:
	var g := person("Karolina", "Brzoza", "rich", true)
	var e := G.new_enc("special", g)
	e.title = "Wymagająca organizatorka eventów"
	e.hint = "Telefon w jednej ręce, notatnik w drugiej. Zadaje pytania szybciej, niż da się odpowiedzieć."
	e.say = "„Dzień dobry, sprawdzam hotel dla klienta z Warszawy. Muszę zobaczyć trzy pokoje, sprawdzić ciszę w nocy, wiedzieć, ile kosztuje późny check-out, i czy kafelki w lobby są wszędzie takie zimne. Mam dziesięć minut.”"
	e.issue = {"k": "none", "fraud": false}
	e.flags.no_walkout = true
	e.menu = func():
		return [
			{"label": "Pokaż trzy pokoje cierpliwie (zajmie pół godziny)", "cls": "good", "cb": func():
				G.S.clock += 30
				e.pat -= 25
				fin(e, "Pokazałeś pokoje, odpowiedziałeś na wszystkie pytania i zdzierżyłeś uwagi o kafelkach. „Dobrze. Klient się odezwie.” Pół godziny zeszło, kolejka czeka.", 8, 0, "group", 2, 0.9)},
			{"label": "Zaproponuj late check-out i kawę na koszt hotelu", "cls": "", "cb": func():
				G.S.today.extra -= 40
				fin(e, "Kawa, late check-out i uśmiech. „Miło. Ale nadal chcę zobaczyć pokoje.” Ostatecznie obejrzała jeden.", 7, 0, "group", 2, 0.55)},
			{"label": "Przekaż ją Jolancie jako sprawę grupową", "cls": "", "cb": func():
				fin(e, "%s przejęła rozmowę z lekką ulgą, że ma coś wartego uwagi. Organizatorka wychodzi z umówionym spotkaniem." % G.nm("jol_short"), 7, 2, "group", 3, 0.5)},
			{"label": "„To nie jest targ. Pokoje po zameldowaniu.”", "cls": "danger", "cb": func():
				fin(e, "Zamknęła notatnik i wyszła. „Szkoda, że tak.” Pewnie nic z tego nie będzie.", 3, 0)},
		]
	return e

static func corpo() -> Dictionary:
	var g := person("Marcin", "Wolski", "mid", false)
	var e := G.new_enc("special", g)
	e.title = "Korpo: stawka firmowa 60% katalogu"
	e.hint = "Garnitur, laptop pod pachą, firmowa karta. Pyta o stawkę „korporacyjną, którą ma mieć rozpisaną w umowie”."
	e.say = "„Dobry wieczór, jedna noc, stawka firmowa z umowy ramowej. Wiem, że to niewiele, ale jestem z działu zakupów i lubię sprawdzać, jak traktują nas hotele, zanim podpiszemy umowę na cały rok.”"
	e.issue = {"k": "none", "fraud": false}
	e.docs = func(): return [{"t": "paper", "title": "STAWKA FIRMOWA", "rows": [["Cena katalogowa Standard", U.zl(G.rack("STD")), false], ["Stawka firmowa", U.zl(U.r10(G.rack("STD") * 0.6)), false], ["Płatność", "faktura – firma", false]]}]
	e.menu = func():
		return [
			{"label": "Przyjmij po stawce firmowej, miło i sprawnie", "cls": "good", "cb": func():
				if sell(e, "STD", 0.6, 1):
					G.S.today.deepDisc += 1
					fin(e, "Zameldowałeś go sprawnie po cenie firmowej. %s się skrzywi, ale gość kiwnął głową z uznaniem. „Ciekawe, jak się u was śpi.”" % G.nm("jol_short"), 8, -1, "team", 2, 0.9)},
			{"label": "Spróbuj dosprzedać śniadanie i upgrade", "cls": "", "cb": func():
				if sell(e, "STD", 0.6, 1):
					fin(e, "„Firma tego nie pokrywa.” Zameldowany, ale z miną człowieka, który liczy punkty. Jolanta nic nie powie, bo wszystko jest w porządku.", 6.5, 0, "team", 2, 0.4)},
			{"label": "Odmów: „za tanio dla naszego hotelu”", "cls": "danger", "cb": func():
				fin(e, "Wyszedł z tą samą grzeczną miną. Jolanta podobno ucieszyła się z ceny. Nie wie jeszcze, że to był dział zakupów.", 4, 1)},
		]
	return e

static func dispute() -> Dictionary:
	var cands: Array = G.S.rooms.filter(func(r): return r.occ != null and not r.occ.ghost and not r.occ.corp and r.occ.nightsLeft > 0 and r.occ.g.flag != "")
	if cands.size() < 2: return Chars.wiola()
	cands.shuffle()
	var ra: Dictionary = cands[0]
	var rb: Dictionary = cands[1]
	var g: Dictionary = ra.occ.g
	var gb: Dictionary = rb.occ.g
	var ta: String = ("pani " if g.get("fem", false) else "pan ") + g.sur
	var tb: String = ("pani " if gb.get("fem", false) else "pan ") + gb.sur
	var aa: String = ("panią " if g.get("fem", false) else "pana ") + g.sur
	var ab: String = ("panią " if gb.get("fem", false) else "pana ") + gb.sur
	var e := G.new_enc("special", g)
	e.title = "Spór sąsiadów: pokoje %s i %s" % [ra.id, rb.id]
	e.hint = "Dwie skargi, dwie wersje. Trudno powiedzieć, kto ma rację."
	e.say = "„%s z pokoju %s hałasuje po nocach i trzaska drzwiami! A %s twierdzi, że to ja jestem pijany i krzyczę. Proszę coś z tym zrobić!” (%s stoi dwa kroki dalej i kręci głową.)" % ["Sąsiadka" if gb.get("fem", false) else "Sąsiad", rb.id, "ona" if gb.get("fem", false) else "on", tb.capitalize()]
	e.issue = {"k": "none", "fraud": false}
	e.flags.no_walkout = true
	var a_noisy: bool = randf() < 0.5          # czy to pan Zbigniew jest hałaśliwy
	var agency_a: bool = (not a_noisy) if randf() < 0.7 else a_noisy   # kto jest właścicielem biura podróży
	e.flags.hint_given = false
	var side := func(takes_a: bool):
		var right_a: bool = not a_noisy
		var correct: bool = takes_a == right_a
		var agency_won: bool = (agency_a == takes_a)
		if correct:
			if agency_won:
				fin(e, "Dobrze to rozstrzygnąłeś. Wygrany(-a) wyszedł(-ła) z wizytówką: „Prowadzę biuro podróży. Będę pamiętać.”", 8, 1, "agency", 2, 0.9)
			else:
				fin(e, "Dobrze rozstrzygnąłeś: hałaśliwy dostał ostrzeżenie. Obaj mniej więcej usatysfakcjonowani.", 7.5, 1)
		else:
			G.review({"g": e.g}, 2.0, ["fair"])
			if agency_won:
				fin(e, "Zła strona: poszkodowany jest wściekły. Wyszedł z recenzją 2/10 i uwagą, że recepcja „nie ogarnia”. Właściciel biura podróży stojący obok wszystko zapamiętał.", 3, -3)
			else:
				fin(e, "Zła strona. Poszkodowany wystawia kiepską opinię. Nic więcej się nie stało.", 3.5, -2)
	e.menu = func():
		return [
			{"label": "Zapytaj portiera i sprawdź nagranie z korytarza", "cls": "", "cb": func():
				e.pat -= 8
				var ok := randf() < 0.65
				var noisy_is_a: bool = a_noisy if ok else not a_noisy
				e.flags.hint_given = true
				G.say("Portier: „Z tego, co słyszałem, to %s. Ale w nocy nie byłem pewien.”" % (ta if noisy_is_a else tb))},
			{"label": "Przenieś %s do innego pokoju, a %s zostaw w ciszy" % [ab, aa], "cls": "", "cb": func(): side.call(true)},
			{"label": "Przenieś %s i uciszyj %s piętro" % [aa, "jej" if g.get("fem", false) else "jego"], "cls": "", "cb": func(): side.call(false)},
			{"label": "Obojgu po voucherze na śniadanie, bez rozstrzygania", "cls": "", "cb": func():
				G.S.today.extra -= 158
				fin(e, "Wręczyłeś obojgu vouchery. Spór wygasł, ale nikt nie czuje się wysłuchany. Bez wielkich opinii.", 6, 0, "agency", 3, 0.1)},
		]
	return e

# ---- skutki po kilku dobach ----
static func run_payoffs() -> void:
	var s: Dictionary = G.S
	s.pay_lines = []
	var keep: Array = []
	for p in s.payoffs:
		if p.day > s.day:
			keep.append(p)
			continue
		match p.kind:
			"invest":
				s.invest += 1
				s.jol = clampf(s.jol + 6.0, -20, 100)
				s.rel.fil = clampi(s.rel.fil + 2, -10, 10)
				s.fault_debt = 0
				s.pay_lines.append("Wiktor Lis (ten dziwny gość w płaszczu) to inwestor. Rozmawiał z %s: będą pieniądze na remont lobby i instalacji. Mniej usterek, +6 pkt u Jolanty, +2 u prezesa." % G.nm("fil"))
			"group": group("Karolina Brzoza (organizatorka)", "STD", 5, 3, 1.0, "rich")
			"team": group("dział zakupów (Marcin Wolski), zespół", "STD", 3, 4, 0.8, "mid", true)
			"agency": group("biuro podróży (z Twojej decyzji o sąsiadach)", "SUP", 4, 2, 1.0, "rich")
	s.payoffs = keep

static func group(label: String, type: String, n: int, nights: int, rate_mul: float, wallet: String, corp := false) -> void:
	var s: Dictionary = G.S
	var added := 0
	for i in n:
		var d: int = s.day + 1
		if G.can_add(d, type, nights, 0):
			var r: Dictionary = G.add_booking(d, type, nights, {"biz": true, "channel": "Firma", "pay": "invoice", "wallet": wallet, "corp": corp, "tier": -1, "tier_shown": false})
			r.rate = U.r10(D.TYPES[type].base * G.day_mul(d) * rate_mul)
			added += 1
	if added > 0:
		s.groups_won += 1
		s.jol = clampf(s.jol + 2.0, -20, 100)
		s.pay_lines.append("Dobra obsługa się opłaciła: %s przysłał(a) %d rezerwacji od jutra (%d n.)." % [label, added, nights])
	else:
		s.pay_lines.append("%s chciał(a) przysłać grupę, ale od jutra nie mamy dla nich pokoi." % label)
