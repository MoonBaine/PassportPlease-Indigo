class_name Romance
# Wątek biurowy: Arek i Jolanta. Zaproszenia do gabinetu, zastępstwa portierów, plotki, lobbing u Bożeny.
# Ton: komedia biurowa, nic wprost. Ryzyko: plotki Piotra, Bożena, Jolanta wykorzystująca układ.

const CATCH := {"grz": 0.7, "bog": 0.6, "pat": 0.4, "mar": 0.3}
const SATMOD := {"grz": -0.2, "bog": 0.3, "pat": 0.5, "mar": -1.0}
const MISTAKE := {"grz": 0.05, "bog": 0.25, "pat": 0.3, "mar": 0.2}

static func schedule(q: Array) -> void:
	var s: Dictionary = G.S
	if s.day < 2 or s.affair_off: return
	if s.affair >= 1:
		if randf() < 0.55: q.append({"kind": "joloffice", "t": U.ri(780, 1100)})
	elif s.jol >= 55 and s.day >= 3 and s.day - s.jol_decl >= 5 and randf() < 0.35:
		q.append({"kind": "joloffice", "t": U.ri(800, 1100)})

# --- zastępstwo portiera ---------------------------------------------------
static func porter_handle(e: Dictionary) -> bool:
	if "--verbose" in OS.get_cmdline_user_args(): print("PORTER handles ", e.g.name)
	var pk: String = G.S.porter
	var pn: String = D.PORTERS[pk].n
	var room = null
	var best := 99
	for r in G.S.rooms:
		if r.occ != null or r.ooo or r.ready > G.S.clock: continue
		var d: int = D.TYPES[r.type].tier - D.TYPES[e.type].tier
		if d >= 0 and d < best:
			best = d
			room = r
	if room == null: return false
	var iss: Dictionary = e.issue
	if (iss.fraud or iss.k in ["underage"]) and randf() < CATCH[pk]:
		Stay.refuse(e)
		G.toast("%s odesłał podejrzanego gościa (%s)." % [pn, e.g.name])
		return true
	if not e.has("price"):
		e.price = U.r10(float(e.W) * (0.97 if pk != "mar" else 0.9))
		e.deal = true
	e.room = room
	e.sat += SATMOD[pk]
	e.tags.append("porter")
	var slip: bool = randf() < MISTAKE[pk]
	if slip:
		e.sat -= 1.2
		G.S.queue.append({"kind": "porterfix", "t": G.S.clock + U.ri(30, 120), "g": e.g, "room": room.id, "porter": pk})
		G.S.queue.sort_custom(func(a, b): return a.t < b.t)
	Stay.check_in(e)
	G.toast("%s zameldował gościa: %s%s." % [pn, e.g.name, " (coś poszło nie tak, będą kłopoty)" if slip else ""])
	return true

static func porterfix(it: Dictionary) -> Dictionary:
	var g: Dictionary = it.g
	var pn: String = D.PORTERS[it.porter].n
	var e := G.new_enc("special", g)
	e.title = "Reklamacja po zameldowaniu przez portiera"
	e.hint = "Gość wraca do lady. Przy zameldowaniu obsługiwał go %s." % pn
	var what: String = U.pick(["Dostałem klucz do innego pokoju niż na rezerwacji.", "Nikt mi nie powiedział o śniadaniu i godzinach, a w pokoju nie ma wody w czajniku.", "Policzono mi złą cenę przy meldunku.", "Pan portier obiecał mi późniejsze wymeldowanie i teraz nikt o tym nie wie."])
	e.say = "„Przepraszam, ale mam problem. %s”" % what
	e.issue = {"k": "none", "fraud": false}
	e.sat = 5.5
	e.menu = func():
		return [
			{"label": "Przeproś i napraw (drobny gest: −50 zł)", "cls": "good", "cb": func(): G.end(e, {"txt": "Naprawiłeś błąd po zastępstwie. Gość odpuścił.", "sat": 7, "jol": 0, "rev": -50, "no_review": true})},
			{"label": "Zwal winę na portiera", "cls": "", "cb": func(): G.end(e, {"txt": "Gość nie lubi, gdy wytyka się personel przy nim. Naprawione, ale niesmak został.", "sat": 5, "jol": -1, "no_review": true})},
			{"label": "Zbagatelizuj", "cls": "danger", "cb": func(): G.end(e, {"txt": "Gość wyszedł obrażony. Gwiazdki polecą.", "sat": 3, "jol": -2, "tags": ["wait"]})},
		]
	return e

static func gossip(chance: float) -> void:
	var s: Dictionary = G.S
	var p := chance + (0.15 if s.act == 2 else 0.0) + (0.1 if s.rel.pio < 0 else 0.0) - (0.1 if s.rel.pio >= 2 else 0.0)
	if randf() < p:
		s.rumors += 1
		s.rel.boz = clampi(s.rel.boz - 1, -10, 10)
		G.toast("Piotr opowiada na korytarzu, że Dyrektor Sprzedaży ma wyjątkowo dużo „omówień wyników” z recepcjonistą. Plotki: %d." % s.rumors)

