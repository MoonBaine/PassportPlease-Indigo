class_name Campaign
# Kampania: koniec tygodnia (akt I) to rozdroże z kilkoma zakończeniami. Akty II i III są w planie.

static func avg_ratio() -> float:
	var a := 0.0
	for x in G.S.hist: a += x.ratio
	return a / maxi(G.S.hist.size(), 1)

static func raise_score() -> float:
	var v := 0.0
	for p in score_parts(): v += p[1]
	return clampf(v, 0.0, 100.0)

# składniki wyniku awansowego: [opis, punkty]; z tej listy liczy się wynik i budują się objaśnienia dla gracza
static func score_parts() -> Array:
	var s: Dictionary = G.S
	var a: Array = [
		["Zadowolenie %s (maks. 35)" % G.nm("jol_gen"), s.jol * 0.35],
		["Przychód względem planu (maks. 35)", clampf(avg_ratio(), 0.0, 1.4) * 25.0],
		["Ocena hotelu ★ %.2f (od −10 do +15)" % G.rating(), clampf((G.rating() - 7.0) * 8.0, -10.0, 15.0)],
		["Wygrane grupy: %d (po 5)" % s.groups_won, s.groups_won * 5.0],
		["Zapisy do IHG: %d (po 1,5, maks. 9)" % s.signups, minf(s.signups, 6) * 1.5]]
	if s.invest > 0: a.append(["Inwestor", s.invest * 10.0])
	if s.raise_hint > 0: a.append(["Dobre rozmowy z %s" % G.nm("jol_ins"), s.raise_hint * 3.0])
	if s.lobby > 0: a.append(["Poparcie w gabinecie%s" % (" (plotki je zjadły)" if s.rumors >= 3 else ""), minf(s.lobby, 4) * 3.0 if s.rumors < 3 else 0.0])
	return a

static func promo_ok() -> bool:
	return raise_score() >= NEED_PROMO and G.S.jol >= NEED_JOL

static func score_table() -> Array:
	var t: Array = []
	for p in score_parts(): t.append([p[0], "%+.1f" % p[1], "pos" if p[1] > 0.0 else ("neg" if p[1] < 0.0 else "")])
	t.append(["RAZEM", "%d (awans od %d, podwyżka od %d)" % [int(raise_score()), int(NEED_PROMO), int(NEED_RAISE)], "pos" if raise_score() >= NEED_PROMO else ""])
	t.append(["Drugi warunek awansu", "%s %d (co najmniej %d)" % [G.nm("jol_short"), int(G.S.jol), int(NEED_JOL)], "pos" if G.S.jol >= NEED_JOL else "neg"])
	return t

static func show_goal() -> void:
	var t := "Masz %d tygodnie. Awans dostaniesz na koniec tygodnia, gdy uzbierasz %d punktów, a zadowolenie %s wyniesie co najmniej %d. Gdy spadnie do zera, wylatujesz jeszcze tego samego dnia." % [MAX_WEEKS, int(NEED_PROMO), G.nm("jol_gen"), int(NEED_JOL)]
	t += "\nPlotki o Tobie: %d. Od dwóch w górę, gdy %s Cię nie lubi (relacja 0 lub niższa), przeczekanie końca tygodnia kończy się zwolnieniem." % [G.S.rumors, G.nm("boz")]
	if G.S.affair >= 1: t += " Przy romansie w pracy cztery plotki oznaczają skandal i koniec gry."
	G.modal({"title": "Co liczy się do awansu", "text": t, "table": score_table(), "buttons": [{"label": "Zamknij", "cb": func(): pass, "cls": "gold"}]})

const NEED_RAISE := 55.0
const NEED_PROMO := 70.0
const NEED_JOL := 55.0
const MAX_WEEKS := 4

const FRUS := [
	"„Panie %s, nie tym razem. Proszę patrzeć na ADR, nie na portfel.”",
	"„Panie %s, pan to by chciał tylko więcej pieniędzy, a robić nie ma komu.” Bożena podnosi wzrok znad kotków i znowu go opuszcza.",
	"„Panie %s, znowu to samo? Proszę wrócić, jak będą wyniki.” Wracasz na recepcję z uczuciem, że rozmowa była w wersji demo.",
	"„Panie %s, ile można?” Dzwonisz do kolegi z Marriotta, żeby tylko zapytać, jak u nich z rekrutacją.",
]

