class_name Stay
# Zameldowania (z księgi rezerwacji), walk-iny, no-show, grupy, wymeldowania.

const EXPL := {
	"none": "„Tak, oczywiście, wszystko się zgadza.”",
	"expired_alt": "„Ojej, serio? Zapomniałem wymienić. Mam jeszcze prawo jazdy w portfelu.”",
	"expired": "„Przepraszam, nie mam przy sobie innego dokumentu. Ale to naprawdę ja!”",
	"namemis_f": "„Eee… kolega rezerwował. Znaczy… rezerwował w jego imieniu. Nieważne, jaka różnica?” (gość się poci)",
	"namemis": "„Rezerwował mąż/żona, jestem wpisany jako osoba towarzysząca.”",
	"photo": "„Zdjęcie? No… zrobiłem się trochę starszy. Co to za przesłuchanie?” (unika wzroku)",
	"underage": "„Mam prawie 18 lat, ale rodzice wiedzą! Zapłacili kartą, są w pracy.”",
	"forged": "„Dokument jest jak najbardziej prawdziwy! Wydali mi go w… urzędzie. Tym… ważnym.” (gość się poci)",
	"nodoc_alt": "„Dowód został w drugiej torbie, ale mam przy sobie prawo jazdy.”",
	"nodoc": "„Zostawiłem wszystko w taksówce, ale przecież widać, że to ja. Mam rezerwację!”",
	"photo_missing_alt": "„Zdjęcie się starło, taki stary dokument. Mam jeszcze prawo jazdy.”",
	"photo_missing": "„Zdjęcie się odkleiło w kieszeni. Nie mam innego dokumentu.”",
	"fakecard": "„Karta? Pewnie bank ją zablokował, to się zdarza. Spróbujmy jeszcze raz.”",
	"typo": "„A, literówka w rezerwacji. Booking.com tak robi, proszę sprawdzić poprzednie pobyty.”",
	"typo_f": "„To… eee… pisownia. Znaczy ja tak się zapisuję w różnych krajach.” (gość się poci)",
}

static func typo_of(name: String) -> String:
	var parts: PackedStringArray = name.split(" ")
	var sn: String = parts[parts.size() - 1]
	if sn.length() < 4: return name + "e"
	var i := U.ri(1, sn.length() - 3)
	var out: String
	if randf() < 0.5: out = sn.substr(0, i) + sn[i + 1] + sn[i] + sn.substr(i + 2)
	else: out = sn.substr(0, i) + sn.substr(i + 1)
	if out == sn: out = sn + "a"
	parts[parts.size() - 1] = out
	return " ".join(parts)

static func pick_issue(safe := false) -> String:
	if safe:
		if randf() >= 0.35: return "none"
		return U.pick(["expired", "expired", "nodoc", "photo_missing", "typo", "typo", "underage"])
	if randf() >= 0.4: return "none"
	return U.pick(["expired", "expired", "nodoc", "nodoc", "photo_missing", "typo", "typo", "namemis", "photo", "photo", "underage", "forged"])

static func build_checkin(it: Dictionary) -> Dictionary:
	var res: Dictionary = it.res
	var kept: Dictionary = it.get("kept", {})   # gość wraca po bagaż: to ta sama osoba z tymi samymi dokumentami
	var g: Dictionary = kept.g if kept.has("g") else G.mk_guest(res.wallet, {"nat": res.nat, "fem": res.fem, "first": res.first, "sur": res.sur, "eth": res.get("eth", "")})
	var e := G.new_enc("checkin", g)
	e.res = res
	e.sat = 8.0
	e.type = res.type
	e.nights = res.nights
	e.price = res.rate
	e.lux = res.lux
	e.early = res.arr_t < 900 and not it.get("early_done", false)
	e.tier = res.tier
	e.tier_known = res.tier >= 0 and res.tier_shown
	e.biz = res.biz
	var rg = G.reg_of(res.regular) if res.regular >= 0 else null
	# stały gość lub członek programu IHG prawie nigdy nie jest oszustem
	if kept.is_empty() and (rg != null or res.tier >= 0) and randf() < 0.99:
		e.safe = true
		res.fake = false
	if rg != null:
		e.reg = rg
		g.look = rg.look
		if kept.is_empty(): g.id.look = rg.look
	e.title = "Zameldowanie · rezerwacja " + res.code
	e.hint = U.pick(D.HINTS[res.wallet])
	if rg != null: e.hint = "Znajoma twarz: to już %d. pobyt. %s" % [rg.visits + 1, e.hint]
	if res.get("stored", false): e.sat -= 0.2
	if res.get("grudge", false): e.sat -= 2.0
	if not kept.is_empty():
		for k in kept: e[k] = kept[k]
		e.chat_done = true
	elif res.get("fake", false):
		apply_issue(e, "none")
		e.issue = {"k": "fakecard", "fraud": true}
		g.card_bad = true
	elif res.corp:
		Looks.suit(g.look)
		apply_issue(e, "none")
	else:
		apply_issue(e, pick_issue(e.get("safe", false)))
	e.say = Talk.checkin(g, res, e.early, rg != null)
	if res.get("stored", false): e.say = "„Dzień dobry, wróciłem po bagaż i pokój, tak jak się umawialiśmy.”" if not res.get("grudge", false) else "„Wróciłem, jak kazał pan. Mam nadzieję, że tym razem pokój jest gotowy, skoro rano obiecywano mi coś innego.”"
	if res.get("jet2", false): e.say = "„Hiya! Jesteśmy z Jet2Holidays, rezerwacja na %s. Zameldujecie nas, kochani?”" % res.name
	if res.corp: e.say = "„Good evening! Jesteśmy zespołem z Pune, %s, faktura na firmę. Thank you very much.”" % Talk.nights_txt(res.nights)
	if e.tier >= 2 and e.tier_known and randf() < 0.5: e.say += " (pokazuje aplikację IHG na telefonie)"
	if e.lux: e.hint += " Dwie duże walizki i torba podróżna."
	if e.tier >= 2:
		e.decay *= {2: 1.1, 3: 1.3, 4: 1.5}[e.tier]
		if e.tier_known and e.tier >= 3: e.hint += " Członek %s spodziewa się szybkiej obsługi." % D.TIERS[e.tier]
	if kept.is_empty(): make_chatty(e)
	setup(e)
	return e

# Co zostaje po oddaniu bagażu do przechowalni: gość, dokumenty, zadane pytania i pobrane płatności. Reszta (cierpliwość, pokój, wczesny check-in) zaczyna się od nowa.
const KEEP := ["g", "issue", "no_id", "safe", "explained", "alt_shown", "alt_exp", "tier", "tier_known", "asked_tier", "recog", "amen", "amen_cost", "joined", "signup_tried", "signup_n", "signup_up", "late_deal",
	"asked_inv", "greeted", "asked_tour", "tour_yes", "asked_up", "upsold", "type", "price", "asked_bf", "breakfast", "paid", "trust", "tags"]

static func keep_of(e: Dictionary) -> Dictionary:
	var k := {}
	for f in KEEP:
		if e.has(f): k[f] = e[f]
	return k

# ---- gadatliwy gość: chce rekomendacji, a Ty możesz pogadać, zbyć albo oddelegować ----
static func make_chatty(e: Dictionary) -> void:
	if e.get("res") != null and (e.res.corp or e.res.get("jet2", false)): return
	if randf() < 0.22:
		e.chatty = true
		e.porter_away = randf() < 0.3
		e.say += Talk.chatty(e.g)

static func waiting_now() -> bool:
	var S: Dictionary = G.S
	if S.visitor != null: return true
	return S.qi < S.queue.size() and S.queue[S.qi].t <= S.clock + 3