# --- spotkanie w gabinecie ---------------------------------------------------
static func office() -> Dictionary:
	if "--verbose" in OS.get_cmdline_user_args(): print("OFFICE aff=", G.S.affair, " rum=", G.S.rumors)
	var s: Dictionary = G.S
	var jn: String = G.nm("jol_short")
	var me: String = G.nm("me_voc")
	var g := Chars.staff_guest("jol", jn + " (Dyrektor Sprzedaży)")
	var e := G.new_enc("special", g)
	e.flags.no_walkout = true
	e.decay = 0.2
	e.issue = {"k": "none", "fraud": false}
	var leave := func(n: int, jol: int, why: String):
		s.cover = n
		s.affair += 1
		s.lobby += 1
		s.last_office = s.day
		gossip(0.25)
		G.end(e, {"txt": why + " Recepcję przejmuje %s." % D.PORTERS[s.porter].n, "jol": jol, "no_review": true})
	if s.affair == 0:
		e.title = "%s: zaproszenie" % jn
		e.hint = "Zadzwoniła z gabinetu. Głos bardziej służbowy niż zwykle."
		e.say = "„Panie %s, mam do omówienia z Panem wyniki. Najlepiej w spokoju, po drugiej stronie korytarza. Może przy kawie. Proszę wpaść.”" % me
		e.menu = func():
			return [
				{"label": "Przyjmij zaproszenie", "cls": "good", "cb": func():
					s.affair = 0
					leave.call(2, 4, "Idziesz do gabinetu. Rozmowa o wynikach trwa dłużej, niż zakładałeś, i wychodzisz z poczuciem, że coś się zmieniło.")},
				{"label": "Odmów grzecznie (dużo pracy)", "cls": "", "cb": func():
					s.jol_decl = s.day
					G.end(e, {"txt": "%s: „Jak Pan woli, panie %s.” Chłodno, ale bez dramatu." % [jn, me], "jol": -2, "no_review": true})},
				{"label": "Odmów stanowczo i zaznacz granice", "cls": "danger", "cb": func():
					s.jol_decl = s.day + 10
					s.affair_off = true
					G.end(e, {"txt": "%s kiwa głową: „Rozumiem. Wracamy do wyników.” Temat zamknięty." % jn, "jol": -3, "no_review": true})}]
		return e
	e.title = "%s prosi do gabinetu" % jn
	e.hint = "Spotkań w „sprawie wyników” jest coraz więcej. Romans: poziom %d, plotki: %d, poparcie u Bożeny: %d." % [s.affair, s.rumors, s.lobby]
	e.say = U.pick(["„Panie %s, mam chwilę. Proszę zajrzeć do mnie na omówienie liczb.”", "„Panie %s, wieczór spokojny, a mam jeszcze kilka rzeczy do omówienia. U mnie.”", "„Panie %s, kolacja służbowa, bo szkoda marnować dobrą okazję. Zapraszam.”"]) % me
	e.menu = func():
		var m: Array = []
		m.append({"label": "Idę (recepcję przejmuje portier)", "cls": "good", "cb": func():
			if s.affair >= 3 and randf() < 0.3:
				G.modal({"title": "%s: prośba" % jn, "text": "%s zniża głos: „Panie %s, mam małą prośbę. W raporcie ceny wyglądają gorzej, niż chciałabym. Jakby to Pan wziął na siebie…”" % [jn, me], "buttons": [
					{"label": "Weź winę na siebie", "cls": "", "cb": func():
						s.boz.alert = mini(s.boz.alert + 2, 5)
						leave.call(3, 5, "Bierzesz wpadkę z cenami na siebie. Jolanta jest wdzięczna, Bożena podejrzliwa.")},
					{"label": "Odmów, to nie moja sprawa", "cls": "danger", "cb": func():
						s.affair = maxi(s.affair - 1, 0)
						G.end(e, {"txt": "Odmówiłeś. %s: „Zapamiętam, panie %s.” Atmosfera robi się chłodna." % [jn, me], "jol": -5, "no_review": true})}]})
				return
			leave.call(2 if randf() < 0.6 else 3, 3, "Spotkanie w gabinecie. %s jest w dobrym nastroju, wspomina o poparciu przy najbliższych zmianach u Bożeny." % jn)})
		if s.act == 2:
			m.append({"label": "Wybadaj ostrożnie jej plany wobec prezesa (haki lub podejrzliwość)", "cls": "", "cb": func():
				if randf() < 0.5: s.ev_jol += 1
				if randf() < 0.5: s.susp += 1
				leave.call(2, 1, "Rozmowa o „przyszłości działu”. Dowiadujesz się czegoś, ale Jolanta też zadaje pytania.")})
		m.append({"label": "Wymówka: za dużo gości", "cls": "", "cb": func(): G.end(e, {"txt": "%s: „No tak, obowiązki.” Zapisuje to w pamięci." % jn, "jol": -2, "no_review": true})})
		m.append({"label": "Zakończ to, zanim będzie za późno", "cls": "danger", "cb": func():
			var pen := -6 if s.affair >= 2 else -3
			s.affair = 0
			s.affair_off = true
			s.lobby = maxi(s.lobby - 2, 0)
			G.end(e, {"txt": "Kończysz to uprzejmie i jasno. %s: „Rozumiem. Ale proszę nie liczyć na taryfę ulgową przy wynikach.”" % jn, "jol": pen, "no_review": true})})
		return m
	return e
