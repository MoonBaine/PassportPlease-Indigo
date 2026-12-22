class_name Checkout
# Wymeldowania rano: spory o pozycje rachunku (z różnym stopniem pewności), papierek zamiast faktury,
# zwykłe rozliczenia, zapomniane rzeczy i skargi na hałas. Zachowanie gościa zależy od jego temperamentu
# i od tego, jak minął pobyt (occ.sat). Zdejmowanie niepewnych pozycji obciąża budżet dobrej woli (patrz G.close_day).

const TEMP_W := {"calm": 40, "fussy": 18, "liar": 12, "forget": 15, "fiery": 15}
const TEMP_HINT := {
	"calm": ["Mówi spokojnie i patrzy w oczy.", "Rzeczowy, wyraźnie zna swoje prawa, ale się nie spieszy."],
	"fussy": ["Przegląda rachunek z lupą, palcem po każdej pozycji.", "Ma przy sobie notes, w którym wszystko zapisał."],
	"liar": ["Mówi gładko i trochę za szybko, unika wzroku.", "Uśmiecha się szeroko, zanim zdążysz cokolwiek powiedzieć."],
	"forget": ["Szuka czegoś po kieszeniach, wygląda na zagubionego.", "Zaczyna zdanie trzy razy, zanim je skończy."],
	"fiery": ["Głos podniesiony od progu, ręka już w powietrzu.", "Zaciska szczękę, zanim w ogóle się odezwie."],
}
const SURE := ["parking", "laundry", "double"]
const WIOLA := ["minibar", "towel", "smoke"]
const NOCHECK := ["breakfast", "roomservice"]
const KIND_W := {"minibar": 3.0, "parking": 2.0, "laundry": 2.0, "towel": 2.0, "smoke": 1.5, "breakfast": 3.0, "roomservice": 2.0, "double": 1.5}

static func pick_temp() -> String:
	var tot := 0
	for k in TEMP_W: tot += TEMP_W[k]
	var r := randi() % tot
	for k in TEMP_W:
		r -= TEMP_W[k]
		if r < 0: return k
	return "calm"

static func _hint(g: Dictionary, temp: String) -> String:
	if randf() < 0.75: return U.pick(TEMP_HINT[temp])
	return U.pick(D.HINTS[g.wallet])

# ---------- pozycje rachunku ----------
static func _item(kind: String) -> Array:
	match kind:
		"minibar": return [U.pick(["Minibar – Prosecco", "Minibar – zestaw przekąsek", "Minibar – woda i orzeszki"]), U.ri(30, 140), "minibar"]
		"parking": return ["Parking podziemny", U.pick([60, 60, 120]), "parking"]
		"laundry": return [U.pick(["Pranie koszuli", "Pranie garnituru", "Pranie dwóch swetrów"]), U.ri(40, 140), "laundry"]
		"towel": return ["Opłata za zniszczony ręcznik", U.ri(70, 120), "towel"]
		"smoke": return ["Opłata za palenie w pokoju", 250, "smoke"]
		"breakfast": return [U.pick(["Śniadania (2 os.)", "Śniadanie – szwedzki stół", "Śniadania (3 os.)"]), U.ri(60, 170), "breakfast"]
		"roomservice": return [U.pick(["Room service – nocna kanapka", "Room service – zupa i herbata", "Room service – burger"]), U.ri(35, 70), "roomservice"]
		"double": return ["Kolacja w restauracji", U.ri(90, 220), "double"]
	return ["Pozycja", 50, "minibar"]

static func _pick_kind(exclude: Array = []) -> String:
	var tot := 0.0
	for k in KIND_W:
		if not exclude.has(k): tot += KIND_W[k]
	var r := randf() * tot
	for k in KIND_W:
		if exclude.has(k): continue
		r -= KIND_W[k]
		if r <= 0.0: return k
	return "minibar"

