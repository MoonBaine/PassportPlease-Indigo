class_name Crew
# Nastrój Arka (ukryty, -10..+10) oraz rozmowy z Wiolą i Piotrem losowane z pul.
# Nastrój nie jest nigdzie pokazany: wpływa tylko na to, jakie odpowiedzi dostajesz i jak je przyjmują.

# ---------------- nastrój Arka ----------------
static func mood() -> float:
	return float(G.S.get("mood", 0.0))

static func add(d: float) -> void:
	G.S["mood"] = clampf(mood() + d, -10.0, 10.0)

# -2 fatalny, -1 kiepski, 0 zwykły, 1 dobry, 2 świetny
static func tier() -> int:
	var m := mood()
	if m >= 3.0: return 2
	if m >= 1.0: return 1
	if m <= -3.0: return -2
	if m <= -1.0: return -1
	return 0

static func new_day() -> void:
	G.S["mood"] = mood() * 0.4
	G.S["pio_night"] = false

# wywoływane przy zakończeniu rozmowy z gościem (nie z personelem)
static func after_enc(sat: float, jol: float, err: bool) -> void:
	var d := 0.0
	if sat >= 8.5: d += 0.6
	elif sat >= 7.0: d += 0.2
	elif sat <= 3.0: d -= 1.0
	elif sat <= 5.0: d -= 0.5
	if err: d -= 0.5
	if jol >= 3.0: d += 0.5
	elif jol <= -3.0: d -= 1.0
	add(d)

# czy dana opcja jest dostępna przy obecnym nastroju: [min, max] poziom
static func _ok(opt: Dictionary) -> bool:
	var t := tier()
	return t >= int(opt.get("lo", -2)) and t <= int(opt.get("hi", 2))

# nastrój przesuwa szansę powodzenia zależnie od tonu odpowiedzi
static func _tone_bonus(tone: String) -> float:
	var t := float(tier())
	match tone:
		"warm": return 0.08 * t
		"joke": return 0.1 * t - (0.12 if G.wio_mood() < -0.3 else 0.0)
		"firm": return 0.04 if t < 0 else 0.0
		"sharp": return -0.2 + (0.1 if t <= -1 else 0.0)
		"tired": return 0.1 if t <= -1 else -0.1
		"lazy": return -0.25
	return 0.0

# wybiera do 4 opcji: rdzeń zawsze, resztę losowo spośród pasujących do nastroju
static func _pick_opts(all: Array, maxn: int = 4) -> Array:
	var core: Array = []
	var rest: Array = []
	for o in all:
		if not _ok(o): continue
		if o.get("core", false): core.append(o)
		else: rest.append(o)
	rest.shuffle()
	var out: Array = core.duplicate()
	for o in rest:
		if out.size() >= maxn: break
		out.append(o)
	return out

# ====================================================================
# WIOLA
# ====================================================================
static func _wio_state() -> Dictionary:
	var dirty: int = G.S.rooms.filter(func(r): return G.is_dirty(r)).size()
	return {"n": dirty, "wd": (G.S.day - 1) % 7, "late": G.S.clock >= 960, "rel": int(G.S.rel.wio), "ask": int(G.S.get("wio_ask", 0)), "wm": G.wio_mood()}

# {kind, text}; waga zależy od stanu gry
static func rooms_txt(n: int) -> String:
	if n == 1: return "1 pokój"
	if n % 10 in [2, 3, 4] and not (n % 100 in [12, 13, 14]): return "%d pokoje" % n
	return "%d pokoi" % n