static func chat_menu(e: Dictionary) -> Array:
	var m: Array = []
	var wait := waiting_now()
	m.append({"label": "Pogadaj z gościem o okolicy (ok. 6 min)%s" % (" · ktoś czeka przy ladzie" if wait else ""), "cls": "", "cb": func():
		e.chat_done = true
		e.pat -= 6
		G.S.clock += 6
		e.sat += 0.8
		e.tags.append("chat")
		if wait:
			G.S["wait_pen"] = int(G.S.get("wait_pen", 0)) + 1
			G.say("Polecasz pierogarnię na Kazimierzu i spacer wzdłuż Wisły. Gość zachwycony, ale kolejny gość przy ladzie coraz głośniej wzdycha.")
		else:
			G.say("Polecasz kilka miejsc i opowiadasz o Kazimierzu. Gość rozpromieniony: „Wreszcie ktoś lokalny!”")})
	m.append({"label": "Zbądź uprzejmie i wróć do formalności", "cls": "", "cb": func():
		e.chat_done = true
		e.pat -= 2
		if wait:
			e.sat -= 0.7
			G.say("„Rozumiem, kolejka. Dziękuję.” (gość zawiedziony; ktoś czeka, więc to usprawiedliwione, ale w opinii może wyjść, że recepcja była mało przyjazna)")
		else:
			e.sat -= 1.3
			G.say("„Aha… no dobrze.” (nikt nie czeka, a Ty go zbyłeś; to niezbyt uprzejme)")
		if randf() < (0.4 if wait else 0.8): e.tags.append("unfriendly")})
	if e.get("porter_away", false) or G.porter_busy():
		m.append({"label": "Oddeleguj zameldowanie portierowi (portiera nie ma: jest w pokoju na zleceniu)", "cls": "", "cb": func():
			e.pat -= 3
			G.say("Portiera nie ma przy recepcji, jest na zleceniu na piętrze. Musisz zdecydować sam: pogadać albo zbyć gościa.")})
	else:
		m.append({"label": "Oddeleguj zameldowanie portierowi (%s), a sam pogadaj z gościem" % D.PORTERS[G.S.porter].n, "cls": "", "cb": func():
			e.chat_done = true
			e.sat += 0.8
			e.tags.append("chat")
			G.S.clock += 5
			G.send_porter(15)
			if not Romance.porter_handle(e):
				G.say("Portier rozkłada ręce: nie ma gotowego pokoju dla tego gościa. Dokończ sam.")})
	return m

static func menu_chat_hook(e: Dictionary) -> Array:
	if e.get("chatty", false) and not e.get("chat_done", false) and e.kind in ["checkin", "walkin"]:
		return chat_menu(e)
	return []

static func walkin_from(old: Dictionary, price: int) -> Dictionary:
	if old.get("nk", "") == "wawel": Hotels.rel_add("wawel", -1)
	var e := G.new_enc("walkin", old.g)
	e.type = old.type
	e.nights = old.nights
	e.lux = old.lux
	e.title = "Przeniesiony z innego hotelu"
	e.hint = old.hint
	e.sat = 7.5
	e.price = price
	e.W = price
	e.deal = true
	e.nego = null
	e.tier = -1
	e.tier_known = false
	e.transfer = true
	e.biz = false
	apply_issue(e, "none")
	if old.get("nk", "") == "fake":
		e.transfer = false   # to nie jest gość odebrany konkurencji, tylko oszust
		e.issue = {"k": "fakecard", "fraud": true}
		e.g.card_bad = true
	e.say = "„No dobrze, skoro cena jest taka, zostaję u Państwa.”"
	setup(e)
	return e

static func build_walkin(it: Dictionary = {}) -> Dictionary:
	if it.has("from"):   # gość przyjęty przez telefon od innego hotelu: imię, pokój i cena są już ustalone
		var fe := walkin_from(it.from, it.from.price)
		fe.transfer = false   # punkty za przyjęcie padły już przy telefonie
		fe.say = "„Dzień dobry, %s. Przysłała mnie recepcja %s, podobno mają tu Państwo dla mnie pokój za %s za noc.”" % [it.from.g.name, it.from.hotel, U.zl(it.from.price)]
		return fe
	var wallet: String = G.pick_wallet()
	var g := G.mk_guest(wallet)
	var want: Array = []
	match wallet:
		"budget": want = ["QUE", "QUE", "STD", "STD", "SUP"]
		"mid": want = ["QUE", "STD", "STD", "SUP", "SUP", "PRM"]
		_: want = ["SUP", "PRM", "PRM", "APT", "APT"]
	var type: String = U.pick(want)
	if it.has("type"): type = it.type
	var e := G.new_enc("walkin", g)
	e.sat = 7.5
	e.biz = randf() < D.BIZ[(G.S.day - 1) % 7] and wallet == "mid"
	e.type = type
	e.nights = U.ri(1, 3)
	e.lux = randf() < 0.25
	e.title = "Walk-in · bez rezerwacji"
	e.hint = U.pick(D.HINTS[wallet])
	var f := U.rnd(0.8, 0.95) if wallet == "budget" else (U.rnd(0.95, 1.12) if wallet == "mid" else U.rnd(1.15, 1.5))
	var sm: float = G.walkin_mul()
	e.scarcity = sm
	e.W = U.r10(G.rack(type) * f * sm * (1.0 + (G.rating() - 8.6) * 0.04) * it.get("prem", 1.0))
	e.open = U.r10(e.W * 0.8)
	e.deal = false
	nego_init(e, type)
	# styl targowania: „quit” (od razu dziękuje, jeśli cena choć trochę ponad jego), „booking” (zna cenę z Bookingu), „easy” (bierze, co dostanie)
	var w8: Array = {"budget": [0.35, 0.4, 0.25], "mid": [0.12, 0.5, 0.38], "rich": [0.05, 0.2, 0.75]}[wallet]
	var rs := randf()
	e.nstyle = "quit" if rs < w8[0] else ("booking" if rs < w8[0] + w8[1] else "easy")
	if e.nstyle == "quit":
		e.W = U.r10(G.rack(type) * U.rnd(0.6, 0.82))
		e.open = U.r10(e.W * 0.8)
		e.nego.pat = 1
		e.hint += " Zerka na cennik z miną kogoś, kto liczy każdą złotówkę."
	e.anchor = U.r10(e.W * U.rnd(0.9, 1.0))
	e.tier = -1
	e.tier_known = false
	if randf() < 0.3:
		e.tier = U.pick([0, 0, 1, 1, 2, 3, 4])
		e.tier_known = randf() < 0.25
	apply_issue(e, "none" if randf() > 0.14 else U.pick(["expired", "underage", "forged", "nodoc", "photo_missing"]))
	e.say = Talk.walkin(g, D.TYPES[type].n, e.nights)
	if e.nstyle == "booking": e.say += " „Na Bookingu widziałem%s taki pokój za %s za noc.”" % ["am" if g.fem else "", U.zl(e.anchor)]
	setup(e)
	return e

static func nego_init(e: Dictionary, type: String) -> void:
	var sk: int = G.S.nego_skill
	e.W = U.r10(e.W * (1.0 + 0.015 * mini(sk, 8)))
	e.open = U.r10(e.W * 0.8)
	var mx := 3 + (1 if sk >= 3 else 0) + (1 if sk >= 6 else 0)
	e.nego = {"lo": U.r10(G.rack(type) * 0.5), "hi": U.r10(G.rack(type) * 2.1), "value": G.rack(type), "counter": 0, "pat": mx, "max": mx}

static func apply_issue(e: Dictionary, k: String) -> void:
	var g: Dictionary = e.g
	e.issue = {"k": k, "fraud": false}
	var t: int = G.today_u()
	match k:
		"expired":
			g.id.exp = t - U.ri(5, 400) * 86400
			g.alt = randf() < 0.7
		"nodoc":
			g.alt = randf() < 0.5
			e.no_id = true
		"photo_missing":
			g.alt = randf() < 0.5
		"typo":
			if e.get("res") != null:
				e.res.name = typo_of(e.res.name)
				if randf() < 0.2 and not e.get("safe", false):
					e.issue.fraud = true
					g.card_bad = randf() < 0.6
					g.nervous = true
			else:
				e.issue.k = "none"
		"namemis":
			if e.get("res") == null:
				e.issue.k = "none"
			elif randf() < 0.55:
				var o := G.mk_guest(g.wallet)
				e.res.name = o.name
				e.issue.fraud = true
				g.card_bad = randf() < 0.75
				g.nervous = true
			else:
				var N: Dictionary = D.NATS[g.nat]
				e.res.name = Nations.first_of(U.pick(N.m if g.fem else N.f))[0] + " " + g.sur + " (+1)"
		"photo":
			g.id.look = G.make_look(g.wallet, not g.fem, g.age, g.nat)
			e.issue.fraud = true
			g.nervous = true
		"underage":
			g.id.dob = t - int(U.ri(14, 17) * 365.25 * 86400)
		"forged":
			g.id.issue = g.id.dob - U.ri(200, 900) * 86400
			e.issue.fraud = true
			g.nervous = true

static func explain_text(e: Dictionary) -> String:
	var k: String = e.issue.k
	if k in ["expired", "nodoc", "photo_missing"]: return EXPL[k + "_alt"] if e.g.alt else EXPL[k]
	if k == "namemis": return EXPL.namemis_f if e.issue.fraud else EXPL.namemis
	if k == "typo": return EXPL.typo_f if e.issue.fraud else EXPL.typo
	return EXPL[k]

static func needs_alt(e: Dictionary) -> bool:
	return e.issue.k in ["expired", "nodoc", "photo_missing"]