# ---------- tekst skargi ----------
const CLAIM := {
	"minibar": ["Nic z minibaru nie brałem", "Minibaru nawet nie otwierałem", "Ten minibar był pusty od początku"],
	"parking": ["Nie miałem samochodu, przyjechałem pociągiem", "Parkingu nie używałem, zostawiłem auto kawałek dalej", "Przyjechałem taksówką, żadnego parkingu"],
	"laundry": ["Żadnej koszuli nie oddawałem do prania", "Do pralni nic nie nosiłem", "Wszystko prałem sam w umywalce"],
	"towel": ["Ręczniki zostawiłem w łazience, w idealnym stanie", "Ten ręcznik był już poplamiony, jak wszedłem", "Nie zniszczyłem żadnego ręcznika"],
	"smoke": ["Nie palę, nigdy nie paliłem w pokoju", "Nie palę, to jakieś nieporozumienie", "Papierosa nie widziałem na oczy od lat"],
	"breakfast": ["Nie jedliśmy żadnego śniadania, wychodziliśmy o świcie", "Nie schodziliśmy na śniadanie ani razu", "Śniadania były w ogóle nie dla nas, mamy własne kanapki"],
	"roomservice": ["Ta kanapka była okropna, zimna i oklapła. Nie zapłacę za to", "Zamówiłem w nocy i dostałem coś niejadalnego. Proszę zdjąć tę pozycję", "Burger był surowy w środku. Za to mam płacić?"],
	"double": ["Ta kolacja jest na rachunku dwa razy", "Zapłaciłem już za kolację, a tu jest druga taka sama pozycja", "Dwa razy to samo na rachunku, proszę sprawdzić"],
}
const PREFIX := {
	"calm": ["{hi}, wymeldowuję się. ", "{hi}. "],
	"fussy": ["{hi}. Przejrzał{em|am} rachunek pozycja po pozycji i mam uwagę. ", "{hi}, wymeldowuję się, ale zanim zapłacę, jedna rzecz. "],
	"liar": ["{hi}! Pobyt był świetny, tylko jedna drobna pomyłka na rachunku. ", "{hi}. Wszystko cudownie, jedna rzecz do wyjaśnienia. "],
	"forget": ["{hi}. Chyba coś się pomyliło na rachunku. ", "{hi}, wymeldowuję się. Hmm, tu jest coś, czego chyba nie robił{em|am}. "],
	"fiery": ["{hi}! Wymeldowuję się i to jest skandal! ", "{hi}. Zanim cokolwiek podpiszę, musimy porozmawiać o jednej pozycji! "],
}

# ---------- budowa ----------
static func build(occ: Dictionary) -> Dictionary:
	var g: Dictionary = occ.g
	var e := G.new_enc("checkout", g)
	e.title = "Wymeldowanie · rachunek"
	var temp: String = g.get("temp", "calm")
	e.hint = _hint(g, temp)
	e.issue = {"k": "none", "fraud": false}
	e["occ"] = occ
	var variant := "dispute"
	var r := randf()
	if occ.get("inv_missed", false): variant = "invoice"
	elif r < 0.22: variant = "quick"
	elif r < 0.33: variant = "lost"
	elif r < 0.44: variant = "noise"
	e.flags["variant"] = variant
	var items: Array = []
	var kind := ""
	e.disp = -1
	if variant == "dispute":
		var nobf: Array = ["breakfast"] if occ.get("board", "RO") == "BB" else []
		kind = _pick_kind(nobf)
		var main: Array = _item(kind)
		var others: Array = []
		var used: Array = [kind, "double"] + nobf
		for i in 2:
			var k2 := _pick_kind(used)
			used.append(k2)
			others.append(_item(k2))
		if kind == "double":
			items = [others[0], main, main.duplicate()]
			e.disp = 2
		else:
			items = [others[0], others[1]]
			e.disp = U.ri(0, 2)
			items.insert(e.disp, main)
	else:
		for i in U.ri(1, 2): items.append(_item(_pick_kind(["double"])))
	e.items = items
	e.dkind = kind
	var base_legit: float = {"calm": 0.38, "fussy": 0.5, "liar": 0.88, "forget": 0.6, "fiery": 0.45}[temp]
	e.legit = false if kind == "double" else randf() < base_legit
	e.items_total = 0
	for it in items: e.items_total += int(it[1])
	e.owed = int(occ.owed) if occ.unpaid else 0
	e.total = e.items_total + e.owed
	e.d_amt = int(items[e.disp][1]) if e.disp >= 0 else 0
	e.checked = false
	e["ev"] = {}
	e.stubborn = kind in NOCHECK and temp in ["fiery", "liar", "fussy"] and randf() < 0.75
	if occ.get("trust", false): g.card_bad = false
	e.docs = func():
		var rows: Array = []
		for i in e.items.size(): rows.append([e.items[i][0] + ("  (SPÓR)" if i == e.disp else ""), U.zl(e.items[i][1]), false])
		if e.owed > 0: rows.append(["Pobyt – NIEOPŁACONY (nie pobrano przy zameldowaniu)", U.zl(e.owed), false])
		else: rows.append(["Pobyt", "opłacono", false])
		if variant == "invoice": rows.append(["Dokument sprzedaży", "PARAGON (gość prosił o fakturę)", true])
		rows.append(["RAZEM do zapłaty", U.zl(e.total), false])
		return [{"t": "paper", "title": "RACHUNEK · " + g.name, "rows": rows}]
	match variant:
		"dispute": _setup_dispute(e, occ, temp, kind)
		"invoice": _setup_invoice(e, occ)
		"quick": _setup_quick(e, occ)
		"lost": _setup_lost(e, occ)
		_: _setup_noise(e, occ)
	return e