static func next_week(txt: String, title: String) -> void:
	var s: Dictionary = G.S
	s.frus += 1
	var f: String = FRUS[mini(s.frus - 1, FRUS.size() - 1)] % G.nm("me_voc")
	var mood: String = ["", "Chęci jeszcze są.", "Zaczynasz liczyć, ile to jeszcze tygodni.", "Motywacja: tląca się. Jeszcze jeden tydzień i szukasz ogłoszeń."][mini(s.frus - 1, 3)]
	G.modal({"title": title, "text": txt + "\n\n" + G.nm("jol_short") + ": " + f + "\n\nFrustracja: %d/%d. %s\nZostał tydzień %d z %d." % [s.frus, MAX_WEEKS, mood, s.week + 1, MAX_WEEKS],
		"buttons": [{"label": "Zacznij tydzień %d ▶" % (s.week + 1), "cls": "gold", "id": "nextday", "cb": func():
			G.S.week += 1
			G.S.day += 1
			G.start_day()}]})

static func month_end() -> void:
	var s: Dictionary = G.S
	if scandal():
		ending("scandal")
		return
	var sc := raise_score()
	var jn: String = G.nm("jol_short")
	var b: Array = []
	if promo_ok():
		b.append({"label": "Przyjmij awans", "cls": "gold", "id": "final", "cb": func(): ending("promoted")})
		G.modal({"title": "Koniec miesiąca: rozmowa z %s" % G.nm("jol_ins"), "text": "%s zjawia się przy recepcji z tabletem, bez uprzedzenia. „Panie %s, przejrzałam miesiąc. Liczby się zgadzają. Czas na awans.”\n(Twój wynik: %d, wymagane: %d.)" % [jn, G.nm("me_voc"), int(sc), int(NEED_PROMO)], "buttons": b})
		return
	if s.evidence >= 1: b.append({"label": "Podłóż świnię %s (haki: %d)" % [G.nm("boz_dat"), s.evidence], "cls": "danger", "cb": func(): outcome("intrigue")})
	if s.rel.tad >= 2: b.append({"label": "Sojusz z %s: „on naprawi wszystko”" % G.nm("tad_ins"), "cls": "", "cb": func(): outcome("tadek")})
	b.append({"label": "Złóż wypowiedzenie", "cls": "danger", "id": "final", "cb": func(): ending("quit")})
	G.modal({"title": "Koniec miesiąca: rozmowa z %s" % G.nm("jol_ins"), "text": "%s zjawia się przy recepcji z tabletem. „Panie %s, pan to by chciał tylko więcej pieniędzy, a robić nie ma komu. Awansu nie będzie.”\n(Twój wynik: %d, wymagane: %d. Zadowolenie %s: %d, wymagane: %d.)\nCztery tygodnie, brak perspektyw i rozwoju. Możesz jeszcze zagrać va banque albo odejść." % [jn, G.nm("me_voc"), int(sc), int(NEED_PROMO), G.nm("jol_gen"), int(s.jol), int(NEED_JOL)], "table": score_table(), "buttons": b})

static func scandal() -> bool:
	return G.S.affair >= 1 and G.S.rumors >= (3 if G.S.act == 2 else 4)

