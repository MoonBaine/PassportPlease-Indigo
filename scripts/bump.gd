class_name Bump
# Overbooking: Jolanta wskazuje „najtańszego” gościa do przeniesienia, ale to Ty decydujesz, kogo i za ile.

static func open(after: Callable) -> void:
	var info: Dictionary = G.overbook_info()
	if info.over <= 0 or info.cands.is_empty():
		G.toast("Nie ma już overbookingu do rozwiązania.")
		after.call()
		return
	var sug = info.sug
	var btns: Array = []
	for res in info.cands:
		var tr := (" · IHG %s" % D.TIERS[res.tier]) if (res.tier >= 0 and res.tier_shown) else ""
		btns.append({"label": "%s%s · %s · %s/noc · %s%s" % ["★ " if res == sug else "", res.name, D.TYPES[res.type].n, U.zl(res.rate), res.channel, tr],
			"cb": func(): negotiate(res, sug, after), "cls": "good" if res == sug else ""})
	btns.append({"label": "Zostaw na razie", "cb": after, "cls": ""})
	var jt := "„Przenieś %s, najtańsza rezerwacja (%s). Bez dyskusji.”" % [sug.name, U.zl(sug.rate)] if sug != null else ""
	G.modal({"title": "Overbooking: kogo przenieść do hotelu partnerskiego?", "text": "Brakuje %d pokoi. Przeniesienie kosztuje (zależnie od hotelu i jego zapełnienia, od ok. %s) + ewentualna rekompensata. Po zgodzie gościa zadzwonisz do hoteli. Gość przeniesiony wystawi opinię przy wyjeździe z innego hotelu, a członkowie IHG gniewają się bardziej (i %s razem z nimi)." % [info.over, U.zl(250), G.nm("boz")],
		"jolbox": {"who": G.nm("jol") + ", Dyrektor Sprzedaży", "text": jt + " Ale jak znajdziesz kogoś, kto się zgodzi za dobre pieniądze, to Twoja sprawa.", "goal": ""},
		"buttons": btns})

static func accept_p(res: Dictionary, idx: int) -> float:
	var base: Array = {"budget": [0.5, 0.8, 0.95], "mid": [0.25, 0.55, 0.8], "rich": [0.08, 0.28, 0.55]}[res.wallet]
	var p: float = base[idx]
	if res.tier >= 2: p -= 0.25
	elif res.tier >= 1: p -= 0.1
	p -= 0.12 * res.get("refused", 0)
	return clampf(p, 0.02, 0.97)

const PAYT := {"prepaid": "z góry", "hotel": "na miejscu", "vcc": "karta wirtualna portalu", "invoice": "faktura na firmę"}
const NOTE := {
	"budget": "W uwagach do rezerwacji: „proszę o najtańszy możliwy pokój”.",
	"mid": "W uwagach do rezerwacji: „cichy pokój, jeśli można”.",
	"rich": "W uwagach do rezerwacji: „najlepszy widok i szampan w pokoju”.",
}

static func negotiate(res: Dictionary, sug, after: Callable, back: Callable = Callable()) -> void:
	var go_back := func():
		if back.is_valid(): back.call()
		else: open(after)
	var opts := [["Zaproponuj 150 zł rekompensaty", 0, 150], ["Zaproponuj 300 zł rekompensaty", 1, 300], ["Zaproponuj 500 zł rekompensaty", 2, 500]]
	var btns: Array = []
	for op in opts:
		btns.append({"label": op[0], "cb": func():
			if randf() < accept_p(res, op[1]):
				finish(res, op[2], false, sug, after, "„Dobrze, skoro tak ładnie pan prosi. Ale wyłącznie z tą rekompensatą.” Gość zgodził się na przeniesienie.", back)
			else:
				res.refused = res.get("refused", 0) + 1
				G.modal({"title": "Gość odmówił", "text": "%s: „Nie, dziękuję. Mam rezerwację i chcę mój pokój.”" % res.name, "buttons": [{"label": "Spróbuj inaczej", "cb": func(): negotiate(res, sug, after, back), "cls": ""}, {"label": "Wróć", "cb": go_back, "cls": ""}]}), "cls": ""})
	btns.append({"label": "Przenieś bez pytania (−250 zł, gość będzie wściekły)", "cb": func(): finish(res, 0, true, sug, after, "Gość dowiedział się o przeniesieniu z SMS-a i wiadomości na Booking.com.", back), "cls": "danger"})
	btns.append({"label": "Wróć", "cb": go_back, "cls": ""})
	var tr := (" Członek IHG: %s." % D.TIERS[res.tier]) if (res.tier >= 0 and res.tier_shown) else ""
	G.modal({"title": "%s · %s" % [res.name, D.TYPES[res.type].n], "text": "Stawka %s/noc, kanał %s, płatność: %s.%s Proponujesz przeniesienie. %s Im bardziej gość liczy się z pieniędzmi i im niższy ma status, tym łatwiej się zgodzi. Członkowie IHG rzadko odpuszczają." % [U.zl(res.rate), res.channel, PAYT.get(res.pay, res.pay), tr, NOTE[res.wallet]], "buttons": btns})

static func finish(res: Dictionary, comp: int, forced: bool, sug, after: Callable, flavor: String, back: Callable = Callable()) -> void:
	var done := func(cost: int, hname: String):
		var txt: String = G.bump_res(res, comp, forced, sug, cost, hname)
		G.modal({"title": "Rozstrzygnięto", "text": flavor + "\n" + txt, "buttons": [{"label": "Dalej ▶", "cb": after, "cls": "gold", "id": "bumpdone"}]})
	var cancel := func():
		if back.is_valid(): back.call()
		else: open(after)
	Hotels.pick(res, comp, done, cancel, flavor + "\n\n")