# ---------- wspólne zakończenie ----------
static func finish(e: Dictionary, occ: Dictionary, o: Dictionary, amt: int) -> void:
	o.sat = (float(o.sat) + float(occ.sat)) / 2.0
	if occ.get("trust", false):
		var tip: int = U.r10(U.ri(40, 120))
		o.rev = int(o.get("rev", 0)) + tip
		o.sat = maxf(float(o.sat), 9.0)
		o.jol = int(o.get("jol", 0)) + 2
		o.txt = str(o.get("txt", "")) + " Gość dziękuje za wyrozumiałość: bank zablokował mu kartę, odblokował, a teraz płaci i zostawia %s napiwku." % U.zl(tip)
	var tg: Array = o.get("tags", []).duplicate()
	for t in occ.tags:
		if not tg.has(t): tg.append(t)
	o.tags = tg
	if amt <= 0:
		_count_waived(o)
		G.end(e, o)
		return
	G.ask_pay(e, amt, "rachunek", func():
		_count_waived(o)
		G.end(e, o), func():
		G.S.today.extra -= e.owed
		G.end(e, finish_fail(e, occ)), func():
		# powrót nie jest darmowy, bo gość już usłyszał jedną kwotę
		e.pat -= 8
		e.sat -= 0.4
		G.S.clock += 2
		G.say("„To ile w końcu mam zapłacić?” (gość czeka, aż jeszcze raz przejrzysz rachunek)"))

# budżet dobrej woli liczy się dopiero wtedy, gdy rachunek jest zamknięty
static func _count_waived(o: Dictionary) -> void:
	var w: int = int(o.get("waive", 0))
	if w <= 0 or o.get("waive_sure", false): return
	var T: Dictionary = G.S.today
	T["waived"] = float(T.get("waived", 0.0)) + w
	T["waived_n"] = int(T.get("waived_n", 0)) + 1

static func finish_fail(e: Dictionary, occ: Dictionary) -> Dictionary:
	var o := {"txt": "Płatność nie doszła do skutku. Gość wyszedł z długiem%s, a Ty z notatką do Jolanty." % ((" (%s za pobyt przepadło)" % U.zl(e.owed)) if e.owed > 0 else ""), "sat": 4, "jol": -3 if e.owed == 0 else -5, "tags": ["fair"], "err": true}
	var tg: Array = o.tags.duplicate()
	for t in occ.tags:
		if not tg.has(t): tg.append(t)
	o.tags = tg
	o.sat = (float(o.sat) + float(occ.sat)) / 2.0
	return o

static func _tmod(temp: String, act: String) -> float:
	var charge: bool = act in ["full", "firm"]
	match temp:
		"calm": return 0.3
		"fussy": return -0.7
		"liar": return -0.8 if charge else 0.3
		"forget": return 0.0
		"fiery": return -1.1 if charge else 0.4
	return 0.0