static func week_end() -> void:
	var s: Dictionary = G.S
	if scandal():
		ending("scandal")
		return
	if s.act == 2:
		Act2.week_end()
		return
	var rem := ""
	if s.kick > 0:
		var pn := clampf(0.08 * s.kick_risk, 0.0, 0.7) * (0.4 if avg_ratio() >= 1.0 else 1.0)
		if randf() < pn:
			s.jol = clampf(s.jol - 6.0, -20, 100)
			rem += "Remanent: %s zauważyła, że goście chętnie kupują wycieczki „od recepcji” (−6 pkt, Twoje prowizje wynoszą teraz połowę). " % G.nm("jol_short")
			s.kick = int(s.kick * 0.5)
		else:
			rem += "Remanent: nikt nie zauważył Twoich prowizji (%s). " % U.zl(s.kick)
	if s.coffee_debt > 0:
		var avg := 0.0
		for x in s.hist: avg += x.ratio
		avg /= maxi(s.hist.size(), 1)
		if avg >= 1.0:
			rem += "Remanent: %d „darmowych” kaw się nie zgadza, ale %s nie zauważyła, bo hotel zarobił. " % [s.coffee_debt, G.nm("jol_short")]
		else:
			var pen := minf(10.0, 2.0 * s.coffee_debt)
			s.jol = clampf(s.jol - pen, -20, 100)
			rem += "Remanent: %s znalazła %d niepłatnych kaw przy słabych wynikach (−%d pkt). " % [G.nm("jol_short"), s.coffee_debt, int(pen)]
	if s.week >= MAX_WEEKS:
		if rem != "": G.toast(rem)
		month_end()
		return
	var b: Array = []
	b.append({"label": "Stawiam na wyniki i Jolantę", "cls": "good", "cb": func(): outcome("results")})
	if s.evidence >= 1:
		b.append({"label": "Podłóż świnię %s (haki: %d)" % [G.nm("boz_dat"), s.evidence], "cls": "danger", "cb": func(): outcome("intrigue")})
	if s.rel.tad >= 2:
		b.append({"label": "Sojusz z %s: „on naprawi wszystko”" % G.nm("tad_ins"), "cls": "", "cb": func(): outcome("tadek")})
	if not s.raised: b.append({"label": "Poproś %s o podwyżkę (masz %d, wymagane %d)" % [G.nm("jol_acc"), int(raise_score()), int(NEED_RAISE)], "cls": "gold", "cb": func(): outcome("raise")})
	if s.affair >= 1 and s.lobby >= 3:
		b.append({"label": "Poproś %s o poparcie na zastępcę %s (poparcie: %d, plotki: %d)" % [G.nm("jol_acc"), G.nm("boz_gen"), s.lobby, s.rumors], "cls": "gold", "cb": func(): outcome("deputy")})
	b.append({"label": "Poproś o awans (masz %d, wymagane %d; %s %d, wymagane %d)" % [int(raise_score()), int(NEED_PROMO), G.nm("jol_short"), int(s.jol), int(NEED_JOL)], "cls": "gold", "cb": func(): outcome("promo")})
	b.append({"label": "Przeczekaj i nie ruszaj niczego", "cls": "", "cb": func(): outcome("wait")})
	var rel_txt := "%s: %d · %s: %d · %s: %d · %s: %d · %s: %d" % [G.nm("tad"), s.rel.tad, G.nm("wio"), s.rel.wio, G.nm("pio"), s.rel.pio, G.nm("boz"), s.rel.boz, G.nm("fil"), s.rel.fil]
	G.modal({"title": "Koniec tygodnia – rozdroże", "text": rem + "Tydzień %d z %d za Tobą. Zadowolenie %s: %d/100, ocena hotelu ★ %.2f, plotek o Tobie: %d, haków na %s: %d.\nRelacje (−10…+10): %s.\nCo teraz?" % [s.week, MAX_WEEKS, G.nm("jol_gen"), int(s.jol), G.rating(), s.rumors, G.nm("boz_acc"), s.evidence, rel_txt], "table": score_table(), "buttons": b})

static func outcome(path: String) -> void:
	var s: Dictionary = G.S
	match path:
		"results":
			next_week("Stawiasz na wyniki. Tydzień mija bez awansu, ale bez dymu.", "Kolejny tydzień")
		"deputy":
			if s.rumors <= 2 and s.rel.boz >= -3 and s.jol >= 60: ending("deputy_love")
			elif s.rumors >= 3: ending("scandal")
			else: next_week("Jolanta: „Panie Arku, na razie nie mam argumentów, żeby przekonać zarząd. Plotki i Bożena nie pomagają.”", "Poparcie: jeszcze nie")
		"promo":
			if promo_ok(): ending("promoted")
			elif raise_score() >= NEED_PROMO: next_week("Jolanta patrzy w tablet. Punktów wystarcza (%d), ale jej zadowolenie to %d, a potrzeba %d. „Najpierw muszę być Pana pewna.”" % [int(raise_score()), int(s.jol), int(NEED_JOL)], "Awans: jeszcze nie")
			else: next_week("Jolanta patrzy w tablet. Wynik %d, wymagane %d. Awansu nie będzie." % [int(raise_score()), int(NEED_PROMO)], "Awans: jeszcze nie")
		"raise":
			if raise_score() >= NEED_RAISE:
				G.modal({"title": "Podwyżka!", "text": "%s długo patrzyła w tablet. „Panie %s, liczby się zgadzają. Proszę nie traktować tego jako precedensu. I proszę pamiętać: teraz będę oczekiwać więcej.”\nPodwyżka o 400 zł brutto. Od jutra Jolanta bardziej pilnuje wyników (kary ×1,3, wyższe cele) i będzie to wypominać." % [G.nm("jol_short"), G.nm("me_voc")],
					"buttons": [{"label": "Zacznij tydzień %d ▶" % (s.week + 1), "cls": "gold", "id": "nextday", "cb": func():
						G.S.raised = true
						G.S.week += 1
						G.S.day += 1
						G.start_day()}]})
			else: next_week("Jolanta: wynik %d, wymagane %d. Podwyżki nie będzie." % [int(raise_score()), int(NEED_RAISE)], "Podwyżki nie będzie")
		"intrigue":
			var p: float = clampf(0.35 + 0.2 * s.evidence - 0.1 * maxf(0, s.rel.boz) - 0.05 * s.rumors, 0.1, 0.9)
			if randf() < p: ending("boz_out")
			else: ending("intrigue_fail")
		"tadek":
			if s.rel.tad >= 4 and s.evidence >= 1: ending("tadek_reception")
			elif s.jol < 50: ending("tadek_director")
			else: ending("tadek_ally")
		_:
			if s.rumors >= 2 and s.rel.boz <= 0: ending("fired_by_boz")
			elif s.jol >= 55: ending("stay")
			else: ending("plan")