static func alt_ok(e: Dictionary) -> bool:
	return e.get("alt_shown", false) and e.g.alt

# data ważności prawa jazdy losowana raz na spotkanie, żeby nie zmieniała się przy odświeżeniu
static func _alt_exp(e: Dictionary) -> int:
	if not e.has("alt_exp"): e["alt_exp"] = G.today_u() + U.ri(400, 3000) * 86400
	return int(e["alt_exp"])

static func docs(e: Dictionary) -> Array:
	var a: Array = []
	if not (e.get("no_id", false) and e.kind == "group") and e.issue.k != "nodoc":
		a.append({"t": "id", "g": e.g, "nophoto": e.issue.k == "photo_missing"})
	elif e.kind != "group":
		a.append({"t": "paper", "title": "DOKUMENT TOŻSAMOŚCI", "rows": [["Okazano", "BRAK DOKUMENTU", false]]})
	if e.get("alt_shown", false) and e.g.alt:
		a.append({"t": "paper", "title": "PRAWO JAZDY (drugi dokument)", "rows": [["Nazwisko", e.g.name, false], ["Ważne do", U.fd(_alt_exp(e)), false]]})
	if e.get("res") != null: a.append({"t": "res", "r": e.res, "show_tier": e.get("tier_known", false)})
	if e.kind == "walkin":
		a.append({"t": "paper", "title": "WALK-IN – BRAK REZERWACJI", "rows": [["Oczekiwany pokój", D.TYPES[e.type].n, false], ["Pobyt", "%d n." % e.nights, false], ["Cena katalogowa", U.zl(G.rack(e.type)), false],
			["Wolnych czystych tej kat.", str(G.free_rooms(e.type).size()), false], ["Wolnych po rezerwacjach (razem)", str(G.spare_total()), false]]})
	return a

static func setup(e: Dictionary) -> void:
	e.docs = func(): return docs(e)
	e.menu = func(): return menu(e)

static func due_amt(e: Dictionary) -> int:
	if e.get("res") != null:
		if e.res.pay == "invoice": return 0
		if e.res.pay == "prepaid" or e.res.pay == "vcc": return 200
	return int(e.price) + 200

static func no_room_for(e: Dictionary) -> bool:
	if not G.free_rooms().is_empty(): return false
	for r in G.S.rooms:
		if G.is_dirty(r) and r.ready - G.S.clock <= 90: return false
	return true