# ====================================================================
# spór o pozycję
# ====================================================================
static func verify_label(e: Dictionary) -> String:
	match e.dkind:
		"minibar": return "Zadzwoń do %s: czy pokojowe sprawdziły minibar?" % G.nm("wio_gen")
		"parking": return "Sprawdź kamery i logi szlabanu parkingu"
		"laundry": return "Sprawdź kwit z pralni w systemie"
		"towel": return "Zadzwoń do %s: co zastały pokojowe w łazience?" % G.nm("wio_gen")
		"smoke": return "Zadzwoń do %s: czy w pokoju czuć dym?" % G.nm("wio_gen")
		"breakfast": return "Zapytaj w restauracji, czy goście byli na śniadaniu"
		"roomservice": return "Zapytaj kuchnię o to zamówienie"
	return "Sprawdź w systemie, czy pozycja nie jest zdublowana"

# Wiola nie przyzna się, że nie wie: albo mówi pewnie, albo kręci
static func _wiola_answer(e: Dictionary) -> Dictionary:
	var knows: bool = randf() < 0.65
	var says: bool = e.legit
	var tone := "confident"
	if not knows:
		if randf() < 0.5:
			tone = "evasive"
			says = e.legit if randf() < 0.55 else not e.legit
		else:
			says = randf() < 0.5
	return {"says": says, "tone": tone, "sure": false}

static func _wiola_text(kind: String, says: bool, tone: String) -> String:
	var w: String = G.nm("wio")
	if tone == "evasive":
		var lean: String = "chyba coś brakowało" if says else "chyba było wszystko w porządku"
		match kind:
			"minibar": return "%s: „Eee, dziewczyny coś mówiły… nie pamiętam dokładnie. %s, tak mi się wydaje. Nie będę teraz biegać do pokoju.”" % [w, lean.capitalize()]
			"towel": return "%s: „Ręczniki… no wiesz, ja nie zaglądam do każdego. Dziewczyny mówiły, że %s. Nie wiem, co ci jeszcze powiedzieć.”" % [w, "coś było nie tak" if says else "nic specjalnego"]
			_: return "%s: „Wiesz, ja tam nie wąchałam zasłon. Ktoś coś mówił, że %s, ale nie przysięgnę.”" % [w, "chyba czuć było" if says else "chyba nic nie czuć"]
	match kind:
		"minibar": return ("%s: „Moje dziewczyny sprawdziły minibar, brakowało: pozycja się zgadza.”" if says else "%s: „Moje dziewczyny sprawdziły minibar, wszystko na miejscu, nic nie brakowało.”") % w
		"towel": return ("%s: „Ręcznik był poplamiony czymś czarnym i przypalony. Zdjęcie mam, moje dziewczyny zrobiły.”" if says else "%s: „Ręczniki w porządku, nic nie było zniszczone.”") % w
	return ("%s: „W pokoju wyczuwalny dym, popielniczka na balkonie i zapach w zasłonach.”" if says else "%s: „Nic nie czuć, czujnik też milczy.”") % w

static func verify(e: Dictionary) -> String:
	var k: String = e.dkind
	var w: String = G.nm("wio")
	if k in WIOLA:
		G.S["wio_ask"] = int(G.S.get("wio_ask", 0)) + 1
		var a := _wiola_answer(e)
		e.ev = a
		return _wiola_text(k, a.says, a.tone)
	if k in SURE:
		e.ev = {"says": e.legit, "tone": "system", "sure": true}
		match k:
			"parking": return "Kamery pokazują, że samochód gościa wjechał do garażu o 18:12 i wyjechał dziś rano. Szlaban zarejestrował bilet. Pozycja prawdziwa." if e.legit else "Kamery i logi szlabanu: żaden samochód na nazwisko gościa nie wjeżdżał. Gość ma rację."
			"laundry": return "W systemie jest kwit z pralni z podpisem gościa. Pozycja prawdziwa." if e.legit else "W systemie brak kwitu z pralni, pozycję wpisano na pokój obok. Gość ma rację."
		return "System pokazuje dwie identyczne pozycje, wpisane w odstępie jednej minuty. Gość ma rację: to podwójne obciążenie."
	e.ev = {"says": e.legit, "tone": "none", "sure": false, "unknown": true}
	if k == "breakfast":
		if randf() < 0.3:
			e.ev.unknown = false
			e.ev.says = e.legit if randf() < 0.6 else not e.legit
			return "Kelnerka kojarzy ich ze stolika przy oknie, ale mówi: „Może to byli inni, nie liczymy gości.” Nie ma nic pewnego."
		return "Restauracja nie liczy gości przy stolikach. Nikt ich nie widział, nikt nie wyklucza. Słowo przeciw słowu."
	return "Zamówienie było, kanapka wyszła z kuchni o 1:40. Kuchnia: „Takie same robimy wszystkim.” Smaku nie da się zweryfikować."