const ENDS := {
	"raise": ["Podwyżka!", "Jolanta długo patrzyła w tablet. „Panie Arku, liczby się zgadzają. Proszę nie traktować tego jako precedensu.” Podwyżka o 400 zł brutto i obietnica rozmowy o awansie."],
	"raise_no": ["Podwyżki nie będzie", "Jolanta: „Panie Arku, pan tylko o tych pieniądzach, też bym chciała dostać podwyżkę. Wróćmy do rozmowy, jak ADR i opinie będą lepsze.” Wychodzisz z pomysłem na kolejny tydzień."],
	"scandal": ["Plotki robią swoje", "Piotr był wszędzie, Bożena wszystko widziała, a Jolanta nagle nie pamięta, że kogokolwiek zapraszała do gabinetu. HR rozmawia z Tobą w cztery oczy. Wychodzisz z kartonem i resztką godności. Piotr macha mopem na pożegnanie."],
	"deputy_love": ["Zastępca Bożeny (z poparciem Jolanty)", "Jolanta przy całym zespole: „Panie Arku, proponuję pana na zastępcę.” Bożena uśmiecha się jak po zjedzeniu cytryny. Wszyscy wiedzą, skąd to poparcie, i wszyscy udają, że nie wiedzą."],
	"a2_numbers": ["Koniec gry: dyrektor hotelu (wyniki)", "Prezes przegląda liczby i długo milczy. „Panie Arku, to Pan jest nowym dyrektorem hotelu.” Jolanta składa wypowiedzenie, nie odrywając oczu od tabletu. Przejmujesz kontrolę nad Hotel Indigo Kraków Old Town."],
	"a2_dirt": ["Koniec gry: dyrektor hotelu (haki)", "Dokumenty robią swoje. Jolanta „przenosi się do centrali” w trybie natychmiastowym, a Ty dostajesz klucze do gabinetu. Piotr już opowiada, jak do tego doszło, w trzech wersjach."],
	"a2_team": ["Koniec gry: dyrektor hotelu (zespół)", "Wiola, Tadek, Piotr i portierzy stają w drzwiach gabinetu prezesa. To jedyny raz, gdy wszyscy się zgadzają. Zostajesz dyrektorem hotelu z poparciem ludzi, którzy naprawdę tu pracują."],
	"a2_love": ["Koniec gry: dyrektor hotelu (wspólny plan)", "Jolanta awansuje do centrali regionu, a Ty zostajesz dyrektorem hotelu. Wszyscy wiedzą, jak do tego doszło, ale nikt nie pyta. Pomiędzy Wami zostaje sporo niedopowiedzeń."],
	"a2_betrayed": ["Zdradzony", "Jolanta w ostatniej chwili poleca prezesowi siebie. „Przykro mi, panie Arku, ale interes to interes.” Zostajesz zastępcą pod jej kierownictwem, bez złudzeń."],
	"a2_fired": ["Zwolniony przez prezesa", "Materiały okazały się zbyt grubymi nićmi. Prezes dzwoni do HR, Jolanta uśmiecha się delikatnie. Odchodzisz z kartonem. Piotr macha mopem."],
	"a2_stuck": ["Zostajesz zastępcą", "Prezes zatrudnia dyrektora z zewnątrz. Zostajesz zastępcą z nową plakietką i starym grafikiem. W szafce czeka wizytówka z innego hotelu."],
	"quit": ["Odchodzisz", "Cztery tygodnie, brak perspektyw i rozwoju. Zdejmujesz plakietkę, kładziesz ją przy kluczach i mówisz „dziękuję”. Piotr macha mopem na pożegnanie. W kieszeni masz już wizytówkę z Wawelu."],
	"fired": ["Zwolniony", "Jolanta spokojnie wyjaśniła, że „to nie jest decyzja osobista, tylko decyzja o RevPAR-ze”. Zostawiasz plakietkę i odchodzisz w stronę Plant."],
	"fired_by_boz": ["Zwolniony przez Bożenę", "Plotki, drobne wpadki i brak sojuszników zrobiły swoje. Bożena podpisała wypowiedzenie, nie odrywając oczu od filmiku z kotkami."],
	"promoted": ["Awans: zastępca kierowniczki recepcji", "Jolanta, przy całym zespole: „Mamy nowego zastępcę.” Bożena klaszcze z uśmiechem, który mówi „pożałujesz”. (Akt II: grafik, ludzie i budżet – w następnej wersji.)"],
	"stay": ["Zostajesz na recepcji", "Jolanta: „Dobra robota. Ale w styczniu chcę zobaczyć lepszy ADR.” To brzmi jak pochwała, więc bierzesz ją."],
	"plan": ["Plan naprawczy", "Dostajesz dokument „Plan poprawy wyników recepcji”, kolejny tydzień zmian i spotkanie z Jolantą w każdy poniedziałek."],
	"boz_out": ["Bożena odchodzi, Ty awansujesz", "Zdjęcia, notatki i dobrze wybrany moment. Bożena „zdecydowała się na nowe wyzwania”, a Ty zostajesz kierownikiem recepcji. Wszyscy udają, że to był przypadek."],
	"intrigue_fail": ["Intryga wyszła na jaw", "Bożena miała więcej sojuszników, niż myślałeś. Zostajesz wezwany do HR-u, a hotel jest za mały, żeby się schować."],
	"tadek_ally": ["Sojusz z Tadkiem", "Tadek zaczyna naprawiać rzeczy, zanim się zepsują. Hotel działa lepiej, a Ty masz najlepszego sojusznika w budynku. Bożena patrzy podejrzliwie."],
	"tadek_director": ["Era Tadka: dyrektor sprzedaży", "Po zmianie warty Tadek zostaje dyrektorem sprzedaży. Pierwsza decyzja: „Ceny? Zawsze takie były, po co zmieniać”. Hotel upada powoli, ale z klimatem."],
	"tadek_reception": ["Era Tadka: kierownik recepcji", "Bożena odchodzi, Tadek przejmuje recepcję. Nikt już niczego nie naprawia, bo „przecież działa”. W lobby pachnie farbą i wiecznością."],
}

static func ending(kind: String) -> void:
	if "--verbose" in OS.get_cmdline_user_args(): print("ENDING ", kind, " act=", G.S.act, " rum=", G.S.rumors)
	var s: Dictionary = G.S
	if s.act == 1 and kind in ["promoted", "deputy_love"]:
		Act2.intro(kind)
		return
	var e: Array = ENDS[kind]
	var tbl: Array = []
	for x in s.hist: tbl.append(["Doba %d (%s)" % [x.day, D.SEASONS[x.season].n], "obł. %d%% · ADR %s · RevPAR %s" % [int(round(x.occ * 100)), U.zl(x.adr), U.zl(x.revpar)], "pos" if x.jolD >= 0 else "neg"])
	G.modal({"title": e[0], "text": e[1] + "\n\nZadowolenie Jolanty: %d/100 · Ocena hotelu: ★ %.2f (%d opinii). Prowizje (Twoje): %s." % [int(s.jol), G.rating(), int(s.rn), U.zl(s.kick)], "table": tbl,
		"buttons": [{"label": "Zagraj ponownie", "cb": func(): G.new_game(), "cls": "gold", "id": "again"}]})