static func menu(e: Dictionary) -> Array:
	if e.pay != null: return G.pay_menu(e)
	if e.kind == "noshow": return noshow_menu(e)
	var m: Array = menu_chat_hook(e)
	if e.kind == "checkin" or e.kind == "walkin":
		m.append({"label": "Dokładnie sprawdź dokumenty i poproś o wyjaśnienia (ok. 3 min)", "cls": "", "cb": func():
			e.pat -= 5
			G.S.clock += 3
			e.explained = true
			if e.issue.k == "none":
				e.sat -= 0.3
				G.say("„Wszystko się zgadza, prawda? Czemu mnie Pan tak sprawdza?” (dokumenty w porządku: strata czasu i lekkie zdziwienie gościa)")
			else:
				G.say(explain_text(e))})
	if needs_alt(e) and e.get("explained", false) and not e.get("alt_shown", false):
		m.append({"label": "Poproś o drugi dokument", "cls": "", "cb": func():
			e.pat -= 4
			G.S.clock += 2
			e.alt_shown = true
			G.say("Gość podaje prawo jazdy. Dane się zgadzają." if e.g.alt else "„Nie mam nic innego.”")})
	if e.kind == "group":
		if e.deal: m.append({"label": "Zatwierdź kontrakt grupowy", "cls": "good", "cb": func(): close_group(e)})
		else: m.append({"label": "Zakończ rozmowę bez kontraktu", "cls": "danger", "cb": func():
			G.end(e, {"txt": "Zakończyłeś negocjacje. Agata wzięła wizytówkę i poszła do konkurencji.", "sat": 5, "jol": 0, "no_review": true})})
		return m
	if e.kind == "walkin" and not e.deal:
		m.append({"label": "Odmów (brak pokoju lub ceny) – grzecznie", "cls": "", "cb": func():
			G.end(e, {"txt": "Gość wyszedł. To normalne: nie każdy walk-in musi kupić. Jolanta nie liczy tego jako Twojej porażki.", "sat": 5, "jol": 0, "no_review": true})})
		return m
	if e.kind in ["checkin", "walkin"]:
		var tq: String = ""
		if e.get("asked_tier", false): tq = " – " + ("jest w programie" if e.tier >= 0 else "nie jest w programie")
		m.append({"label": "Zapytaj o członkostwo IHG One Rewards" + tq, "cls": "", "dis": e.get("asked_tier", false), "cb": func():
			e.pat -= 3
			e.asked_tier = true
			if e.tier >= 0 and e.get("tier_known", false):
				# status jest w rezerwacji, a recepcjonista pyta jak o coś nieznanego
				e.sat -= 0.7
				e.pat -= 7
				G.say("„Przecież mam to w rezerwacji, proszę spojrzeć! %s. Czy Pan w ogóle czyta rezerwacje?” (gość zirytowany: zamiast rozpoznać status, pytasz o oczywistość)" % D.TIERS[e.tier])
			elif e.tier >= 0:
				e.tier_known = true
				G.say("„Tak, jestem w programie: %s.” (numer członkowski podany, dopisano do rezerwacji)" % D.TIERS[e.tier])
			else:
				G.say("„Nie, nie jestem w programie. Chętnie bym się zapisał, ale… co ja z tego będę miał? Tylko maile z reklamami?”")})
	if e.kind == "checkin" and e.get("res") != null and e.res.pay != "invoice":
		m.append({"label": "Zapytaj, czy potrzebna będzie faktura" + (" ✓" if e.get("asked_inv", false) else ""), "cls": "", "dis": e.get("asked_inv", false), "cb": func():
			e.pat -= 3
			e.asked_inv = true
			if e.res.get("inv", false):
				if e.res.get("inv_note", false):
					e.sat -= 0.4
					G.say("„Przecież mam to w rezerwacji w uwagach. Dane do faktury na firmę.” (zanotowane, ale gość lekko zirytowany pytaniem o oczywistość)")
				else:
					G.say("„Tak, poproszę na firmę. NIP zaraz podam.” (dane zapisane, przy wymeldowaniu wystawisz fakturę, a nie paragon)")
			else:
				G.say("„Nie, dziękuję, paragon wystarczy.” (zapytałeś, żeby mieć pewność)")})
	if e.has("reg"):
		m.append({"label": "Przywitaj jak stałego gościa (po nazwisku)" + (" ✓" if e.get("greeted", false) else ""), "cls": "", "dis": e.get("greeted", false), "cb": func():
			e.pat -= 2
			e.greeted = true
			G.say("„Pamięta Pan! Miło, że ktoś tu jeszcze pamięta gości.” (stały gość doceniony)")})
	if e.get("asked_tier", false) and e.tier < 0 and e.kind in ["checkin", "walkin"] and not e.get("joined", false):
		m.append({"label": "Zaproponuj zapis do IHG One Rewards (%s to lubi)%s" % [G.nm("boz"), st(e.get("signup_tried", false), e.get("joined", false))], "cls": "", "dis": e.get("signup_tried", false), "cb": func(): signup(e, "plain")})
		# zachęty zależą od sytuacji: upgrade, wcześniejszy pokój albo późne wymeldowanie
		var tries: int = int(e.get("signup_n", 0))
		if tries < 2:
			if not e.get("signup_up", false) and next_type(e.type) != "" and not G.free_rooms(next_type(e.type)).is_empty() and not e.get("upsold", false):
				m.append({"label": "Zapis do klubu z upgrade'em gratis (dla Jolanty bez znaczenia)", "cls": "", "cb": func(): signup(e, "up")})
			if e.get("early", false) and e.get("room") == null and not e.get("early_fee", false):
				m.append({"label": "Zapis do klubu z wczesnym check-inem", "cls": "", "cb": func(): signup(e, "early")})
			if e.kind == "checkin" and e.get("res") != null and not e.res.get("corp", false) and not e.get("late_deal", false):
				m.append({"label": "Zapis do klubu z późnym wymeldowaniem (do 14:00)", "cls": "", "cb": func(): signup(e, "late")})
	if e.get("tier", -1) >= 0 and e.get("tier_known", false):
		if true:
			m.append({"label": "Rozpoznaj status IHG (%s) i podziękuj%s" % [D.TIERS[e.tier], " ✓" if e.get("recog", false) else ""], "cls": "", "dis": e.get("recog", false), "cb": func():
				e.pat -= 3
				e.recog = true
				G.say("„Och, miło, że to zauważono. Cenię to.” (status %s doceniony)" % D.TIERS[e.tier] if e.tier >= 1 else "„Dziękuję, bardzo miło.”")})
		if e.tier >= 3:
			m.append({"label": "Zapytaj o welcome amenity%s" % (" – " + str(e.amen) if e.has("amen") else ""), "cls": "", "dis": e.has("amen"), "cb": func():
				e.pat -= 3
				var l: Array = D.AMEN + D.AMEN_D if e.tier >= 4 else D.AMEN
				var a: Array = U.pick(l)
				e.amen = a[0]
				e.amen_cost = a[1]
				G.say("„Jako %s mogę wybrać powitalny upominek? Poproszę: %s.” (pokrywa program IHG, nie obciąża wyniku)" % [D.TIERS[e.tier], a[0]])})
	if e.get("early", false) and e.get("room") == null:
		if true:
			m.append({"label": "Wczesny check-in za dopłatą 100 zł%s" % st(e.get("early_fee_asked", false), e.get("early_fee", false)), "cls": "", "dis": e.get("early_fee_asked", false) and e.get("early_deal", "") != "signup", "cb": func():
				if e.get("early_deal", "") == "signup":
					e.early_fee_asked = true
					e.pat -= 12
					e.sat -= 1.8
					e.tags.append("rude")
					G.say("„Chwileczkę! Zapisałem się do klubu właśnie za wczesny check-in, a teraz chce pan ode mnie 100 zł? O co tu w ogóle chodzi?!” (gość się burzy, żadnej dopłaty)")
					return
				e.early_fee_asked = true
				e.pat -= 4
				var p: float = {"budget": 0.2, "mid": 0.5, "rich": 0.7}[e.g.wallet]
				if e.get("tier", -1) >= 2: p -= 0.3
				if randf() < p:
					e.early_fee = true
					G.say("„Dobrze, 100 zł za wcześniejszy pokój. Rozsądnie.” (+100 zł, o ile pokój będzie czysty)")
				else:
					e.sat -= 0.4
					G.say("„Dopłata? Ja w IHG zawsze miałem wcześniejszy check-in w cenie.”" if e.get("tier", -1) >= 1 else "„Dopłata? Nie, dziękuję.”")})
		m.append({"label": "Poproś %s o szybsze przygotowanie pokoju" % G.nm("wio_acc"), "cls": "", "cb": func(): call_wiola(e)})
		m.append({"label": "Przechowaj bagaż, poproś o powrót o 15:00", "cls": "", "cb": func():
			if e.get("early_fee", false) or e.get("early_deal", "") == "signup":
				# obiecany wcześniejszy pokój, a gość ma iść na kawę: awantura
				e.sat -= 2.5
				e.pat -= 15
				if not e.res.get("nonref", false) and randf() < 0.1:
					e.res.status = "lost"
					G.end(e, {"txt": "Gość: „Płacę (zapisuję się) za wcześniejszy pokój, a Pan odsyła mnie z bagażem na miasto?!” Zabrał walizki, zrezygnował z rezerwacji i obiecał napisać, co o tym myśli. Opinia w drodze.", "sat": 1.5, "jol": -3, "tags": ["upgrade", "rude"], "err": true})
					return
				e.res.grudge = true
				G.say("„Dobrze, pójdę, ale jestem zdumiony. Wrócę o 15:00 i proszę, żeby pokój był gotowy.” (gość ma żal, wraca z pretensją)")
			e.res.stored = true
			G.end(e, {"txt": "Bagaż trafił do przechowalni, gość pójdzie na kawę i wróci o 15:00. Pokój będzie czekał.", "sat": 6.5, "jol": 0, "no_review": true, "requeue": e.res, "kept": keep_of(e)})})
	if e.kind in ["checkin", "walkin"]:
		m.append({"label": "Zaproponuj wycieczkę lub transfer (prowizja dla Ciebie)%s" % st(e.get("asked_tour", false), e.get("tour_yes", false)), "cls": "", "dis": e.get("asked_tour", false), "cb": func(): offer_tour(e)})
	m.append({"label": ("Pokój: %s (zmień)" % e.room.id) if e.get("room") != null else "Wybierz pokój", "cls": "", "cb": func(): pick_room(e)})
	m.append({"label": "Zaproponuj pokój wyższej kategorii%s" % st(e.get("asked_up", false), e.get("upsold", false)), "cls": "", "dis": e.get("asked_up", false), "cb": func(): upsell_room(e)})
	if e.kind == "walkin" and e.nego != null and not e.get("deal", false):
		m.append({"label": "Zaproponuj śniadanie w cenie pokoju (BB)%s" % (" ✓" if e.get("bf_incl", false) else ""), "cls": "", "dis": e.get("bf_incl", false), "cb": func(): offer_bb(e)})
	if not (e.get("res") != null and e.res.get("board", "RO") == "BB") and not e.get("bf_incl", false):   # przy BB śniadanie jest w cenie, nie ma czego sprzedawać
		m.append({"label": "Zaproponuj śniadania%s" % st(e.get("asked_bf", false), int(e.get("breakfast", 0)) > 0), "cls": "", "dis": e.get("asked_bf", false), "cb": func(): upsell_bf(e)})
	var due := due_amt(e)
	if due > 0 and not e.get("paid", false):
		m.append({"label": "Pobierz płatność (%s)" % U.zl(due), "cls": "", "cb": func():
			G.ask_pay(e, due, "depozyt" if (e.kind == "checkin" and e.res.pay != "hotel") else "pierwsza noc + depozyt", func(): G.say("Płatność przyjęta. „Dziękuję, to wszystko?”"), func(): G.say("Płatność anulowana."))})
	var wmin: int = 0
	if e.get("room") != null: wmin = maxi(0, int(e.room.ready) - G.S.clock)
	if wmin > 0:
		m.append({"label": "Powiedz gościowi, że pokój będzie gotowy za %d min%s" % [wmin, " ✓" if e.get("informed", false) else ""], "cls": "", "dis": e.get("informed", false), "cb": func():
			e.informed = true
			e.pat += 6
			G.say("„Rozumiem, poczekam %d minut. Dobrze, że ktoś mnie uprzedził.” (gość wie, na co czeka)" % wmin)})
		m.append({"label": "Zaproponuj voucher na kawę za czekanie (−25 zł)%s" % (" ✓" if e.get("voucher", false) else ""), "cls": "", "dis": e.get("voucher", false), "cb": func():
			e.voucher = true
			e.pat += 6
			G.say("„O, dziękuję, kawa umili czekanie.” (voucher przyjęty)")})
	m.append({"label": "Zamelduj gościa" + ((" – gość poczeka %d min" % wmin) if wmin > 0 else ""), "cls": "", "cb": func(): check_in(e)})
	if e.kind == "checkin" and no_room_for(e):
		m.append({"label": "Brak pokoju: przenieś TEGO gościa do hotelu partnerskiego", "cls": "", "cb": func():
			Bump.negotiate(e.res, null, func():
				e.res.status = "bumped"
				G.end(e, {"txt": "Gość przeniesiony do hotelu partnerskiego (to ten, który stał przy ladzie – bo nie zdecydowałeś wcześniej).", "sat": 5, "jol": -2, "no_review": true}), func(): G.say("„I co, gdzie w końcu będę dziś spać?” (gość nadal stoi przy ladzie)"))})
	if e.kind == "walkin" and e.get("deal", false) and no_room_for(e):
		m.append({"label": "Przeproś: nie ma już wolnego pokoju", "cls": "", "cb": func():
			G.end(e, {"txt": "Hotel jest pełny, więc gość musi szukać noclegu gdzie indziej. Umówiliście się na pokój, którego nie było.", "sat": 4, "jol": -1, "why": "obiecany pokój, którego nie było", "no_review": true})})
	m.append({"label": "Odmów zameldowania", "cls": "danger", "cb": func(): refuse(e)})
	m.append({"label": "Wezwij ochronę", "cls": "danger", "cb": func(): security(e)})
	return m

static func offer_tour(e: Dictionary) -> void:
	e.asked_tour = true
	e.pat -= 5
	nag(e)
	var p: float = {"budget": 0.15, "mid": 0.35, "rich": 0.45}[e.g.wallet]
	if e.get("biz", false): p *= 0.4
	elif e.get("res") != null and e.res.get("jet2", false): p *= 0.5
	elif G.S.day >= 4: p *= 1.3
	if randf() < p:
		var k := U.ri(30, 90)
		G.S.kick += k
		G.S.kick_risk += 1.0
		e.sat += 0.2
		e.tour_yes = true
		G.say("„Wycieczka po Kazimierzu i transfer z lotniska? Czemu nie.” (prowizja: +%s dla Ciebie, nie dla hotelu)" % U.zl(k))
	else:
		e.sat -= 0.2
		G.say("„Dziękuję, sam ogarnę.”")