static func _proof(e: Dictionary) -> String:
	var ev: Dictionary = e.get("ev", {})
	if ev.get("sure", false): return "legit" if ev.says else "illegit"
	return ""

static func _setup_dispute(e: Dictionary, occ: Dictionary, temp: String, kind: String) -> void:
	var g: Dictionary = e.g
	var claim: String = U.fresh("claim_" + kind, CLAIM[kind], 2)
	var pre: String = U.fresh("pre_" + temp, PREFIX[temp], 1)
	e.say = Talk.q("%s{mid}ale ta pozycja – „%s” – nie jest moja! %s. Proszę to wykreślić{tag}." % [pre, e.items[e.disp][0], claim], g)
	if kind == "double": e.say = Talk.q("%s{mid}%s{tag}." % [pre, claim], g)
	e.menu = func():
		if e.pay != null: return G.pay_menu(e)
		var m: Array = []
		m.append({"label": verify_label(e), "cls": "", "dis": e.checked, "cb": func():
			e.checked = true
			e.pat -= 8
			G.S.clock += 4
			G.say(verify(e))})
		m.append({"label": "Pobierz pełną kwotę (%s)" % U.zl(e.total), "cls": "", "cb": func(): _act(e, occ, "full")})
		m.append({"label": "Zdejmij sporną pozycję (−%s)" % U.zl(e.d_amt), "cls": "", "cb": func(): _act(e, occ, "waive")})
		if e.d_amt >= 60 and kind != "double":
			m.append({"label": "Zaproponuj połowę spornej kwoty (−%s)" % U.zl(e.d_amt / 2), "cls": "", "dis": e.flags.get("half_tried", false), "cb": func(): _act(e, occ, "half")})
		m.append({"label": "Zdejmij pozycję + gest dobrej woli (voucher)", "cls": "", "cb": func(): _act(e, occ, "voucher")})
		return m