static func _wio_open() -> Dictionary:
	var st := _wio_state()
	var W: String = G.nm("wio")
	var n: int = st.n
	var pool: Array = []   # [waga, kind, tekst]
	pool.append([3.0, "staff", "„Dziś mam dwie dziewczyny mniej: jedna chora, druga ma ‚sprawę rodzinną’. A pokoi do zrobienia %s. Matematykę każdy zna.”" % rooms_txt(maxi(n, 3))])
	pool.append([2.0, "staff", "„Przyszło więcej wymeldowań, niż obiecywała Jolanta. Mam %s i dwie ręce. Jedna już mnie boli.”" % rooms_txt(maxi(n, 3))])
	pool.append([2.0, "staff", "„Powiem to raz, Arek: %s, tyle samo wózków co wczoraj i nikt mi nie podziękował.”" % rooms_txt(maxi(n, 3))])
	pool.append([1.5, "supplies", "„Skończyły się ręczniki frotte i płyn do łazienek. Magazyn pusty, zamówienie przyjdzie dopiero we wtorek. Bo tak.”"])
	pool.append([1.5, "supplies", "„Dziewczyny mówią, że ten nowy płyn do szyb wyżera dłonie. Chcą rękawic albo podwyżki. Rękawice są tańsze.”"])
	pool.append([1.5, "supplies", "„Pralnia oddała pościel z plamami. Połowa idzie do prania drugi raz. Powiedz Jolancie, że nie zdążę z rotacją.”"])
	pool.append([2.0, "found", "„Sprzątałyśmy po wczorajszych gościach i w szufladzie został portfel. Z gotówką. Co z tym robimy, bo ja nie będę tą, która się do tego przyzna.”"])
	pool.append([1.2, "found", "„Dziewczyna z trzeciego piętra znalazła pierścionek za łóżkiem. Duży. Pytam, zanim ktoś go zacznie ‚mieć od zawsze’.”"])
	pool.append([2.0, "mess", "„Pokój po tych wczorajszych wygląda, jakby przeszła przez niego impreza. Będzie dłuższe sprzątanie i nie zrobię go sama.”"])
	pool.append([1.5, "boz", "„Bożena znowu kazała nam sprawdzać pokoje po sobie, a potem sama przejechała palcem po parapecie. Ja ci mówię, ona w tym ma jakiś cel.”"])
	pool.append([1.0, "boz", "„Wiesz, co Bożena dziś zrobiła? Zmieniła grafik. Bez słowa. Jak zawsze, kiedy jest pogodna.”"])
	pool.append([2.0, "prio", "„Jolanta dzwoniła już trzy razy, że ma sprzedać pokoje, które jeszcze nie są gotowe. Wiesz, ile ona ma pojęcia o sprzątaniu? Zero. Zero, Arek.”"])
	pool.append([1.0, "off", "„Mam prośbę, może mniej uciążliwą niż zwykle: w sobotę wyjdę wcześniej, bo wnuki. Dziewczyny wezmą moje pokoje.”"])
	if st.rel >= 2 and st.wm > -0.2:
		pool.append([3.5, "praise", "„Arek, wiesz, że jesteś jedyny na recepcji, który mówi nam dzień dobry? Zapamiętaj to sobie, bo drugi raz tego nie powiem.”"])
		pool.append([2.0, "praise", "„Dziewczyny mówią, że z tobą da się pracować. Ja nic nie mówię, ja tylko powtarzam.”"])
	if st.rel <= -2:
		pool.append([3.0, "grudge", "„No proszę, pan recepcjonista. Zawsze przychodzisz do nas dopiero wtedy, gdy czegoś potrzebujesz, nigdy z dobrą wiadomością.”"])
	if st.ask >= 3:
		pool.append([4.0, "grudge", "„Telefon od ciebie. Piąty? Szósty? Mam sprzątać, czy odbierać?”"])
	if st.late:
		pool.append([2.5, "staff", "„Po czwartej nie rób mi cudów, dziewczyny zaraz kończą. Co jeszcze chcesz, bo ja już widzę klamkę.”"])
	var tot := 0.0
	for p in pool: tot += p[0]
	var r := randf() * tot
	for p in pool:
		r -= p[0]
		if r <= 0.0: return {"kind": p[1], "text": p[2]}
	return {"kind": pool[0][1], "text": pool[0][2]}