static func st(asked: bool, yes: bool) -> String:
	if not asked: return ""
	return " – zgoda" if yes else " – odmowa"

static func next_type(t: String) -> String:
	var ti: int = D.TYPES[t].tier + 1
	return D.ORDER[ti] if ti < D.ORDER.size() else ""

static func signup(e: Dictionary, kind: String) -> void:
	var up: bool = kind == "up"
	var early: bool = kind == "early"
	var late: bool = kind == "late"
	e.pat -= 4
	e.signup_tried = true
	e.signup_n = int(e.get("signup_n", 0)) + 1
	# bez zachęty gość pyta „co z tego będę miał?”; z upgrade'em, wczesnym check-inem lub późnym wymeldowaniem zgadza się prawie zawsze
	var p: float = {"budget": 0.12, "mid": 0.22, "rich": 0.25}[e.g.wallet]
	if e.get("biz", false): p -= 0.08
	if up: p = 0.88
	if early: p = 0.85
	if late: p = 0.8
	if up and e.get("upsold", false):   # zapłacił już za wyższy pokój, a Ty „dajesz” upgrade za zapis
		e.sat -= 1.0
		e.pat -= 8
		G.say("„Zaraz, przecież dopłaciłem%s za lepszy pokój! Teraz mi go pan daje w prezencie za zapis? To po co mi pan zabierał pieniądze?” (zapis odrzucony)" % ("am" if e.g.fem else ""))
		return
	if early and e.get("early_fee", false):
		e.sat -= 1.0
		e.pat -= 8
		G.say("„Przecież już zgodziłem się zapłacić 100 zł za wcześniejszy pokój! A teraz jeszcze zapis? Zdecyduje się pan?” (zapis odrzucony)")
		return
	if randf() < p:
		e.tier = 0
		e.tier_known = true
		e.joined = true
		e.sat += 0.3
		G.S.today.signups += 1
		G.S.signups += 1
		G.S.rel.boz = clampi(G.S.rel.boz + 1, -10, 10)
		var had_alert: bool = G.S.boz.alert > 0
		if had_alert: G.S.boz.alert -= 1
		var nts: Array = e.get("notes", [])
		nts.append("Nowy członek klubu IHG: zapis liczy się do planu (łącznie %d)." % G.S.signups)
		nts.append("%s: relacja ▲ +1%s." % [G.nm("boz"), ", alert obniżony" if had_alert else ""])
		e["notes"] = nts
		G.toast("Zapis do klubu: %s ▲ +1 (relacja), zapis zaliczony do planu." % G.nm("boz"))
		if up:
			var nt := next_type(e.type)
			e.type = nt
			e.room = null
			e.signup_up = true
			e.sat += 1.0
			e.notes.append("Upgrade do kategorii %s w zamian za zapis (bez wpływu na wynik %s)." % [D.TYPES[nt].n, G.nm("jol_short")])
			G.say("„Dobrze, zapisuję się, skoro dostanę lepszy pokój!” (nowy członek Club, %s kiwa głową z aprobatą; upgrade za zapis nie obciąża Jolanty)" % G.nm("boz"))
		elif early:
			e.early_fee = false
			e.early_fee_asked = true
			e.early_deal = "signup"
			e.notes.append("Wczesny check-in w zamian za zapis (bez opłaty 100 zł).")
			if not G.free_rooms(e.type).is_empty():
				e.sat += 0.5
				G.say("„Wczesny check-in za zapis? Dawaj!” (nowy członek Club; czysty pokój jest, możesz zameldować od razu)")
			else:
				G.say("„Zapisuję się, ale pokój musi być gotowy.” (nowy członek Club; zapytaj Wiolę o szybsze sprzątanie)")
		elif late:
			e.late_deal = true
			e.sat += 0.6
			e.notes.append("Późne wymeldowanie do 14:00 zapisane w pokoju (sprzątanie ruszy później, gość zadowolony).")
			G.say("„Późne wymeldowanie do 14:00 w zamian za zapis? Jestem za!” (nowy członek Club; pokój zostanie zajęty do 14:00, więc wymaga to dopilnowania sprzątania)")
		else:
			G.say("„No dobrze, zapisz mnie. Niech będzie.” (nowy członek Club, %s będzie zadowolona)" % G.nm("boz"))
	else:
		e.sat -= 0.2
		if up or early or late: G.say("„Nie, dziękuję, nie lubię programów lojalnościowych i maili.”")
		else: G.say("„A co ja z tego będę miał%s? Nic konkretnego? To dziękuję. Może gdyby był jakiś upgrade albo wcześniejszy pokój…”" % ("am" if e.g.fem else ""))

static func call_wiola(e: Dictionary) -> void:
	e.pat -= 5
	e.wcalls = e.get("wcalls", 0) + 1
	var asks: int = int(G.S.get("wio_ask", 0)) + 1
	G.S["wio_ask"] = asks
	# im częściej ją pytasz (też w poprzednich dniach), tym częściej rzuca słuchawkę
	var hang: float = clampf(0.10 + 0.09 * (asks - 1) - 0.04 * G.S.rel.wio - 0.1 * G.wio_mood(), 0.05, 0.65)
	if randf() < hang:
		e.pat -= 4
		G.say("%s: „Znowu pokój?! Mam dwie pokojowe na całe piętro!” (rzuciła słuchawkę)" % G.nm("wio"))
		if asks >= 4: G.S.rel.wio = clampi(G.S.rel.wio - 1, -10, 10)
		return
	var best = null
	for r in G.S.rooms:
		if G.is_dirty(r) and D.TYPES[r.type].tier >= D.TYPES[e.type].tier and (best == null or r.ready < best.ready): best = r
	if best == null:
		G.say("%s: „Wszystko już wysprzątane, czego jeszcze chcesz?” (nie ma brudnych pokoi tej kategorii)" % G.nm("wio"))
		return
	var p: float = clampf(0.35 + 0.15 * G.S.rel.wio + 0.25 * G.wio_mood(), 0.05, 0.9)
	if e.wcalls > 1: p *= 0.5
	if randf() < p:
		# nie odmawia, ale zirytowana robi to wolniej
		var extra: int = clampi((asks - 2) * 10, 0, 40)
		best.ready = G.S.clock + 10 + extra
		if extra > 0:
			G.say("%s: „Dobra, dobra… pokój %s będzie za %d minut. Ile razy dziś jeszcze?” (zirytowana, sprząta dłużej)" % [G.nm("wio"), best.id, 10 + extra])
		else:
			G.say("%s: „No dobra, pokój %s będzie za 10 minut. Ale to nie znaczy, że tak ma być zawsze.” (rozejrzyj się za pokojem %s)" % [G.nm("wio"), best.id, best.id])
	else:
		if e.wcalls > 1: G.S.rel.wio = clampi(G.S.rel.wio - 1, -10, 10)
		G.say("%s: „Nie ma mowy, mam dwie pokojowe na całe piętro. Pokój %s będzie na %s.”" % [G.nm("wio"), best.id, U.hhmm(best.ready)])

# ---- no-show ----
static func build_noshow(it: Dictionary) -> Dictionary:
	var res: Dictionary = it.res
	var g := G.mk_guest(res.wallet, {"nat": res.nat, "fem": res.fem, "first": res.first, "sur": res.sur, "eth": res.get("eth", "")})
	var e := G.new_enc("noshow", g)
	g.look = {}
	e.res = res
	e.type = res.type
	e.price = res.rate
	e.title = "No-show · rezerwacja %s" % res.code
	e.hint = "Recepcja pusta. Telefon do gościa bez odpowiedzi."
	e.say = "Jest %s. Rezerwacja na nazwisko %s (%s, %s/noc, płatność: %s) nie została zrealizowana. Możesz spróbować obciążyć pierwszą noc. Jeśli się uda, pokój zostaje zablokowany i liczy się do obłożenia. Jeśli nie, pokój zostaje pusty." % [U.hhmm(G.S.clock), res.name, D.TYPES[res.type].n, U.zl(res.rate), Bump.PAYT.get(res.pay, res.pay)]
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.tries = 0
	e.decay = 0.0
	e.docs = func(): return [{"t": "res", "r": res, "show_tier": res.tier_shown}]
	e.menu = func(): return menu(e)
	return e