static func _act(e: Dictionary, occ: Dictionary, act: String) -> void:
	var temp: String = e.g.get("temp", "calm")
	var legit: bool = e.legit
	var proof := _proof(e)
	var kind: String = e.dkind
	var amt: int = e.d_amt
	var items_total: int = e.items_total
	var o := {"tags": ["fair"], "waive": 0, "waive_sure": false}
	var removed := 0
	var m := _tmod(temp, act)
	match act:
		"full":
			if kind in NOCHECK and e.stubborn:
				# słowo przeciw słowu, a gość się upiera: i tak trzeba skasować
				removed = amt
				o.txt = "Gość nie zapłaci tej pozycji i nie ruszy się od lady. Bez kamer i bez dowodu zdejmujesz ją, żeby uniknąć awantury."
				o.sat = 3.5 + m * 0.5
				o.jol = -1
				o.tags = ["fair", "rude"]
				o.waive = amt
				if not e.flags.get("stub_hit", false): e.pat -= 18
				e.flags["stub_hit"] = true
			elif legit:
				if proof == "legit":
					o.txt = "Pokazałeś dowód i pobrałeś pełną kwotę. Gość przyznał się do pomyłki%s." % (", choć niechętnie" if temp in ["liar", "fiery"] else "")
					o.sat = 7.2 + m * 0.5
					o.jol = 1
					o.why = "słuszna opłata utrzymana, dowód pokazany"
					o.tags = ["wrong"]
				else:
					o.txt = "Pobrałeś pełną kwotę. Gość narzekał, ale pozycja była prawdziwa."
					o.sat = 6.0 + m
					o.jol = 1
					o.tags = ["wrong"]
				o.rev = items_total
			else:
				removed = 0
				o.txt = "Pobrałeś pełną kwotę za pozycję, której gość nie wziął%s. Zwrot na koncie i reklamacja czekają." % (" (a dowód to potwierdzał)" if proof == "illegit" else "")
				o.sat = 2.0 + m * 0.5
				o.jol = -4 if proof == "illegit" else -3
				o.why = "obciążono gościa za coś, czego nie wziął" + (", a dowód to pokazywał" if proof == "illegit" else "")
				o.err = true
				o.tags = ["fair", "refund"]
				o.rev = items_total - amt   # zwrot przyjdzie później; przy ladzie gość płaci całość, więc kwota nie zdradza, kto miał rację
		"waive", "voucher":
			removed = amt
			var voucher: int = 25 if act == "voucher" else 0
			o.rev = items_total - amt - voucher
			o.tags = (["fair", "refund"] if not legit else ["comm"]) if act == "waive" else ["kind", "comm"]
			o.sat = (8.0 if legit else 8.6) + m + (1.0 if act == "voucher" else 0.0)
			if legit:
				o.txt = "Zdjąłeś pozycję, która była słuszna%s. Gość zadowolony, hotel stracił kilka złotych." % (" (miałeś na to dowód)" if proof == "legit" else "")
				o.jol = -2 if proof == "legit" else -1
				o.why = "zdjęta opłata, która należała się hotelowi"
			else:
				o.txt = "Zdjąłeś błędną pozycję. Uczciwie i bez dramatu."
				o.jol = 1
				o.why = "błędna pozycja zdjęta, bez sporu"
			if act == "voucher": o.txt += " Dodałeś voucher na kawę (−25 zł)."
			o.waive = amt + voucher
			o.waive_sure = proof == "illegit"
			if legit and proof == "legit": o.waive_sure = false
		"half":
			var p: float = {"calm": 0.8, "forget": 0.8, "liar": 0.55, "fussy": 0.45, "fiery": 0.3}[temp]
			if randf() >= p:
				e.flags["half_tried"] = true
				e.pat -= 8
				G.say("Gość kręci głową: „Połowa? Mowy nie ma. Ta pozycja jest nie moja.” (negocjacja nie przeszła, drugi raz nie zadziała)")
				return
			var half: int = amt / 2
			removed = half
			o.rev = items_total - half
			o.sat = (6.8 if legit else 5.6) + m * 0.5
			o.jol = 0
			o.txt = "Gość zgodził się na połowę spornej kwoty. Kompromis: nikt nie wychodzi szczęśliwy, ale też nikt nie wychodzi wściekły."
			o.waive = half
			o.waive_sure = false
	if not o.has("rev"): o.rev = items_total - removed
	finish(e, occ, o, e.total - removed)

# ====================================================================
# paragon zamiast faktury
# ====================================================================
static func _setup_invoice(e: Dictionary, occ: Dictionary) -> void:
	var g: Dictionary = e.g
	e.say = Talk.q("{hi}, wymeldowuję się. {mid}ale dostał{em|am} paragon, a prosił{em|am} o fakturę na firmę! Księgowa mi tego nie przyjmie{tag}.", g)
	e.hint = "Wyciąga z teczki wizytówkę firmy i dane do faktury. Niezadowolony, ale grzeczny."
	var b := G.boz_mood()
	e.menu = func():
		if e.pay != null: return G.pay_menu(e)
		return [
			{"label": "Poproś %s o korektę i wystawienie faktury" % G.nm("boz_acc"), "cls": "good", "cb": func():
				G.S.clock += 10
				var angry: bool = b > 0.4 or G.S.boz.alert > 0
				var o := {"sat": 7.5, "jol": -1 if angry else 0, "rel": {"boz": -2 if angry else -1}, "tags": ["fair"], "rev": e.items_total,
					"txt": "%s zrobiła korektę i wystawiła fakturę. %s" % [G.nm("boz"), "Była wyraźnie wkurzona: „Powinno być przy zameldowaniu.”" if angry else "Westchnęła, ale poszło szybko."]}
				finish(e, occ, o, e.total)},
			{"label": "Przeproś i obiecaj fakturę mailem jutro", "cls": "", "cb": func():
				if randf() < 0.6:
					finish(e, occ, {"sat": 6.8, "jol": 0, "rel": {"boz": -1}, "tags": ["fair"], "rev": e.items_total, "txt": "Gość zgodził się poczekać. Jutro %s wystawi fakturę i Ci to wypomni." % G.nm("boz")}, e.total)
				else:
					finish(e, occ, {"sat": 4.0, "jol": -1, "tags": ["fair", "rude"], "rev": e.items_total, "txt": "Gość: „Nie wierzę w maile.” Wyszedł z paragonem i niezbyt dobrą miną."}, e.total)},
			{"label": "Powiedz, że paragon w zupełności wystarczy", "cls": "danger", "cb": func():
				finish(e, occ, {"sat": 2.5, "jol": -2, "tags": ["rude", "fair"], "err": true, "rev": e.items_total, "txt": "Gość wyszedł z paragonem i miną człowieka, który napisze o tym w opinii. Księgowa też."}, e.total)},
		]