# opcja: {l: etykieta, tone, cls, ok: tekst sukcesu, bad: tekst porażki, r: rel, j: Jolanta, room: prio/fast/slow, m: nastrój przy sukcesie, lo/hi: zakres nastroju, core}
static func _wio_opts(kind: String) -> Array:
	var W: String = G.nm("wio")
	var o: Array = []
	match kind:
		"staff":
			o = [
				{"l": "Podziękuj za ciężką pracę i zapytaj, czego potrzebuje", "tone": "warm", "cls": "good", "core": true, "r": 1, "j": 0, "room": "fast", "ok": "%s mruknęła, że „i tak za mało”, ale dostała dwa nowe wózki i trochę szacunku. Od jutra sprząta szybciej." % W, "bad": "%s uznała, że robisz sobie żarty i machnęła mopem w Twoją stronę." % W},
				{"l": "Zapytaj rzeczowo, które pokoje są najpilniejsze", "tone": "biz", "cls": "", "core": true, "r": 0, "j": 1, "room": "prio", "ok": "%s wskazała jeden pokój: „Ten za dziesięć minut, reszta po mojemu.” Konkretna rozmowa, bez ceregieli." % W, "bad": "„Wszystkie są pilne. Nie mów mi, jak mam pracować.”"},
				{"l": "Zażartuj: „To będziesz miała rekord życiowy”", "tone": "joke", "cls": "", "lo": 1, "r": 1, "j": 0, "ok": "%s parsknęła śmiechem (pierwszy raz od tygodnia) i wzięła się do roboty szybciej." % W, "bad": "%s nie śmiała się. Dziewczyny też nie." % W},
				{"l": "Powiedz, że i tak nic z tym nie zrobisz, i wróć do gościa", "tone": "lazy", "cls": "danger", "lo": -2, "hi": 0, "r": -1, "j": -1, "room": "slow", "ok": "Pokoje będą sprzątane wolniej i nikt nie był zaskoczony.", "bad": "Wiola odeszła bez słowa, co u niej jest najgłośniejszą wypowiedzią."},
				{"l": "Odpowiedz: „Jakoś to będzie”", "tone": "lazy", "cls": "danger", "r": -1, "j": -1, "room": "slow", "ok": "%s odeszła w milczeniu. Pokoje będą sprzątane wolniej." % W, "bad": "„Jakoś to będzie? Jakoś to będzie, jak sam weźmiesz wózek.”"},
				{"l": "Zaproponuj, że sam posprzątasz jeden pokój po wymeldowaniu", "tone": "warm", "cls": "good", "lo": 0, "r": 2, "j": 0, "room": "fast", "ok": "%s zamarła z mopem w dłoni. „Ty? Naprawdę?” Poszła powiedzieć dziewczynom. To będzie jej ulubiona opowieść." % W, "bad": "%s: „Dobre chęci. A mnie i tak kto pomoże?”" % W},
			]
		"supplies":
			o = [
				{"l": "Zapisz brakujące rzeczy i obiecaj, że zadzwonisz do magazynu", "tone": "biz", "cls": "good", "core": true, "r": 1, "j": 0, "ok": "„No wreszcie ktoś, kto zapisuje.” Dostawa ma przyjść szybciej.", "bad": "„Zapisałeś? To zapisz jeszcze, że przypomnę ci w piątek.”"},
				{"l": "Zadzwoń do Jolanty i poproś o zamówienie awaryjne", "tone": "biz", "cls": "", "r": 0, "j": -1, "ok": "Jolanta zgodziła się na zamówienie z trzydzieści procent dopłaty. Wiola jest wdzięczna, Jolanta nie.", "bad": "Jolanta: „Wiola ma zapasy na dwa tygodnie, sprawdź.” Wiola zbladła."},
				{"l": "Wyjmij z kasy własne drobne na rękawice dla dziewczyn", "tone": "warm", "cls": "good", "lo": 0, "r": 2, "j": 0, "ok": "„Jesteś szalony. Dobry szalony.” %s opowiada o tym całej zmianie." % W, "bad": "„Nie chcę twoich pieniędzy, chcę, żeby ktoś zrobił to, za co mu płacą.”"},
				{"l": "Rzuć, że wszystko jest w magazynie, tylko trzeba lepiej szukać", "tone": "sharp", "cls": "danger", "lo": -2, "hi": 0, "r": -2, "j": 0, "ok": "„Magazyn jest pusty, ty tylko tego nie widzisz.” Poszła obrażona.", "bad": "„Magazyn jest pusty, ty tylko tego nie widzisz.” Poszła obrażona."},
				{"l": "Zażartuj: „Ręczniki to przesąd. Goście i tak się nie myją”", "tone": "joke", "cls": "", "lo": 1, "r": 1, "ok": "Wiola prychnęła śmiechem. „Dobra, ale nie powtarzaj tego Jolancie.”", "bad": "„Lepiej, żeby tego nie słyszała Bożena.”"},
			]
		"found":
			o = [
				{"l": "Zanieś do depozytu i wpisz do księgi rzeczy znalezionych", "tone": "biz", "cls": "good", "core": true, "r": 1, "j": 1, "ok": "Wszystko zapisane, portfel w sejfie. Gość odbierze albo wróci po to w styczniu. Wiola kiwnęła głową: „Tak się robi.”", "bad": "„Wpisałeś? A kto to będzie pilnował?” Wyszło, że ty."},
				{"l": "Spróbuj odnaleźć gościa po rezerwacji", "tone": "biz", "cls": "", "core": true, "r": 0, "j": 1, "m": 0.4, "ok": "Telefon odebrał od razu. Gość był tak zaskoczony uczciwością, że obiecał dobrą opinię.", "bad": "Telefon milczy. Rezerwacja wskazuje numer, który nie odpowiada."},
				{"l": "Zażartuj: „Podzielimy się, ty bierzesz kartę, ja zdjęcia dzieci”", "tone": "joke", "cls": "", "lo": 1, "r": 0, "j": 0, "ok": "Wiola parsknęła: „Ty zobaczysz, jak cię któregoś dnia usłyszy Bożena.”", "bad": "„Takich żartów to nie rób. Ludzie zostawiają to z zaufaniem.”"},
				{"l": "Powiedz, że to nie jest sprawa recepcji", "tone": "lazy", "cls": "danger", "lo": -2, "hi": 0, "r": -1, "j": -1, "ok": "Wiola schowała portfel do kieszeni fartucha. „Czyli moja.” Nikt nie chce wiedzieć, co z tym zrobi.", "bad": "Wiola westchnęła i poszła. To już będzie jej problem, a potem Twój."},
			]
		"mess":
			o = [
				{"l": "Poproś Piotra, żeby pomógł (wiesz, że chętnie)", "tone": "biz", "cls": "good", "core": true, "r": 1, "j": 0, "room": "fast", "ok": "Piotr pojawił się z wiaderkiem i opowieścią. Pokój będzie szybciej, ale %s słucha o jego życiu przez całe sprzątanie." % W, "bad": "Piotr był „w innym miejscu”, a Wiola została z całym bałaganem."},
				{"l": "Przyznaj, że wymeldowania w tym tygodniu to była masakra", "tone": "warm", "cls": "good", "core": true, "r": 1, "j": 0, "ok": "„No właśnie. Tylko tobie się tłumaczyć nie muszę.” Wiola odpuściła o pół tonu.", "bad": "„To nie masakra, to Wawel po wizycie turystów.”"},
				{"l": "Zapytaj, ile dodatkowych minut potrzebuje, i zablokuj pokój", "tone": "biz", "cls": "", "r": 0, "j": 0, "room": "slow", "ok": "Pokój poczeka dłużej, ale będzie czysty jak operacyjna. Wiola prawie się uśmiechnęła.", "bad": "„Dłużej? A ile tu masz godzin w dobie?”"},
				{"l": "Rzuć: „To nie moja sprawa, sprzątaj”", "tone": "sharp", "cls": "danger", "lo": -2, "hi": 0, "r": -2, "j": -1, "room": "slow", "ok": "Wiola popatrzyła tak, że poczułeś się jak plama na ścianie.", "bad": "Wiola popatrzyła tak, że poczułeś się jak plama na ścianie."},
			]
		"boz":
			o = [
				{"l": "Przyznaj jej rację po cichu: „Też mnie to męczy”", "tone": "warm", "cls": "", "core": true, "r": 2, "j": 0, "ok": "%s kiwnęła głową. Przez chwilę stoicie po tej samej stronie." % W, "bad": "„Nie opowiadaj mi, co cię męczy, bo to Bożena twój szef, nie ja.”"},
				{"l": "Zakończ temat: „Bożena ma swoje powody”", "tone": "biz", "cls": "", "core": true, "r": -1, "j": 1, "ok": "Wiola popatrzyła na Ciebie, jakbyś ją zdradził. W sumie trochę tak.", "bad": "„Powody? Spytaj ją o te kotki, ciekawe, jakie ma powody.”"},
				{"l": "Zażartuj: „Bożena kontroluje parapety, żeby nikt nie zauważył jej kotków”", "tone": "joke", "cls": "", "lo": 1, "r": 1, "j": -1, "ok": "Wiola omal się nie zakrztusiła. „Nie powtarzaj tego głośno.”", "bad": "„Jeszcze usłyszy. Z tobą zawsze coś jest.”"},
				{"l": "Powiedz, że masz własne problemy i nie wnikasz", "tone": "tired", "cls": "", "lo": -2, "hi": -1, "r": 0, "j": 0, "ok": "Wiola westchnęła: „Rozumiem. To nie jest łatwy dzień dla nikogo.”", "bad": "„Własne problemy. Wszyscy mamy.” Wyszła."},
			]
		"prio":
			o = [
				{"l": "Poproś o priorytet dla konkretnego pokoju", "tone": "biz", "cls": "", "core": true, "r": -1, "j": 1, "room": "prio", "ok": "Pokój będzie gotowy za 10 minut. %s: „Ale to nie znaczy, że ktoś mi coś odpuści!”" % W, "bad": "„Priorytet? A reszta to co, widmo?” Ten jeden pokój i tak będzie szybciej."},
				{"l": "Obiecaj, że wesprzesz ją u Jolanty, jeśli pokoje będą spóźnione", "tone": "warm", "cls": "good", "core": true, "r": 1, "j": 0, "room": "fast", "ok": "Wiola popatrzyła zdziwiona. „Obiecujesz?” Zapisała to w głowie, sprząta szybciej.", "bad": "„Obiecywać to ty możesz Jolancie. Ona ci uwierzy.”"},
				{"l": "Zażartuj: „Jolanta sprzątałaby jedną ręką, drugą liczyła RevPAR”", "tone": "joke", "cls": "", "lo": 1, "r": 1, "j": -1, "ok": "Wiola się zaśmiała. „RevPAR… ja ci dam RevPAR.”", "bad": "„Nie rób sobie żartów z szefowej. Szefowa się tego nauczy.”"},
				{"l": "Powiedz: „Jolanta ma rację, trzeba szybciej”", "tone": "sharp", "cls": "danger", "r": -2, "j": 2, "room": "fast", "ok": "Wiola odeszła z miną kogoś, kto zapamiętał. Dziewczyny pracują szybciej, ale z zaciśniętymi zębami.", "bad": "„Ma rację? To wejdź i sprzątaj.”"},
			]
		"off":
			o = [
				{"l": "Zgódź się, ułożysz jakoś zmianę", "tone": "warm", "cls": "good", "core": true, "r": 2, "j": -1, "ok": "„Dziękuję. Zapamiętam to.” Wiola mówi to po raz pierwszy w życiu.", "bad": "„Dobra. A potem powiesz, że to ja zostawiłam hotel.”"},
				{"l": "Odmów: sobota to najgorszy dzień", "tone": "firm", "cls": "", "core": true, "r": -2, "j": 1, "ok": "Wiola zacisnęła usta. „Rozumiem. Będę pamiętać.”", "bad": "„W takim razie to ty weź moje pokoje.”"},
				{"l": "Zaproponuj wyjście o 15:00 w zamian za jej priorytety dziś", "tone": "biz", "cls": "", "r": 1, "j": 0, "room": "fast", "ok": "„Umowa.” Wiola pracuje jak szalona, a Ty masz więcej pokoi.", "bad": "„Przetargi to sobie rób z Jolantą.”"},
			]
		"praise":
			o = [
				{"l": "Odpowiedz: „Bo wy robicie tu najcięższą robotę”", "tone": "warm", "cls": "good", "core": true, "r": 1, "j": 0, "m": 0.8, "ok": "Wiola zmieszana poprawiła fartuch. Dostałeś kawę, której nikt nie widział, jak nalewała.", "bad": "„Tylko nie lukruj, bo mi się robi niedobrze.”"},
				{"l": "Zapytaj, czy pokój na priorytet to za dużo", "tone": "biz", "cls": "", "core": true, "r": -1, "j": 1, "room": "prio", "ok": "„Wiedziałam. Zawsze o coś.” Ale pokój idzie na priorytet.", "bad": "„Wiedziałam, że to była taktyka.”"},
				{"l": "Zażartuj: „Powiem Bożenie, że masz dobre serce”", "tone": "joke", "cls": "", "lo": 1, "r": 1, "j": 0, "m": 0.5, "ok": "„Nie waż się!” Śmieje się razem z tobą.", "bad": "„Bożena nie musi wiedzieć nic o moim sercu.”"},
				{"l": "Podziękuj krótko i wróć do pracy", "tone": "biz", "cls": "", "r": 0, "j": 0, "ok": "Wiola kiwnęła głową. Tyle wystarczy.", "bad": "„Krótko dziękujesz. Krótko pamiętam.”"},
			]
		"grudge":
			o = [
				{"l": "Przeproś za telefony i zapytaj, jak może jej pomóc", "tone": "warm", "cls": "good", "core": true, "r": 2, "j": 0, "m": 0.3, "ok": "Wiola przez chwilę milczała. „Ludzie rzadko przepraszają. Dobra, mów.”", "bad": "„Przepraszać każdy umie. Dwie godziny temu przepraszałeś też.”"},
				{"l": "Powiedz rzeczowo, czego potrzebujesz, i nie zawracaj głowy", "tone": "biz", "cls": "", "core": true, "r": 0, "j": 1, "room": "prio", "ok": "Wiola burknęła, ale zrobiła swoje.", "bad": "„Rzeczowo? Rzeczowo to ja mam pokój numer trzysta pięć.”"},
				{"l": "Odpowiedz ostro: „Ty sprzątasz, ja sprzedaję, takie są zasady”", "tone": "sharp", "cls": "danger", "lo": -2, "hi": 0, "r": -2, "j": 0, "room": "slow", "ok": "Wiola popatrzyła na Ciebie, jakbyś zapomniał, kto trzyma klucze do magazynu.", "bad": "Wiola popatrzyła na Ciebie, jakbyś zapomniał, kto trzyma klucze do magazynu."},
				{"l": "Zażartuj: „Odbierasz, bo telefon wibruje, a ja się boję”", "tone": "joke", "cls": "", "lo": 1, "r": 1, "j": 0, "ok": "Wiola zaśmiała się mimo woli. „Dobra, tym razem ci odpuszczam.”", "bad": "„Nie jestem w nastroju. Ani dzisiaj, ani w ogóle.”"},
			]
		_:
			o = [{"l": "Podziękuj i wróć do gościa", "tone": "biz", "cls": "", "core": true, "r": 0, "j": 0, "ok": "Wiola kiwnęła głową.", "bad": "Wiola wzruszyła ramionami."}]
	return o

