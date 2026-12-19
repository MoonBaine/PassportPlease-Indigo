class_name Talk
# Powitania gości: całość po polsku, a cudzoziemcy wplatają charakterystyczne słówka
# ("mate", "madre mía", "mamma mia", "mon dieu"...). Nie tłumaczymy całych wypowiedzi.

const FOREIGN := {
	"GB": {"hi": ["Evening", "Hiya", "Alright", "Good evening", "Hello there"],
		"tag": [", mate", ", love", ", cheers", ", lovely", ", mate, cheers"],
		"mid": ["Cheers", "Brilliant", "Right", "Lovely", "Bloody hell"]},
	"US": {"hi": ["Hey", "Hi there", "Howdy", "Hey man", "Good evening"],
		"tag": [", man", ", buddy", ", awesome", ", you know", ", okay"],
		"mid": ["Awesome", "Okay", "Dude", "Man", "Alright"]},
	"DE": {"hi": ["Guten Abend", "Hallo", "Guten Tag", "Servus"],
		"tag": [", ja?", ", genau", ", bitte", ", ne"],
		"mid": ["Also", "Ja", "Genau", "Na ja", "Gott sei Dank"]},
	"IT": {"hi": ["Buonasera", "Ciao", "Salve", "Buongiorno"],
		"tag": [", grazie", ", prego", ", va bene", ", capito"],
		"mid": ["Allora", "Mamma mia", "Dai", "Perfetto", "Madonna"]},
	"FR": {"hi": ["Bonsoir", "Bonjour", "Salut", "Bonjour monsieur"],
		"tag": [", voilà", ", s'il vous plaît", ", merci", ", hein"],
		"mid": ["Alors", "Voilà", "Mon dieu", "Écoutez", "Zut"]},
	"ES": {"hi": ["¡Hola!", "Buenas tardes", "¡Buenas!", "Buenas noches"],
		"tag": [", ¿sí?", ", gracias", ", amigo", ", vale", ", hombre"],
		"mid": ["Madre mía", "Vale", "Hombre", "Claro", "Ay, Dios mío"]},
	"UA": {"hi": ["Dobryj den'", "Dobryj večir", "Dobryj vechir"],
		"tag": [", dyakuyu", ", bud' laska", ", dyakuyu duže"],
		"mid": ["Nu", "Dobre", "Tak", "Ot"]},
	"IN": {"hi": ["Namaste", "Hello sir", "Good evening sir"],
		"tag": [", sir", ", ji", ", no problem", ", theek hai"],
		"mid": ["Accha", "Arre", "Yaar", "Theek hai", "Basically"]},
}

# ---------- narzędzia ----------
static func nights_txt(n: int) -> String:
	if n == 1: return "1 noc"
	if n % 10 in [2, 3, 4] and not (n % 100 in [12, 13, 14]): return "%d noce" % n
	return "%d nocy" % n

static func hi(g: Dictionary) -> String:
	var nat: String = g.get("nat", "PL")
	var c: int = G.S.clock
	var pl: Array = ["Dzień dobry", "Dzień dobry", "Witam", "Dobry"] if c < 1020 else ["Dobry wieczór", "Dobry wieczór", "Witam", "Dobry"]
	if c < 600: pl = ["Dzień dobry", "Dzień dobry", "Witam"]
	if nat == "PL" or not FOREIGN.has(nat) or randf() < 0.22: return U.pick(pl)
	return U.pick(FOREIGN[nat].hi)

static func tag(g: Dictionary) -> String:
	var F: Dictionary = FOREIGN.get(g.get("nat", "PL"), {})
	if F.is_empty() or randf() > 0.55: return ""
	return U.pick(F.tag)

static func mid(g: Dictionary) -> String:
	var nat: String = g.get("nat", "PL")
	var F: Dictionary = FOREIGN.get(nat, {})
	if F.is_empty() or randf() > 0.5: return ""
	if nat == "ES" and randf() < 0.55: return "Sí, "
	return U.pick(F.mid) + ", "