static func noshow_menu(e: Dictionary) -> Array:
	var res: Dictionary = e.res
	var m: Array = []
	m.append({"label": "Obciąż pierwszą noc (%s)%s" % [U.zl(res.rate), " – terminal odrzucił" if e.tries >= 2 else ""], "cls": "good", "dis": e.tries >= 2, "cb": func():
		e.tries += 1
		var p: float = {"prepaid": 1.0, "vcc": 0.85, "invoice": 0.7, "hotel": 0.55}[res.pay]
		if e.tries > 1: p *= 0.4
		if randf() < p:
			var fr: Array = G.free_rooms(res.type)
			var room = fr[0] if not fr.is_empty() else null
			G.S.today.noshow += 1
			res.status = "noshow"
			var txt := ""
			if room != null:
				var g: Dictionary = G.mk_guest(res.wallet)
				g.name = res.name
				room.occ = G.mk_occ(g, 1, res.rate, {"ghost": true, "norev": true, "sat": 7.0})
				txt = "Płatność przeszła. Pokój %s zablokowany na tę noc i liczy się do obłożenia." % room.id
				G.end(e, {"txt": txt, "sat": 7, "jol": 2, "no_review": true})
			else:
				txt = "Płatność przeszła, ale pokoju tej kategorii już nie ma (sprzedany komuś innemu). Przychód z no-show wpada jako opłata."
				G.end(e, {"txt": txt, "sat": 7, "jol": 1, "rev": res.rate, "no_review": true})
		else:
			if e.tries >= 2 or randf() < 0.4:
				G.say("Terminal: ODRZUCONO. Nie ma już czego próbować.")
				e.tries = 2
			else:
				G.say("Terminal: ODRZUCONO (karta zablokowana lub brak środków). Możesz spróbować jeszcze raz.")})
	m.append({"label": "Zwolnij rezerwację bez opłaty", "cls": "", "cb": func():
		G.S.today.noshow += 1
		res.status = "noshow"
		G.end(e, {"txt": "No-show bez opłaty. Pokój wraca do puli, tej nocy raczej go nie sprzedasz. Nie będzie 100%.", "sat": 6, "jol": -1, "no_review": true})})
	return m

# ---- negocjacje ----
static func propose(e: Dictionary, p: int) -> void:
	e.rounds += 1
	e.pat -= 4
	var W: int = e.W
	var n: Dictionary = e.nego
	if p <= W:
		if p >= W * 0.95:
			G.S.nego_skill += 1
			G.toast("Dobra negocjacja! Umiejętność negocjacji: %d (większa cierpliwość gościa i lepsze ceny)." % G.S.nego_skill)
		accept_deal(e, p)
		return
	var ratio: float = float(p) / W
	var style: String = e.get("nstyle", "easy")
	if style == "quit" and ratio > 1.1:
		G.end(e, {"txt": "Gość spojrzał na cenę, powiedział „dziękuję, to nie dla mnie” i wyszedł bez targowania. Pokój zostanie pusty.", "sat": 5, "tags": ["price"], "jol": 0, "no_review": true})
		return
	if style == "easy" and ratio <= 1.1:
		accept_deal(e, p)
		return
	n.pat -= 2 if ratio > 1.25 else 1
	if n.pat <= 0:
		G.end(e, {"txt": "Gość stracił cierpliwość do targowania się i poszedł szukać taniej. Nic się nie stało, ale pokój zostanie pusty.", "sat": 5, "tags": ["price"], "jol": 0, "no_review": true})
		return
	if ratio > 1.25:
		n.counter = int(e.open)
		if style == "booking":
			G.say("„%s?! Na Bookingu mam to za %s. Proszę nie żartować.” (zostało mu cierpliwości: %d)" % [U.zl(p), U.zl(e.anchor), n.pat])
		else:
			G.say("„%s?! To śmieszne. Więcej niż %s nie dam.” (zostało mu cierpliwości: %d)" % [U.zl(p), U.zl(n.counter), n.pat])
		return
	n.counter = maxi(int(e.open), U.r10(W * U.rnd(0.93, 1.0)))
	if style == "booking": n.counter = maxi(int(e.open), mini(n.counter, int(e.anchor)))
	var warm := "bardzo blisko" if ratio < 1.07 else ("blisko" if ratio < 1.15 else "daleko")
	G.say("„%s? To dużo. Mogę dać %s za noc, ani złotówki więcej.” (%s; cierpliwość: %d)" % [U.zl(p), U.zl(n.counter), warm, n.pat])

static func accept_deal(e: Dictionary, p: int) -> void:
	e.price = p
	e.deal = true
	e.nego.counter = 0
	var ratio: float = float(p) / G.rack(e.type)
	e.sat += clampf((e.W - p) / float(e.W) * 4.0, -1.0, 2.0)
	if ratio < 0.85: e.tags.append("cheap")
	G.say("„Dobra, biorę. Drogo, ale lokalizacja jest świetna.”" if p >= e.W * 0.97 else "„Świetnie, umowa stoi! Dziękuję.”")

# Każda propozycja dodatku to „nagabywanie”: od trzeciej gość się irytuje i opinia spada.
static func nag(e: Dictionary) -> void:
	e.nag = int(e.get("nag", 0)) + 1
	if e.nag >= 3:
		e.sat -= 0.6 * (e.nag - 2)
		e.pat -= 5
		if not e.tags.has("pushy"): e.tags.append("pushy")
		G.say("Gość wzdycha: „Czy to już wszystko, co chce mi pan jeszcze sprzedać?”")

static func upsell_room(e: Dictionary) -> void:
	if e.get("asked_up", false):
		G.say("„Już mi to pan proponował. Zostańmy przy tym, co jest.”")
		return
	var ti: int = D.TYPES[e.type].tier + 1
	if ti >= D.ORDER.size():
		G.say("To już najwyższa kategoria!")
		return
	var t: String = D.ORDER[ti]
	if G.free_rooms(t).is_empty():
		G.say("Brak wolnych pokoi kategorii %s." % D.TYPES[t].n)
		return
	e.asked_up = true
	e.pat -= 6
	nag(e)
	if e.get("signup_up", false):
		e.sat -= 0.8
		G.say("„Przecież dostałem już upgrade za zapis do klubu! Chce mi pan jeszcze dopłaty za kolejny?” (odmowa, gość zirytowany)")
		return
	var d := U.r10((G.rack(t) - G.rack(e.type)) * 0.6)
	var p: float = {"budget": 0.1, "mid": 0.4, "rich": 0.72}[e.g.wallet] * (1.0 if e.sat > 5.5 else 0.6)
	if e.type == "QUE": p += 0.15
	if e.get("biz", false): p *= 0.3
	elif e.get("res") != null and e.res.get("jet2", false): p *= 0.2
	elif G.S.day >= 4: p *= 1.25
	if randf() < p:
		e.type = t
		e.price += d
		e.room = null
		e.upsold = true
		G.S.today.upsells += 1
		var kk := int(round(d * e.nights * 0.2))
		G.S.kick += kk
		G.S.kick_risk += 0.5
		G.say("„Hmm, %s za dopłatą %s za noc? No dobrze.” (+%s dla hotelu, +%s prowizji dla Ciebie)" % [D.TYPES[t].n, U.zl(d), U.zl(d * e.nights), U.zl(kk)])
	else:
		e.sat -= 0.4
		G.say("„Dziękuję, ale to nie jest dla mnie warte takiej dopłaty.”")

# Walk-in: śniadanie wliczone w cenę podnosi to, ile gość jest skłonny zapłacić za noc.
static func offer_bb(e: Dictionary) -> void:
	if e.get("bf_incl", false) or e.get("deal", false): return
	e.bf_incl = true
	e.asked_bf = true
	e.pat -= 4
	var d: int = {"budget": 20, "mid": 40, "rich": 60}[e.g.wallet]
	if e.get("nstyle", "easy") == "quit": d = int(d * 0.5)
	if e.get("nstyle", "easy") == "booking": d += 10
	e.W += d
	e.anchor = int(e.anchor) + d
	e.open = U.r10(e.W * 0.8)
	e.nego.counter = 0
	G.say("„Ze śniadaniem w cenie? To już inna rozmowa, wtedy jestem skłonn%s zapłacić trochę więcej.” (cena z BB, zaproponuj swoją kwotę)" % ("a" if e.g.fem else "y"))

static func upsell_bf(e: Dictionary) -> void:
	if e.get("asked_bf", false):
		G.say("„Śniadania już omawialiśmy.”")
		return
	e.asked_bf = true
	e.pat -= 4
	nag(e)
	if e.get("tier", -1) >= 4 and e.get("tier_known", false):
		G.say("„Mam śniadanie w cenie jako Diamond, prawda?” (tak, śniadanie jest w cenie pobytu dla członka Diamond)")
		e.sat += 0.3
		return
	var bp: float = {"budget": 0.2, "mid": 0.5, "rich": 0.68}[e.g.wallet] * (0.5 if e.get("biz", false) else 1.0) * (0.4 if (e.get("res") != null and e.res.get("jet2", false)) else 1.0)
	if randf() < bp:
		e.breakfast = 79 * e.nights
		G.S.today.upsells += 1
		G.say("„Śniadania? Czemu nie, ponoć mają tu świetną jajecznicę.” (+%s)" % U.zl(e.breakfast))
	else:
		e.sat -= 0.3
		G.say("„Nie, dziękuję, zjemy na mieście.”")