static func _wio_rooms(mode: String) -> void:
	var S: Dictionary = G.S
	match mode:
		"prio":
			var best = null
			for r in S.rooms:
				if r.occ == null and r.ready > S.clock and (best == null or r.ready < best.ready): best = r
			if best != null: best.ready = S.clock + 10
		"fast":
			for r in S.rooms:
				if r.occ == null and r.ready > S.clock: r.ready = maxi(S.clock + 10, r.ready - 20)
		"slow":
			for r in S.rooms:
				if r.occ == null and r.ready > S.clock: r.ready += 25

static func wiola() -> Dictionary:
	var g: Dictionary = Chars.staff_guest("wio", G.nm("wio") + " (HSK)")
	var e := G.new_enc("special", g)
	var op := _wio_open()
	e.title = "%s z housekeepingu" % G.nm("wio")
	e.hint = U.fresh("wio_hint", ["Wiecznie zmęczona i wiecznie niezadowolona. Pracuje za trzy.", "Wózek zaparkowany krzywo, wzrok jak laser.", "Pachnie środkiem do szyb i dezaprobatą.", "Zatrzymała się przy ladzie, choć miała nie mieć czasu."], 3)
	e.say = op.text
	e.flags.no_walkout = true
	e.issue = {"k": "none", "fraud": false}
	e.flags["kind"] = op.kind
	e.flags["opts"] = _pick_opts(_wio_opts(op.kind))
	e.menu = func():
		var items: Array = []
		for opt in e.flags.opts:
			items.append({"label": opt.l, "cls": opt.get("cls", ""), "cb": func(): _wio_resolve(e, opt)})
		return items
	return e