# rozwija {hi} {tag} {mid}, własne zmienne oraz formy płci {em|am}
static func render(t: String, g: Dictionary, vars: Dictionary = {}) -> String:
	t = t.replace("{hi}", hi(g)).replace("{tag}", tag(g)).replace("{mid}", mid(g))
	for k in vars:
		t = t.replace("{%s}" % k, str(vars[k]))
	var fem: bool = g.get("fem", false)
	var re := RegEx.new()
	re.compile("\\{([^{}|]*)\\|([^{}]*)\\}")
	while true:
		var m := re.search(t)
		if m == null: break
		t = t.substr(0, m.get_start()) + (m.get_string(2) if fem else m.get_string(1)) + t.substr(m.get_end())
	for bad in ["!.", "!,", "!!", "?.", "?,"]:
		t = t.replace(bad, bad[0])
	return _cap(t)

# wielka litera na początku zdań
static func _cap(t: String) -> String:
	var out := ""
	var up := true
	for i in t.length():
		var ch := t[i]
		if up and ch != " ":
			ch = ch.to_upper()
			up = false
		out += ch
		if i + 1 < t.length() and t[i + 1] == " " and ch in [".", "!", "?"]: up = true
	return out

static func q(t: String, g: Dictionary, vars: Dictionary = {}) -> String:
	return "„%s”" % render(t, g, vars)