# ====================================================================
# zwykłe rozliczenie
# ====================================================================
static func _setup_quick(e: Dictionary, occ: Dictionary) -> void:
	var g: Dictionary = e.g
	e.say = Talk.q(U.fresh("quick", ["{hi}, wymeldowuję się. Wszystko w porządku z rachunkiem? Proszę o kartę{tag}.", "{hi}. {mid}to był udany pobyt. Poproszę o rachunek{tag}.", "{hi}, szybko, bo taksówka czeka. Wymeldowanie na {sur}.", "{hi}! Dziękuję za pobyt. Można prosić o rachunek?"], 3), g, {"sur": g.sur})
	e.menu = func():
		if e.pay != null: return G.pay_menu(e)
		var m: Array = []
		m.append({"label": "Zapytaj, jak minął pobyt", "cls": "", "dis": e.flags.get("asked", false), "cb": func():
			e.flags["asked"] = true
			e.pat -= 4
			if occ.sat >= 8.0: G.say("„Rewelacja! Pokój cichy, obsługa miła. Wrócimy.” (gość rozpromieniony)")
			elif occ.sat >= 6.0: G.say("„Było w porządku. Parę drobiazgów mogło być lepszych, ale nie narzekam.”")
			else: G.say("„Szczerze? Bywało lepiej. Miałem parę problemów i niekoniecznie wszystko załatwiono tak, jak trzeba.” (czujesz, że to wypływa z wcześniejszego kłopotu)")
			e.sat += 0.4 if occ.sat >= 6.0 else -0.2})
		m.append({"label": "Pobierz kwotę (%s) i podziękuj" % U.zl(e.total), "cls": "good", "cb": func():
			var temp: String = g.get("temp", "calm")
			finish(e, occ, {"txt": "Rozliczyłeś rachunek bez problemów.", "sat": 7.6 + (0.3 if temp == "calm" else 0.0) + e.sat - 7.0 + (0.4 if occ.sat >= 8.0 else 0.0), "jol": 0, "tags": ["fair"], "rev": e.items_total}, e.total)})
		m.append({"label": "Zaproponuj bezpłatne przechowanie bagażu i taksówkę", "cls": "", "dis": e.flags.get("offered", false), "cb": func():
			e.flags["offered"] = true
			e.pat -= 3
			G.send_porter(10)
			e.sat += 0.6
			G.say("Porter wynosi bagaże, a gość uśmiecha się pierwszy raz od rana. „Dziękuję, na to nie liczyłem.”")})
		return m