static func _wio_resolve(e: Dictionary, opt: Dictionary) -> void:
	var S: Dictionary = G.S
	var st := _wio_state()
	var p: float = clampf(0.55 + 0.05 * st.rel + 0.2 * st.wm + _tone_bonus(opt.tone), 0.08, 0.95)
	var good: bool = randf() < p
	var r: int = int(opt.get("r", 0))
	var j: int = int(opt.get("j", 0))
	var txt: String
	if good:
		txt = str(opt.ok)
		if opt.has("room"): _wio_rooms(opt.room)
		add(float(opt.get("m", 0.2)) if r >= 0 else 0.3)
		if opt.get("r", 0) < 0 and opt.tone == "sharp": add(0.3)
	else:
		txt = str(opt.bad)
		r = mini(r, 0) - 1
		j = mini(j, 0)
		add(-0.6)
	G.end(e, {"txt": txt, "jol": j, "rel": {"wio": r}, "no_review": true})

# ====================================================================
# PIOTR
# ====================================================================
const P_STORY := [
	"Arku, w rzeczywistości wczoraj w 305 goście zostawili pod łóżkiem dwanaście puszek po piwie, a w wannie coś, czego nawet nie umiem nazwać!",
	"Słuchaj, Arku, pani z 212 ponoć wyprała w umywalce cały garnitur męża i powiesiła go na lampie. W rzeczywistości na tej Edisona!",
	"Arku, był tu kiedyś taki jeden, co obsrał łóżko. Całe. W rzeczywistości do tej pory mam sny.",
	"W 208 zostawili pizzę w szafie na tydzień, Arku. Szafa jeszcze pachnie. Dla mnie to wyzwanie zawodowe!",
	"Dziś rano w 301 ktoś ściągnął pościel i zrobił z niej namiot, Arku. Z poduszkami jako ścianami!",
	"Wiesz, że w minibarze potrafią chować skarpetki, Arku? W rzeczywistości skarpetki! W minibarze!",
	"Ten pan z Niemiec wyszedł o szóstej i zostawił w łazience cały zestaw do golenia i napis na lustrze pastą do zębów, Arku.",
	"Goście z wieczoru kawalerskiego zamówili tort i rozmazali go na ścianie, Arku. Cegła nie lubi kremu, ja mówię!",
	"Kiedyś ktoś zostawił w pokoju żywego kraba, Arku. W Krakowie! W rzeczywistości kraba!",
	"A Bożena znowu przy kasie ogląda filmiki z kotami, Arku. Tylko ja nic nie mówię.",
	"Arku, w rzeczywistości zepsuły się te nowe odkurzacze, bo ktoś je włączył w mokrym lobby. Nie ja, ale ktoś.",
	"Słuchaj, Arku, w 314 ktoś wstawił do lodówki pojemnik z czymś, co się rusza. Zostawiłem. Nie będę się mieszał.",
	"Arku, mówię ci, wczoraj była taka awantura o ręczniki, że Wiola do dziś nie mówi do Marcinka. W rzeczywistości to było o szlafrok.",
	"Pamiętasz tego pana z żółtą walizką, Arku? W rzeczywistości w niej były dwa dywany. Dwa dywany, Arku!",
	"Powiem ci, Arku, że tej wiosny w tej toalecie na dole było więcej historii niż w całym Wawelu.",
	"W 112 gość zostawił po sobie obraz. Obraz, Arku. Wisi teraz w magazynie, bo nikt nie wie, czyj.",
]
const P_COFFEE := [
	"Arku, zrobiłbyś mi kawusi? Z mlekiem, jak zawsze. W rzeczywistości od rana nic nie piłem, tylko wodę z mopa.",
	"Oj, Arku, zrobiłbyś mi kawusi? Dziś mi cały dzień się trzęsą ręce, a to przecież chodzi o szlachetną sprawę.",
	"Arku, jak tam ekspres? Zrobiłbyś kawusi starszemu koledze, co ma kolana jak stary Wawel?",
	"Słuchaj, Arku, dziś mam taki dzień, że bez kawusi nie umyję nawet klamki. Zrobiłbyś?",
	"Arku, kawusia by mi się przydała. W rzeczywistości mam nawet swój kubek, tylko go nikt nie umył.",
]
const P_EVE := [
	"Arku, jeszcze doczyszczam lobby, bo wieczorem goście wchodzą i brudzą. W rzeczywistości to jest najlepszy czas na doczyszczanie.",
	"Przepraszam, że przeszkadzam, Arku. Wieczorem zawsze mi się chce jeszcze przetrzeć klamki. Taki mam zwyczaj.",
	"Arku, widzisz, że tu trochę kapie z sufitu? W rzeczywistości to nie z sufitu, to ja za mocno wyżymałem mop.",
	"Słuchaj, Arku, zostałem po godzinach, bo jeszcze toaleta na dole nie ma takiego połysku, jak chcę. Nie przeszkadzam?",
]
const P_NIGHT := [
	"Arku, nie mogłem spać, to przyszedłem doczyścić toaletę na dole. W rzeczywistości ona jest już czysta, ale tak mi lepiej.",
	"Cześć, Arku. Wiesz, o tej porze lobby ma taki spokój, że aż szkoda go nie wyszorować. W rzeczywistości wyszorowałem już dwa razy.",
	"Arku, nie odzywam się, ja tylko doczyszczam. W rzeczywistości mam taki zwyczaj, że w nocy mi się chce.",
	"Arku, ty też nie śpisz? To dobrze. W rzeczywistości mam ci coś ważnego do powiedzenia o wczorajszej zmianie.",
]
const P_DAWN := [
	"Arku, wcześnie, co? Ja zawsze przychodzę, zanim zrobi się jasno. W rzeczywistości lobby wtedy najładniej pachnie.",
	"Dzień dobry, Arku! Wpadłem jeszcze przed szóstą, bo coś mnie tknęło. W rzeczywistości klamki wymagają polerowania o tej porze.",
	"Arku, o świcie to ja jestem królem tego hotelu. Zostawisz mnie z mopem i będzie dobrze.",
]