# ---------- zameldowanie z rezerwacją ----------
const CHECKIN := [
	"{hi}! Mam rezerwację na {n}. Poproszę o zameldowanie{tag}.",
	"{hi}. Rezerwacja na nazwisko {sur}, {n}.",
	"{hi}! {mid}jestem umówion{y|a} na {n}. Mogę prosić o klucz{tag}?",
	"{hi}. Zamawiał{em|am} pokój na {n}. Nazwisko {sur}.",
	"{hi}! {mid}długa droga za mną. Rezerwacja na {sur}, {n}{tag}.",
	"{hi}. Przyjecha{łem|łam} na {n}, mam potwierdzenie w mailu{tag}.",
	"{hi}, melduję się! {n}, nazwisko {sur}.",
	"{hi}! {mid}marzę o prysznicu. Rezerwacja na {n}{tag}.",
	"{hi}. {mid}powinna być rezerwacja na {sur}, {n}, jeśli dobrze pamiętam.",
	"{hi}! Szukał{em|am} Was po całej Starówce i chyba trafi{łem|łam}. Rezerwacja na {n}{tag}.",
	"{hi}! Rezerwacja powinna być na {sur}. {n}, jeśli nic się nie zmieniło.",
	"{hi}. {mid}to chyba tu. Hotel Indigo? Mam rezerwację na {n}{tag}.",
]
const CHECKIN_CURT := [
	"{hi}. {n}, {sur}. Szybko, jeśli można.",
	"{hi}. Rezerwacja na {sur}, {n}. Tylko bez długich formalności{tag}, dobra?",
	"{hi}. {mid}stoję tu z walizką od pół godziny. {sur}, {n}.",
	"{hi}. Klucz poproszę, {sur}, {n}{tag}.",
	"{hi}. {mid}meldunek na {sur}. Ile to potrwa?",
]
const CHECKIN_RICH := [
	"{hi}. Rezerwacja na nazwisko {sur}. Mam nadzieję, że pokój jest gotowy{tag}.",
	"{hi}. {sur}, {n}. Proszę o najlepszy pokój, jaki mają Państwo w ramach rezerwacji.",
	"{hi}. Nie chcę zabierać czasu: {sur}, {n}, klucz i winda{tag}.",
	"{hi}. {mid}proszę dopisać wszystko do jednego rachunku. Rezerwacja na {sur}.",
]
const CHECKIN_TIRED := [
	"{hi}. {mid}cały dzień w podróży, ledwo stoję. Rezerwacja na {sur}, {n}.",
	"{hi}. Opóźniony lot, korek z lotniska, pół nocy w drodze. {sur}, {n}{tag}.",
	"{hi}... {mid}proszę o klucz i święty spokój. {sur}, {n}.",
]
const CHECKIN_REG := [
	"{hi}, znowu ja! Mam rezerwację na {n}, jak zwykle.",
	"{hi}! {mid}to znowu my. Pamięta nas Pan? Rezerwacja na {n}{tag}.",
	"{hi}! Wracam do Was jak do domu. {n}, nazwisko {sur}.",
	"O, ten sam recepcjonista! {hi}. Rezerwacja na {n}{tag}.",
	"{hi}! {mid}stęskni{łem|łam} się za Waszym śniadaniem. Rezerwacja na {n}.",
]
const EARLY_ADD := [
	"Wiem, że jestem przed czasem. Czy pokój jest już gotowy? Jeśli nie, chętnie poczekam.",
	"Przyjecha{łem|łam} trochę wcześniej. Może coś już jest wolne? Jak nie, zostawię bagaże.",
	"Samolot wylądował szybciej, niż myślałem. Da się coś zrobić z wcześniejszym zameldowaniem?",
	"Wiem, że to jeszcze nie godzina zameldowania, ale zapytam: jest szansa na pokój?",
]
const CHATTY_ADD := [
	"A tak przy okazji, jest Pan stąd? Co by Pan polecił do jedzenia i co warto zobaczyć? Bo słyszał{em|am} tyle różnych opinii…",
	"Przy okazji: gdzie tu najlepiej zjeść? Tylko nie w tych turystycznych pułapkach na Rynku.",
	"Skoro już Pan tu jest: co by Pan zwiedził, gdyby miał tylko jeden dzień w Krakowie?",
	"Jest Pan krakowianinem? To muszę zapytać, gdzie jest dobra kawa i dobry pub, ale bez tłumów.",
	"A powie mi Pan szczerze, czy warto jechać do Wieliczki? Każdy mówi co innego.",
]
const WALKIN := [
	"{hi}! {mid}macie jeszcze coś wolnego? {room}, {n}. Ile to kosztuje?",
	"{hi}. Szukam pokoju na {n}. Może być {room}. Jaka cena?",
	"{hi}! Nie mam rezerwacji, ale liczę na cud. {room}, {n}{tag}.",
	"{hi}. Ktoś mi polecił Wasz hotel. Jest coś wolnego? {room}, {n}.",
	"{hi}! {mid}wszędzie pełno, a Wy świecicie na zielono. Macie {room} na {n}?",
	"{hi}. Ostatnia nadzieja. Czy znajdzie się pokój na {n}{tag}?",
]
const NORES := [
	"{hi}, mam rezerwację na nazwisko {sur}. {mid}potwierdzenie mam w mailu.",
	"{hi}! Rezerwacja na {sur}. Mail z potwierdzeniem mam w telefonie{tag}.",
	"{hi}. {mid}nazywam się {sur}, rezerwowa{łem|łam} u Was pokój. Proszę sprawdzić.",
]

static func checkin(g: Dictionary, res: Dictionary, early: bool, regular: bool) -> String:
	var pool: Array = CHECKIN
	var r := randf()
	if regular: pool = CHECKIN_REG
	elif g.wallet == "budget" and r < 0.4: pool = CHECKIN_CURT
	elif g.wallet == "rich" and r < 0.45: pool = CHECKIN_RICH
	elif G.S.clock >= 1320 and r < 0.4: pool = CHECKIN_TIRED
	var t: String = U.pick(pool)
	if early: t += " " + U.pick(EARLY_ADD)
	return q(t, g, {"n": nights_txt(res.nights), "sur": g.sur})

static func walkin(g: Dictionary, room: String, nights: int) -> String:
	return q(U.pick(WALKIN), g, {"n": nights_txt(nights), "room": room})

static func nores(g: Dictionary) -> String:
	return q(U.pick(NORES), g, {"sur": g.sur})

static func chatty(g: Dictionary) -> String:
	return " „%s”" % render(U.pick(CHATTY_ADD), g)