static func _setup_lost(e: Dictionary, occ: Dictionary) -> void:
	var g: Dictionary = e.g
	var thing: String = U.pick(["ładowarkę do telefonu", "okulary do czytania", "szalik w kratkę", "kurtkę przeciwdeszczową", "książkę", "ładowarkę do laptopa"])
	e.flags["thing"] = thing
	e.flags["found"] = randf() < 0.6
	e.say = Talk.q("{hi}, wymeldowuję się. {mid}chyba zostawił%s w pokoju %s. Czy ktoś mógłby sprawdzić{tag}?" % [("am" if g.fem else "em"), thing], g)
	e.menu = func():
		if e.pay != null: return G.pay_menu(e)
		var m: Array = []
		m.append({"label": "Zadzwoń do %s i poproś, żeby sprawdziły pokój" % G.nm("wio_gen"), "cls": "", "dis": e.flags.get("called", false), "cb": func():
			e.flags["called"] = true
			e.pat -= 6
			G.S.clock += 3
			G.S["wio_ask"] = int(G.S.get("wio_ask", 0)) + 1
			var says_found: bool = e.flags.found if randf() < 0.85 else not e.flags.found
			e.flags["says_found"] = says_found
			if says_found:
				G.say("%s: „Jest, leżało za łóżkiem. Zaraz przyniosę.” Po chwili wraca z rzeczą." % G.nm("wio"))
				e.sat += 1.2
			else:
				G.say("%s: „Nic nie ma. Pokój jest czysty jak łza.” (ale gość ewidentnie wie, że miał to ze sobą)" % G.nm("wio"))
				e.sat -= 0.3})
		m.append({"label": "Zapisz dane i obiecaj odesłanie kurierem (−30 zł)", "cls": "", "cb": func():
			var o := {"txt": "Zapisałeś dane. Jeśli rzecz się znajdzie, hotel wyśle ją kurierem (−30 zł).", "sat": 7.4 + (e.sat - 7.0), "jol": 0, "tags": ["kind", "fair"], "rev": e.items_total - 30}
			finish(e, occ, o, e.total)})
		m.append({"label": "Pobierz kwotę (%s) i powiedz, że nic nie znaleziono" % U.zl(e.total), "cls": "", "cb": func():
			var ok: bool = e.flags.get("called", false) and e.flags.get("says_found", false)
			var o := {"txt": "Rozliczyłeś rachunek.", "sat": (8.2 if ok else 5.0) + (e.sat - 7.0), "jol": 0, "tags": ["fair"], "rev": e.items_total}
			if not ok and e.flags.get("found", false): o.txt += " Rzecz jednak leżała w pokoju. Gość dowie się o tym, jak zadzwoni."
			finish(e, occ, o, e.total)})
		return m

static func _setup_noise(e: Dictionary, occ: Dictionary) -> void:
	var g: Dictionary = e.g
	e.flags["real"] = randf() < 0.55
	e.say = Talk.q(U.fresh("noise", ["{hi}, wymeldowuję się. {mid}ale przez pół nocy nie zmrużył{em|am} oka, bo na piętrze była impreza. Chcę zniżkę.", "{hi}. Rachunek poproszę, ale najpierw uwaga: w nocy hałas za ścianą, nikt nie zareagował. To nie jest hotel, za jaki zapłaci{łem|łam}.", "{hi}, wymeldowuję się. Spać się nie dało. Ktoś do drugiej w nocy śpiewał na korytarzu{tag}."], 2), g)
	e.menu = func():
		if e.pay != null: return G.pay_menu(e)
		var m: Array = []
		m.append({"label": "Sprawdź zapisy z nocy: czy ktoś zgłaszał hałas?", "cls": "", "dis": e.checked, "cb": func():
			e.checked = true
			e.pat -= 6
			G.S.clock += 3
			if e.flags.real: G.say("W księdze zmiany jest wpis o skardze na piętrze o 0:40. Gość ma rację.")
			else: G.say("W księdze zmiany nic o hałasie, portier też nie raportował. Gość mógł przesadzić albo po prostu nie spał.")})
		m.append({"label": "Przeproś i zaproponuj 10%% zniżki (−%s)" % U.zl(e.items_total / 10 + 20), "cls": "", "cb": func():
			var d: int = e.items_total / 10 + 20
			var temp: String = g.get("temp", "calm")
			finish(e, occ, {"txt": "Gość przyjął przeprosiny i zniżkę. Wychodzi spokojniejszy.", "sat": 8.0 + _tmod(temp, "waive"), "jol": 0 if e.flags.real else -1, "tags": ["noise", "kind"], "rev": e.items_total - d, "waive": d, "waive_sure": e.checked and e.flags.real}, e.total - d)})
		m.append({"label": "Przeproś szczerze, bez zniżki", "cls": "", "cb": func():
			var temp: String = g.get("temp", "calm")
			var s: float = 6.0 + _tmod(temp, "firm") + (0.8 if e.flags.real else 0.0)
			finish(e, occ, {"txt": "Gość wysłuchał przeprosin. Nie ucieszył się, ale nie dramatyzuje.", "sat": s, "jol": 0, "tags": ["noise"], "rev": e.items_total}, e.total)})
		m.append({"label": "Powiedz, że ciche godziny są od 22:00 i nic nie słyszałeś", "cls": "danger", "cb": func():
			finish(e, occ, {"txt": "Gość nie wierzy własnym uszom. W opinii na pewno o tym wspomni.", "sat": 2.8, "jol": -1, "tags": ["rude", "noise"], "rev": e.items_total}, e.total)})
		return m