static func piotr_band() -> String:
	var c: int = G.S.clock
	if c >= 1380 or c < 450: return "night"
	if c < 540: return "dawn"
	if c >= 1230: return "eve"
	return "day"

# zaczyna odwiedziny Piotra przy ladzie: dobór rodzaju i tekstu zależnie od pory dnia
static func piotr_start() -> void:
	var s: Dictionary = G.S
	s.piotr_active = true
	s.today.piotr_n += 1
	var band := piotr_band()
	var r := randf()
	var kind := "story"
	var intro := "%s stanął przy ladzie i mówi" % G.nm("pio")
	var quote := ""
	match band:
		"night":
			kind = "clean" if r < 0.7 else ("coffee" if r < 0.88 else "story")
			intro = "%s, który o tej porze dawno powinien spać, pojawił się z wiaderkiem i mówi" % G.nm("pio")
			add(-1.2)
			s["pio_night"] = true
		"dawn":
			kind = "clean" if r < 0.55 else ("coffee" if r < 0.8 else "story")
			intro = "%s zjawił się o świcie, bo „tak ma zwyczaj”, i mówi" % G.nm("pio")
			add(-0.8)
		"eve":
			kind = "clean" if r < 0.45 else ("coffee" if r < 0.65 else "story")
			intro = "%s z mopem wynurzył się z zaplecza i mówi" % G.nm("pio")
			add(-0.4)
		_:
			kind = "coffee" if r < 0.25 else "story"
	match kind:
		"coffee": quote = U.fresh("p_coffee", P_COFFEE, 3)
		"clean":
			quote = U.fresh("p_" + band, P_NIGHT if band == "night" else (P_DAWN if band == "dawn" else P_EVE), 2)
		_:
			quote = U.fresh("p_story", P_STORY, 8)
	s["piotr_kind"] = kind
	s["piotr_story"] = quote
	s["piotr_intro"] = intro