static func pick_room(e: Dictionary) -> void:
	var cur: int = D.TYPES[e.type].tier
	var rooms: Array = []
	for r in G.S.rooms:
		var d: int = D.TYPES[r.type].tier - cur
		var st := "free"
		var tag := ""
		var ok := true
		if r.occ != null:
			st = "occ"
			ok = false
			tag = "zajęty"
		elif r.ooo:
			st = "ooo"
			ok = false
			tag = "awaria"
		elif r.ready > G.S.clock:
			var w: int = r.ready - G.S.clock
			if w <= 90:
				st = "wait"
				tag = "gotowy za %d min" % w
			else:
				st = "dirty"
				ok = false
				tag = "brudny do %s" % U.hhmm(r.ready)
		else:
			tag = "upgrade" if d > 0 else ("downgrade" if d < 0 else "zgodny")
		rooms.append({"id": r.id, "type": r.type, "st": st, "tag": tag, "ok": ok})
	G.modal({"title": "Wybierz pokój", "text": "Zarezerwowano: %s. Upgrade gratis podnosi zadowolenie, ale zabiera pokój do sprzedaży. Downgrade gniewa gości. Pokój w trakcie sprzątania możesz wybrać, jeśli gość poczeka (do 90 min)." % D.TYPES[e.type].n,
		"rooms": rooms,
		"on_room": func(id):
			for r in G.S.rooms:
				if r.id == id:
					e.room = r
					e.wait_min = maxi(0, r.ready - G.S.clock)
					if e.wait_min > 0:
						e.pat -= e.wait_min / 3.0
						e.sat -= e.wait_min / 60.0
					G.say("Wybrano pokój %s (%s)." % [r.id, D.TYPES[r.type].n] + (" Gość poczeka %d min." % e.wait_min if e.wait_min > 0 else "")),
		"buttons": [{"label": "Anuluj", "cb": func(): pass, "cls": ""}]})

# ---- finalizacja ----
static func check_in(e: Dictionary) -> void:
	if e.get("chatty", false) and not e.get("chat_done", false):
		e.sat -= 0.8
		if randf() < 0.5: e.tags.append("unfriendly")
	if e.get("room") == null:
		G.say("Najpierw wybierz pokój.")
		return
	var iss: Dictionary = e.issue
	var rm: Dictionary = e.room
	var dt: int = D.TYPES[rm.type].tier - D.TYPES[e.type].tier
	var wait_left: int = maxi(0, int(rm.ready) - G.S.clock)
	if wait_left > 0:
		var tr_: int = e.get("tier", -1)
		var wp := 0.0
		if tr_ >= 3: wp = 1.2 + wait_left / 30.0       # Platinum i Diamond: czekanie to nieporozumienie
		elif tr_ == 2: wp = 0.4
		if e.get("informed", false): wp *= 0.6
		e.sat -= wp
		if e.get("voucher", false):
			e.sat += 0.8
			G.S.today.extra -= 25
		if wp > 0.5: e.tags.append("wait")
	var sat: float = e.sat
	var jol := 0.0
	var txt: Array = []
	var tags: Array = e.tags.duplicate()
	var rate: int = e.price
	var bad := false
	var rev: float = e.get("breakfast", 0)
	var err := false
	var tier: int = e.get("tier", -1)
	if dt > 0:
		sat += 1.2 * dt
		tags.append("upgrade")
		if tier < 2 and not e.get("signup_up", false): G.S.today.freeUp += 1
		txt.append("Upgrade do %s gratis." % D.TYPES[rm.type].n)
	if dt < 0:
		sat -= 1.9 * -dt
		rate = U.r10(rate * (1.0 + 0.15 * dt))
		tags.append("upgrade")
		txt.append("Gość dostał niższą kategorię pokoju – rabat kompensacyjny, ale niezadowolenie zostaje.")
	# małe pokoje
	if rm.type == "QUE":
		var pen := 0.3 + (0.6 if e.get("lux", false) else 0.0) + (0.6 if rate >= G.rack("QUE") * 0.97 and e.kind == "walkin" else 0.0)
		if e.type != "QUE": pen += 0.4
		sat -= pen
		if pen >= 0.8 or randf() < 0.4:
			tags.append("small")
			txt.append("Pokój Queen jest naprawdę mały%s." % (", a walizek było sporo" if e.get("lux", false) else ""))
	elif rm.type == "SUP" and e.get("lux", false) and randf() < 0.35:
		sat -= 0.5
		tags.append("smallsup")
		txt.append("Gość mruknął, że jak na Superior to pokój jest ciasny.")
	if e.get("early", false) and rm.ready <= G.S.clock and G.S.clock < 900:
		sat += 0.6
		txt.append("Wczesny check-in – gość zachwycony.")
		if e.get("early_fee", false):
			rev += 100
			txt.append("Dopłata za wczesny check-in: 100 zł.")
	if e.has("reg"):
		if e.get("greeted", false): sat += 0.8
		elif e.reg.visits >= 2:
			sat -= 0.5
			tags.append("recog")
			txt.append("Stały gość czekał, aż go rozpoznasz po nazwisku.")
	if e.get("joined", false):
		jol += 1
		txt.append("Nowy członek IHG One Rewards – %s odnotuje to z aprobatą." % G.nm("boz"))
	if e.get("signup_up", false): dt = maxi(dt, 0)
	if tier >= 0:
		if not e.get("tier_known", false):
			sat -= 0.7
			txt.append("Członek IHG czekał, aż zapytasz o status. Nie zapytałeś ani nie rozpoznałeś go.")
		if tier >= 1:
			tags.append("recog")
			if e.get("recog", false): sat += 0.6
			else:
				sat -= 1.0 + (0.7 if tier >= 3 else 0.0)
				txt.append("Nie rozpoznałeś statusu %s – gość to zauważył." % D.TIERS[tier])
		elif e.get("recog", false): sat += 0.3
		if tier >= 2:
			var mx: int = D.TYPES[rm.type].tier
			for r in G.free_rooms():
				if r != rm: mx = maxi(mx, D.TYPES[r.type].tier)
			var want: int = mini(mx - D.TYPES[e.type].tier, 2 if tier >= 4 else 1)
			var gap: int = want - maxi(dt, 0)
			if gap > 0:
				sat -= 1.3 * gap * (1.0 + (tier - 2) * 0.3)
				tags.append("upgrade")
				txt.append("%s oczekiwał upgrade’u, a były wolne lepsze pokoje." % D.TIERS[tier])
			elif dt > 0: txt.append("Upgrade dla członka %s – zasłużony." % D.TIERS[tier])
		if tier >= 3:
			if e.has("amen"):
				sat += 0.8
				txt.append("Welcome amenity: %s." % e.amen)
			else:
				sat -= 2.2
				jol -= 2
				tags.append("recog")
				txt.append("Zapomniałeś o welcome amenity dla Platinum/Diamond! Standard marki mówi jasno.")
	var tr: Dictionary = e.get("trust", {})
	var runner := false
	if iss.fraud and iss.k == "fakecard" and not tr.is_empty():
		runner = randf() < 0.85
		bad = runner
		txt.append("Zaufałeś gościowi (depozyt %s). Okaże się przy wymeldowaniu." % U.zl(tr.paid))
	elif iss.fraud:
		bad = true
		G.S.today.incidents += 1
		jol -= 8
		err = true
		txt.append("Rezerwacja była fałszywa, a karta nie działała, ale i tak zameldowałeś gościa. Pobyt niezapłacony, chargeback gwarantowany." if iss.k == "fakecard" else "To był oszust – podrobiony dokument lub cudza tożsamość. Chargeback i wizyta policji gwarantowane.")
	elif iss.k == "underage":
		G.S.today.incidents += 1
		jol -= 6
		err = true
		txt.append("Zameldowałeś osobę niepełnoletnią bez opiekuna. To poważne naruszenie procedur.")
	elif iss.k in ["expired", "nodoc", "photo_missing"] and not alt_ok(e) and randf() < 0.45:
		G.S.today.incidents += 1
		jol -= 5
		err = true
		txt.append("Zameldowałeś gościa bez ważnego dokumentu ze zdjęciem. Przy kontroli meldunkowej hotel dostał upomnienie.")
	else:
		txt.append("Zameldowanie przebiegło sprawnie.")
	var due := due_amt(e)
	var unpaid: bool = due > 0 and not e.get("paid", false)
	if not tr.is_empty() and "--verbose" in OS.get_cmdline_user_args(): print("TRUST fraud=", iss.fraud, " runner=", runner)
	if not tr.is_empty() and not runner:
		if not (iss.fraud and iss.k == "fakecard"): runner = randf() < 0.12
		bad = bad or runner
		unpaid = not runner
	if bad: unpaid = false   # stratę zapisze depart_room jako chargeback, więc nie może jej drugi raz policzyć rachunek
	var no_dep := false
	if unpaid and e.get("res") != null and e.res.pay in ["prepaid", "vcc"]:
		# pobyt opłacony z góry: brakuje tylko depozytu, gość nie jest nic winien
		unpaid = false
		if not e.tags.has("porter") and not bad:
			jol -= 1
			no_dep = true
			txt.append("Pobyt jest opłacony z góry, ale nie pobrałeś depozytu. %s wolałaby mieć zabezpieczenie." % G.nm("jol_short"))
	if unpaid: txt.append("Nie pobrano płatności – sprawdź przy wymeldowaniu, czy gość zapłacił.")
	# cenę rezerwacji ustala dział sprzedaży, więc recepcjonistę ocenia się tylko za cenę, którą sam wynegocjował
	var ratio: float = float(rate) / G.rack(rm.type)
	if e.kind == "walkin": jol += clampf((ratio - 0.95) * 5.0, -2.0, 2.0)
	if e.kind == "walkin" and ratio >= 1.08:
		jol += clampf((ratio - 1.0) * 8.0, 0.0, 3.0)
		txt.append("Walk-in sprzedany powyżej katalogu – %s zacierają ręce." % G.nm("jol_short"))
	if e.kind == "walkin" and rate < G.rack(rm.type) * 0.8: G.S.today.deepDisc += 1
	if e.kind == "walkin":
		G.S.today.walk_sold += 1
		G.S.today.best_walkin = maxi(G.S.today.best_walkin, rate)
		txt.append("Cena: %s/noc (katalogowa %s)." % [U.zl(rate), U.zl(G.rack(rm.type))])
	if e.get("transfer", false):
		jol += 3
		txt.append("Gość przeniesiony z innego hotelu do nas: %s zaznacza to w raporcie." % G.nm("jol_short"))
	var corp: bool = e.get("res") != null and e.res.corp
	var occ: Dictionary = G.mk_occ(e.g, e.nights, rate, {"bad": bad, "unpaid": unpaid, "owed": maxi(rate * e.nights - int(tr.get("paid", 0)), 0) if unpaid else 0, "trust": not tr.is_empty() and not runner, "runner": runner, "dep": int(tr.get("paid", 0)), "tier": tier, "corp": corp, "long": corp, "lux": e.get("lux", false), "biz": e.get("biz", false), "reg": e.res.regular if e.get("res") != null else -1, "nights": e.nights, "leave_at": 840 if e.get("late_deal", false) else U.ri(470, 680), "late_deal": e.get("late_deal", false), "board": e.res.get("board", "RO") if e.get("res") != null else ("BB" if e.get("bf_incl", false) else "RO"), "pax": e.res.get("pax", 1) if e.get("res") != null else 1, "silent_joiner": e.get("res") != null and e.res.get("pax", 1) == 1 and randf() < 0.2, "inv_missed": e.get("res") != null and e.res.get("inv", false) and not e.res.get("inv_note", false) and not e.get("asked_inv", false)})
	rm.occ = occ
	if e.get("res") != null: e.res.status = "arrived"
	if D.TYPES[rm.type].tier >= 3: G.S.today.premium += 1
	if not bad and sat >= 8.0: tags.append("kind")
	var o := {"txt": " ".join(txt) + " Opinia gościa pojawi się dopiero po wymeldowaniu.", "sat": 5.0 if bad else sat, "jol": int(round(jol)), "tags": tags, "rev": rev, "no_review": true, "err": err, "store": occ}
	if no_dep and int(round(jol)) == -1: o["why"] = "brak depozytu"
	G.end(e, o)