static func piotr_banner() -> String:
	var s: Dictionary = G.S
	return "%s: „%s” Nie możesz obsługiwać gościa, dopóki go nie spławisz (gość traci cierpliwość 2× szybciej)." % [s.get("piotr_intro", G.nm("pio") + " opowiada"), s.get("piotr_story", "")]

static func _pio_opts(kind: String) -> Array:
	var P: String = G.nm("pio")
	var o: Array = []
	match kind:
		"coffee":
			o = [
				{"l": "Zrób mu tę kawusię", "tone": "warm", "cls": "good", "core": true, "r": 1, "pat": 6, "coffee": true, "m": -0.1, "ok": "%s odszedł zadowolony. „W rzeczywistości to najlepsza kawa w hotelu.”" % P, "bad": "%s wypił kawę, ale i tak został przy ladzie na jeszcze jedną historię." % P},
				{"l": "Powiedz: „Zrobię, jak skończę z gościem”", "tone": "biz", "cls": "", "core": true, "r": 0, "pat": 3, "pend": true, "ok": "%s zgodził się czekać. Wróci za chwilę, nie zapomni." % P, "bad": "%s obraził się na „potem”." % P},
				{"l": "Zażartuj: „Ekspres jest tam, Piotrze, nie gryzie”", "tone": "joke", "cls": "", "lo": 1, "r": 0, "pat": 4, "m": 0.4, "ok": "%s pokręcił głową i poszedł sam. „Z tobą to człowiek ma wszystko pod kontrolą.”" % P, "bad": "%s: „Żarty, żarty… a ja tu głodny.”" % P},
				{"l": "Zaproponuj układ: kawa za plotkę o Bożenie", "tone": "warm", "cls": "", "lo": 0, "r": 1, "pat": 8, "coffee": true, "ev": 0.4, "ok": "%s mrugnął okiem: „Wiesz, że ja nie plotkuję. Ale w rzeczywistości…”" % P, "bad": "%s wypił kawę i milczał jak grób. Zero plotek." % P},
				{"l": "Odpowiedz: „Zrób sobie sam, nie jestem Twoim baristą”", "tone": "sharp", "cls": "danger", "lo": -2, "hi": 0, "r": -2, "pat": 2, "m": 0.4, "ok": "%s odszedł urażony. W rzeczywistości kawy się nie doczekał." % P, "bad": "%s został i pochylił się nad ladą. „Z tobą to człowiek się nie dogada.”" % P},
				{"l": "Powiedz stanowczo, że masz gości", "tone": "firm", "cls": "danger", "r": -1, "pat": 2, "ok": "%s odszedł z urażoną miną." % P, "bad": "%s urażony zostaje i opowiada, że kiedyś to były czasy." % P},
			]
		"clean":
			o = [
				{"l": "Podziękuj, że o tej porze jeszcze dba o hotel", "tone": "warm", "cls": "good", "core": true, "r": 1, "pat": 6, "clean": true, "m": 0.1, "ok": "%s promienieje. Lobby będzie świeciło, a on opowiada o tym do końca zmiany." % P, "bad": "%s dziękuje, ale zostaje na „jeszcze jedną sprawę”." % P},
				{"l": "Poproś o deep cleaning toalety na dole", "tone": "biz", "cls": "", "core": true, "r": 1, "pat": 3, "deep": true, "ok": "Gotowe.", "bad": "%s zniknął, ale zaraz wróci z historią o płytkach." % P},
				{"l": "Poproś, żeby poszedł do domu, bo jest późno", "tone": "firm", "cls": "", "r": 0, "pat": 4, "m": 0.2, "ok": "%s zgodził się, ale z miną, jakby wyrzucali go z pracy." % P, "bad": "%s: „W rzeczywistości dom mnie nie chce.” Został." % P},
				{"l": "Zażartuj: „Jolanta zaraz zrobi ci etat całodobowy”", "tone": "joke", "cls": "", "lo": 1, "r": 1, "pat": 4, "m": 0.3, "ok": "%s się roześmiał: „Etat? Ja bym wziął. W rzeczywistości jestem na to za stary.”" % P, "bad": "%s zbladł: „Nie mów jej. Ona jest w stanie to zrobić.”" % P},
				{"l": "Rzuć: „Piotr, jest noc. Idź spać”", "tone": "sharp", "cls": "danger", "lo": -2, "hi": 0, "r": -1, "pat": 2, "m": 0.3, "ok": "%s wzruszył ramionami i poszedł. Mop zostawił." % P, "bad": "%s został i opowiada o życiu, które nie jest już takie jak kiedyś." % P},
			]
		_:
			o = [
				{"l": "Wysłuchaj jego historii do końca", "tone": "warm", "cls": "", "core": true, "r": 1, "pat": 14, "m": 0.0, "listen": true, "ok": "%s opowiedział wszystko ze szczegółami i odszedł szczęśliwy. Gość czekał." % P, "bad": "%s opowiedział wszystko i zaczął od nowa. Gość czeka jeszcze dłużej." % P},
				{"l": "Daj mu kawę i zagadaj: „Wpadnij później, pogadamy”", "tone": "warm", "cls": "", "core": true, "r": 1, "pat": 8, "coffee": true, "ok": "%s odszedł zadowolony. Kawa zrobiła robotę." % P, "bad": "%s wypił kawę i został z nowym wątkiem." % P},
				{"l": "Powiedz stanowczo, że masz gości", "tone": "firm", "cls": "danger", "core": true, "r": -1, "pat": 2, "ok": "%s odszedł obrażony." % P, "bad": "%s urażony zostaje i opowiada, że kiedyś to były czasy." % P},
				{"l": "Zażartuj: „Nagraj to na dyktafon, posłucham w przerwie”", "tone": "joke", "cls": "", "lo": 1, "r": 0, "pat": 4, "m": 0.4, "ok": "%s się roześmiał: „W rzeczywistości dyktafon mam. Tylko zapomniałem baterii.”" % P, "bad": "%s: „Dyktafon! Nowoczesność!” Został na pół godziny." % P},
				{"l": "Powiedz, że chętnie posłuchasz po zmianie", "tone": "warm", "cls": "", "lo": 0, "r": 1, "pat": 3, "ok": "%s odszedł szczęśliwy, bo ktoś w ogóle chce słuchać." % P, "bad": "%s pokiwał głową, ale został, żeby streścić." % P},
				{"l": "Westchnij: „Piotr, dziś naprawdę nie dam rady”", "tone": "tired", "cls": "", "lo": -2, "hi": -1, "r": 0, "pat": 3, "m": 0.3, "ok": "%s ścichł: „Dobrze, Arku. W rzeczywistości dziś wszyscy są zmęczeni.”" % P, "bad": "%s: „Ja też, ale to nie powód, żeby nie gadać.”" % P},
				{"l": "Rzuć: „Piotr, nikogo to nie obchodzi”", "tone": "sharp", "cls": "danger", "lo": -2, "hi": -1, "r": -2, "pat": 2, "m": 0.5, "ok": "%s zamilkł. Takie wspomnienia zostają." % P, "bad": "%s: „Mnie obchodzi!” I mówi dalej." % P},
				{"l": "Zapytaj ostrożnie, co słychać u Bożeny", "tone": "warm", "cls": "", "lo": 0, "r": 0, "pat": 12, "ev": 0.5, "ok": "%s ściszył głos: „W rzeczywistości kto nie ogląda kotków, ten nie żyje.”" % P, "bad": "%s zaczął opowiadać o Tobie. Ciekawe, co mówi, jak Cię tu nie ma." % P},
			]
	return o

static func piotr_menu() -> Array:
	var s: Dictionary = G.S
	var opts: Array = _pick_opts(_pio_opts(String(s.get("piotr_kind", "story"))), 4)
	var items: Array = []
	for opt in opts:
		items.append({"label": opt.l, "cls": opt.get("cls", ""), "cb": func(): _pio_resolve(opt)})
	return items

static func _pio_deep() -> void:
	var s: Dictionary = G.S
	var n: int = int(s.get("pio_deep", 0)) + 1
	s["pio_deep"] = n
	var dirty: bool = s.lobby_dirty
	var P: String = G.nm("pio")
	if n == 1 or (n == 2 and dirty):
		s.rel.pio = clampi(s.rel.pio + 1, -10, 10)
		s.lobby_dirty = false
		G.toast("%s pobiegł z mopem. Szczęśliwy człowiek." % P)
	elif n == 2:
		s.lobby_dirty = false
		G.toast("%s: „Przecież dopiero co szorowałem… no dobra, jeszcze raz.” Westchnął, ale poszedł." % P)
	elif n == 3:
		s.rel.pio = clampi(s.rel.pio - 1, -10, 10)
		s.lobby_dirty = false
		G.toast("%s: „Trzeci raz dzisiaj?! Bez przesady, mam też inne obowiązki.” Poszedł, ale z miną obrażonej królowej." % P)
	else:
		s.rel.pio = clampi(s.rel.pio - 2, -10, 10)
		G.toast("%s: „Nie! Dość! Toaleta jest czysta, a ja nie jestem Twoim służącym.” Nie ruszył palcem." % P)

static func _pio_resolve(opt: Dictionary) -> void:
	var s: Dictionary = G.S
	var rel: int = int(s.rel.pio)
	var p: float = clampf(0.62 + 0.04 * rel + _tone_bonus(opt.tone) + (0.12 if opt.tone == "firm" and rel < 0 else 0.0), 0.1, 0.95)
	if opt.tone == "firm": p = clampf(0.6 + _tone_bonus("firm"), 0.2, 0.9)
	var good: bool = randf() < p
	var P: String = G.nm("pio")
	if G.E != null: G.E.pat -= float(opt.get("pat", 4))
	if not good:
		s.rel.pio = clampi(s.rel.pio + mini(int(opt.get("r", 0)), 0) - 1, -10, 10)
		if G.E != null: G.E.pat -= 4.0
		add(-0.4)
		G.toast(str(opt.bad))
		G.changed.emit()
		return
	s.piotr_active = false
	s.rel.pio = clampi(s.rel.pio + int(opt.get("r", 0)), -10, 10)
	var mm := float(opt.get("m", 0.0))
	if opt.get("listen", false): mm = 0.3 if tier() >= 1 else -0.4
	add(mm)
	if opt.get("coffee", false): G.coffee_given()
	if opt.get("clean", false): s.lobby_dirty = false
	if opt.get("pend", false): s.piotr_pending = true
	if opt.get("deep", false):
		_pio_deep()
	else:
		var txt := str(opt.ok)
		if randf() < float(opt.get("ev", 0.0)) and s.evidence < 5:
			s.evidence += 1
			txt += " Masz haka na Bożenę."
		G.toast(txt)
	G.changed.emit()