static func refuse(e: Dictionary) -> void:
	var iss: Dictionary = e.issue
	if e.get("res") != null: e.res.status = "refused"
	if iss.fraud or iss.k == "underage":
		G.end(e, {"txt": "Dobra decyzja. Odmowa zameldowania – ryzyko oszustwa zażegnane, a hotel jest bezpieczny.", "sat": 3, "jol": 4, "tags": ["secure"], "no_review": true})
		return
	if needs_alt(e) and not alt_ok(e):
		G.end(e, {"txt": "Odmowa zgodna z procedurą (brak ważnego dokumentu ze zdjęciem), ale gość jest wściekły i został bez noclegu.", "sat": 3.5, "jol": 1, "tags": ["rude"], "always": true})
		return
	G.end(e, {"txt": "Odmówiłeś zameldowania gościowi z prawidłowymi dokumentami. Pusty pokój, utracony przychód i gniew gościa.", "sat": 2, "jol": -5, "tags": ["rude", "secure"], "err": true, "always": true})

static func security(e: Dictionary) -> void:
	var iss: Dictionary = e.issue
	if e.get("res") != null: e.res.status = "refused"
	if iss.fraud:
		G.end(e, {"txt": "Ochrona zatrzymała oszusta do przyjazdu policji. Jolanta odnotowała to z uznaniem.", "sat": 2, "jol": 5, "tags": ["secure"], "no_review": true})
		return
	G.end(e, {"txt": "Ochrona wyprowadziła niewinnego gościa z lobby, na oczach innych klientów. To będzie bolało w opiniach.", "sat": 1, "jol": -7, "tags": ["rude", "secure"], "always": true, "err": true})

# ---- grupa ----
static func build_group() -> Dictionary:
	var g := G.mk_guest("rich", {"nat": "PL", "fem": true})
	var type: String = U.pick(["QUE", "STD", "SUP"])
	var e := G.new_enc("group", g)
	e.type = type
	e.qty = U.ri(4, 6)
	e.nights = 3
	e.title = "Sprzedaż grupowa · firma „Nexa Pharma”"
	e.hint = "Teczka, wizytówka, uśmiech negocjatora. Jolanta obserwuje z końca lobby."
	e.W = U.r10(G.rack(type) * U.rnd(0.85, 1.0) * (1.0 + (G.rating() - 8.6) * 0.04))
	e.open = U.r10(e.W * 0.8)
	e.deal = false
	e.no_id = true
	nego_init(e, type)
	e.issue = {"k": "none", "fraud": false}
	e.say = "„Dzień dobry, Agata Wiśniewska, dział eventów Nexa Pharma. Potrzebujemy %d× %s na %d noce, konferencja. Jaka będzie cena grupowa? Rozmawiamy też z konkurencją.”" % [e.qty, D.TYPES[type].n, e.nights]
	e.docs = func(): return [{"t": "paper", "title": "ZAPYTANIE OFERTOWE", "rows": [["Firma", "Nexa Pharma sp. z o.o.", false], ["Pokoje", "%d× %s" % [e.qty, D.TYPES[e.type].n], false], ["Pobyt", "%d noce" % e.nights, false], ["Cena katalogowa", U.zl(G.rack(e.type)), false], ["Wolnych pokoi tej kat.", str(G.free_rooms(e.type).size()), false]]}]
	e.menu = func(): return menu(e)
	return e

static func close_group(e: Dictionary) -> void:
	var n: int = G.sell_rooms(e.type, e.qty, e.nights, e.price, e.g.name + " (Nexa Pharma)", "rich")
	if n == 0:
		G.end(e, {"txt": "Nie masz wolnych pokoi. Agata wychodzi z oferty do konkurencji.", "sat": 4, "jol": 0, "no_review": true})
		return
	var sat: float = 7.0 + (e.W - e.price) / float(e.W) * 4.0 - (e.qty - n) * 0.8
	var txt := "Sprzedałeś %d/%d pokoi grupowych po %s za noc (%d noce) = %s." % [n, e.qty, U.zl(e.price), e.nights, U.zl(n * e.price * e.nights)]
	if n < e.qty: txt += " Reszta grupy musiała zostać w innym hotelu."
	G.end(e, {"txt": txt, "sat": sat, "jol": int(round(2 + n * 1.5 + clampf((float(e.price) / G.rack(e.type) - 0.9) * 10, -3, 3))), "tags": ["price"], "always": true})

# ---- wymeldowanie: patrz Checkout ----
static func build_checkout(occ: Dictionary) -> Dictionary:
	return Checkout.build(occ)
