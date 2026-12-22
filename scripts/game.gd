extends Node
# Rdzeń gry – autoload "G". Zero kodu UI: UI słucha sygnałów i czyta stan.

signal changed
signal toast_msg(t)
signal modal_req(d)
signal modal_hide
signal guest_arrived(kind)   # gość podszedł do lady (dla dźwięków; UI/Sfx słuchają)

const MAXDAY := 7

var S: Dictionary = {}
var E = null            # bieżące spotkanie (Dictionary) lub null
var names: Dictionary = {}
var paused := false
var modal_open := false
var cur_modal = null
var date0 := 0

func _ready() -> void:
	randomize()
	var f := FileAccess.open("res://config/names.json", FileAccess.READ)
	if f:
		names = JSON.parse_string(f.get_as_text())
	date0 = Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 12, "day": 17, "hour": 12, "minute": 0, "second": 0})

func nm(k: String) -> String:
	return names.get(k, k)

# ---------------- pomocnicze ----------------
const NR := 24
const NOON := 720

func today_u() -> int:
	return date0 + (S.day - 1) * 86400

func season_of(d: int) -> String:
	if d <= 7: return D.WEEK1[d - 1]
	if not S.seas.has(d): S.seas[d] = U.pick(["low", "mid", "mid", "high", "high"])
	return S.seas[d]

func day_mul(d: int) -> float:
	return D.SEASONS[season_of(d)].mul * D.WDAY[(d - 1) % 7]

func rack(t: String) -> int:
	return U.r10(D.TYPES[t].base * S.mul * S.dyn)

func rating() -> float:
	return S.rs / S.rn

func sellable(r: Dictionary) -> bool:
	return r.occ == null and not r.ooo and r.ready <= S.clock

func is_dirty(r: Dictionary) -> bool:
	return r.occ == null and not r.ooo and r.ready > S.clock

func free_rooms(t: String = "") -> Array:
	return S.rooms.filter(func(r): return sellable(r) and (t == "" or r.type == t))

func occupied_count() -> int:
	return S.rooms.filter(func(r): return r.occ != null).size()

func ooo_on(r: Dictionary, d: int) -> bool:
	return r.ooo_until > d or (d <= S.day and r.ooo)

func cap_of(t: String, d: int = -1) -> int:
	var dd: int = S.day if d < 0 else d
	return S.rooms.filter(func(r): return r.type == t and not ooo_on(r, dd)).size()

# liczba pokoi liczonych do obłożenia (pokoje wyłączone z użytku się nie liczą)
func nr_eff(d: int = -1) -> int:
	var n := NR
	for r in S.rooms:
		if d < 0 or d <= S.day:
			if r.ooo and r.occ == null: n -= 1
		elif r.ooo_until > d:
			n -= 1
	return maxi(n, 1)

func room_by_id(id: String) -> Dictionary:
	for r in S.rooms:
		if r.id == id: return r
	return {}

# czy pozycja kolejki dotyczy tej rezerwacji (zdarzenie „repair” trzyma w polu res napis, nie rezerwację)
func is_res_item(it: Dictionary, res: Dictionary) -> bool:
	var r = it.get("res")
	return typeof(r) == TYPE_DICTIONARY and r.get("id", -1) == res.id

func queue_at(it: Dictionary) -> void:
	var pos: int = S.queue.size()
	for i in range(S.qi, S.queue.size()):
		if S.queue[i].t > it.t:
			pos = i
			break
	S.queue.insert(pos, it)

func toast(t: String) -> void:
	toast_msg.emit(t)

func modal(d: Dictionary) -> void:
	cur_modal = d
	modal_open = true
	modal_req.emit(d)

func modal_close() -> void:
	cur_modal = null
	modal_open = false
	modal_hide.emit()

func say(t: String) -> void:
	if E != null:
		E.say = t
	changed.emit()

# portier bywa zajęty (naprawa, kawa, awantura): wtedy nie da się go oddelegować do obsługi gości
func porter_busy() -> bool:
	return int(S.get("porter_until", 0)) > S.clock

func send_porter(mins: int) -> void:
	S["porter_until"] = S.clock + mins

func boz_mood() -> float:
	return sin(S.day * 1.7 + S.clock / 240.0)

func wio_mood() -> float:
	return sin(S.day * 2.3 + S.clock / 200.0 + 1.0)

func boz_factor() -> float:
	# nastrój Bożeny skaluje karę u Jolanty za błędy: rozluźniona 0.8x, czepialska 1.35x
	var m := boz_mood()
	var f := 1.0
	if m < -0.35: f = 0.8
	elif m > 0.5 or S.boz.alert > 0: f = 1.35
	return f

# ---------------- goście ----------------
# losuje narodowość; wagi zależą od dnia tygodnia (UK i inni w weekend), rodzaju gościa i sezonu
func pick_nat(d: int = -1, biz: bool = false) -> String:
	if d < 0: d = int(S.get("day", 1))
	var wd := (d - 1) % 7
	var sn := season_of(d)
	var ws := {}
	var tot := 0.0
	for k in D.NATS:
		var N: Dictionary = D.NATS[k]
		var w: float = N.w
		if wd >= 3: w *= N.wk
		if biz: w *= N.bz
		if sn == "high": w *= N.hs
		ws[k] = w
		tot += w
	var r := randf() * tot
	for k in ws:
		r -= ws[k]
		if r < 0: return k
	return "PL"

# typ gościa niezależny od narodowości: wpływa na rozmowę i dopiski w opisie
func pick_ptype(wallet: String, nat: String, age: int) -> String:
	if age >= 62 and randf() < 0.5: return "senior"
	var pool: Array
	match wallet:
		"budget": pool = ["student", "student", "friends", "friends", "solo", "solo", "solo", "couple"]
		"rich": pool = ["couple", "couple", "business", "business", "solo", "solo", "honeymoon", "senior", "family"]
		_: pool = ["couple", "couple", "couple", "family", "family", "solo", "solo", "business", "friends", "conference"]
	return U.pick(pool)

func pick_wallet() -> String:
	var q := clampf((rating() - 8.4) * 0.1 + S.buzz * 0.08, -0.1, 0.2)
	var r := randf()
	if r < 0.30 - q: return "budget"
	if r < 0.78 - q / 2.0: return "mid"
	return "rich"


func make_look(wallet: String, fem: bool, age: int = 38, nat: String = "PL", role: String = "guest", eth: String = "") -> Dictionary:
	return Looks.make(wallet, fem, age, nat, role, eth)

func mk_guest(wallet: String, o: Dictionary = {}) -> Dictionary:
	var nat: String = o.nat if o.has("nat") and o.nat != "" else pick_nat()
	var N: Dictionary = D.NATS[nat]
	var fem: bool = o.fem if o.has("fem") else randf() < 0.5
	var nm: Dictionary = Nations.roll_name(N, fem)
	var eth: String = o.eth if o.has("eth") else nm.eth
	var first: String = o.first if o.has("first") else nm.first
	var sur: String = o.sur if o.has("sur") else nm.sur
	var age: int = o.age if o.has("age") else U.ri(24, 66)
	var look := make_look(wallet, fem, age, nat, "guest", eth)
	var t := today_u()
	var issue := t - U.ri(300, 2800) * 86400
	return {"name": first + " " + sur, "first": first, "sur": sur, "nat": nat, "eth": eth, "ptype": o.get("ptype", pick_ptype(wallet, nat, age)), "temp": o.get("temp", Checkout.pick_temp()), "flag": N.flag, "fem": fem, "wallet": wallet, "look": look, "age": age,
		"pay_pref": U.pick(["card", "card", "card", "cash", "blik"]) if nat == "PL" else U.pick(["card", "card", "card", "cash"]),
		"id": {"no": ("ABC" if nat == "PL" else (N.code as String).substr(0, 2) + "X") + str(U.ri(100000, 999999)), "dob": t - int(age * 365.25 * 86400) - U.ri(0, 300) * 86400, "issue": issue, "exp": issue + 3650 * 86400, "country": N.cn, "look": look},
		"card_bad": randf() < (0.12 if wallet == "budget" else 0.05), "alt": false, "nervous": false}

func new_enc(kind: String, g: Dictionary) -> Dictionary:
	return {"kind": kind, "g": g, "pat": 100.0, "sat": 7.0, "tags": [], "say": "", "hint": "", "title": "", "done": false, "rounds": 0, "decay": 0.9,
		"flags": {}, "menu": func(): return [], "docs": func(): return [], "nego": null, "pay": null, "time_label": ""}

# ---------------- nowa gra / doba ----------------
func new_game(mode: String = "campaign") -> void:
	S = {"day": 1, "mode": mode, "mul": 1.0, "dyn": 1.0, "jol": 55.0, "season": "mid", "phase": "am", "seas": {}, "book": [], "rid": 0, "booked_to": 0, "bumped": [], "hsk": [480, 495], "log": [],
		"boz": {"alert": 0, "done": 0}, "rel": {"tad": 0, "wio": 0, "pio": 0, "fil": 0, "boz": 0}, "evidence": 0, "rumors": 0, "hp": 100, "injury": 0,
		"rs": 8.6 * 40.0, "rn": 40.0, "reviews": [], "rooms": [], "queue": [], "qi": 0, "later": [], "grudges": [], "fans": [], "hist": [], "used": [],
		"buzz": 0, "regs": [], "week": 1, "act": 1, "a2_week": 0, "sched": "std", "team": 0, "ev_jol": 0, "susp": 0, "duel_w": 0, "duel_l": 0, "grp": [], "frus": 0, "affair": 0, "affair_off": false, "lobby": 0, "cover": 0, "jol_decl": -9, "last_office": -9, "hrel": {"wawel": 0, "puro": 0, "mercure": 0, "andels": 0, "holiday": 0, "sheraton": 0}, "hfull": {}, "hcalls": {}, "raised": false, "visitor": null, "coffee_avail": false, "last_coffee": -9, "nego_skill": 0, "kick": 0, "kick_risk": 0.0, "payoffs": [], "pay_lines": [], "hid_used": [], "invest": 0, "groups_won": 0, "porter": "grz", "coffee_fee": false, "coffee_debt": 0, "thank_ready": false, "signups": 0, "raise_hint": 0, "clock": 420, "today": {}, "target": 0, "lobby_dirty": false, "piotr_active": false, "piotr_pending": false, "fault_debt": 0}
	for l in D.LAYOUT:
		S.rooms.append({"id": l[0], "type": l[1], "occ": null, "ooo": false, "ooo_until": 0, "ready": 0})
	S.day = 1
	S.mul = day_mul(1)
	for i in 7:
		var biz := i < 4
		var w: String = "mid" if biz else U.pick(["mid", "rich", "rich"])
		var g := mk_guest(w)
		S.regs.append({"id": i, "first": g.first, "sur": g.sur, "name": g.name, "nat": g.nat, "eth": g.get("eth", ""), "fem": g.fem, "wallet": w, "biz": biz, "look": g.look, "visits": U.ri(1, 4), "until": 0,
			"type": U.pick(["STD", "STD", "SUP"]) if biz else U.pick(["SUP", "PRM", "PRM", "APT"]), "nights": U.pick([1, 2, 2, 3]), "tier": U.pick([-1, 0, 1, 2]) if biz else U.pick([-1, -1, 0, 1]), "mem": "IHG %d" % U.ri(10000000, 99999999)})
	# goście w hotelu na starcie (część wyjeżdża już dziś rano)
	for r in S.rooms:
		if randf() < 0.62:
			var w: String = U.pick(["budget", "mid", "mid", "mid", "rich"])
			var g := mk_guest(w)
			var nl: int = U.pick([0, 0, 0, 1, 1, 2, 2, 3])
			var o := mk_occ(g, maxi(nl, 1), U.r10(D.TYPES[r.type].base * U.rnd(0.85, 1.0)), {"sat": U.pick([8.0, 7.0, 7.5, 6.5, 9.0, 8.5, 8.0, 3.5]), "tier": U.pick([-1, -1, 0, 1, 2, 3])})
			o.nightsLeft = nl
			o.tags = U.pick([[], [], ["kind"], ["wait"], ["noise"]])
			r.occ = o
	var corp := 0
	for r in S.rooms:
		if r.type == "STD" and corp < 2:
			var g := mk_guest("mid", {"nat": "IN"})
			g.name = ["Rohan Mehta", "Priya Kulkarni"][corp]
			var o := mk_occ(g, 4, 300, {"corp": true, "long": true, "sat": 7.0})
			o.name = g.name + " (zespół z Pune)"
			o.nightsLeft = 3 + corp * 2
			r.occ = o
			corp += 1
	start_day()

func mk_occ(g: Dictionary, nights: int, rate: int, o: Dictionary = {}) -> Dictionary:
	var oc := {"name": g.name, "g": g, "nightsLeft": nights, "nights": nights, "rate": rate, "wallet": g.wallet, "bad": false, "unpaid": false, "owed": 0, "sat": 7.0, "tags": [],
		"corp": false, "long": false, "biz": false, "jet2": false, "reg": -1, "leave_at": U.ri(470, 680), "enc": false, "tier": -1, "ghost": false, "norev": false}
	for k in o: oc[k] = o[k]
	return oc

func pick_dir() -> Dictionary:
	var t: String = U.pick(["adr", "prem", "occ", "ups", "clean"])
	match t:
		"adr":
			var v := U.r10(480 * S.mul)
			return {"t": "Średnia cena (ADR) min. %s. Żadnych przecen „bo miły gość”." % U.zl(v), "k": "adr", "v": v}
		"prem": return {"t": "Sprzedaj dziś min. 2 pokoje Superior Premium lub Apartament. Gości z grubszym portfelem w Krakowie nie brakuje.", "k": "prem", "v": 2}
		"occ":
			var v: float = D.OCC_GOAL[S.season]
			return {"t": "Obłożenie min. %d%%. Pusty pokój to utracony przychód, którego nie odzyskamy." % int(round(v * 100)), "k": "occ", "v": v}
		"ups": return {"t": "Zrób min. 3 sprzedaże dodatkowe (upgrade pokoju lub śniadania).", "k": "ups", "v": 3}
	return {"t": "Dzisiaj zero opinii poniżej 5. Mamy audyt marki.", "k": "clean", "v": 5}

func dir_ok(dir: Dictionary, adr: float, occ: float) -> bool:
	match dir.k:
		"adr": return adr >= dir.v
		"prem": return S.today.premium >= dir.v
		"occ": return occ >= dir.v - 0.001
		"ups": return S.today.upsells >= dir.v
	return not S.today.revs.any(func(r): return r.score < 5)

# ---------------- księga rezerwacji ----------------
func occ_on(d: int, type: String = "") -> int:
	var n := 0
	var k: int = d - S.day
	if k >= 0:
		for r in S.rooms:
			var o = r.occ
			if o != null and (type == "" or r.type == type) and k < o.nightsLeft: n += 1
	for res in S.book:
		if res.status == "booked" and res.arr <= d and d < res.arr + res.nights and (type == "" or res.type == type): n += 1
	return n

func add_booking(d: int, t: String, nights: int, o: Dictionary = {}) -> Dictionary:
	S.rid += 1
	var wal_w: Array = {"QUE": [0.5, 0.45], "STD": [0.25, 0.85], "SUP": [0.1, 0.7], "PRM": [0.05, 0.5], "APT": [0.0, 0.3]}[t]
	var rr := randf()
	var wallet := "budget" if rr < wal_w[0] else ("mid" if rr < wal_w[1] else "rich")
	var wd := (d - 1) % 7
	var biz: bool = randf() < D.BIZ[wd] and t in ["QUE", "STD", "SUP", "PRM"]
	if biz and wallet != "mid" and randf() < 0.8: wallet = "mid"
	if not biz and wd >= 3 and wallet == "budget" and randf() < 0.35: wallet = "mid"
	var nat := pick_nat(d, biz)
	var fem := randf() < 0.5
	var N: Dictionary = D.NATS[nat]
	var nm: Dictionary = Nations.roll_name(N, fem)
	var first: String = nm.first
	var sur: String = nm.sur
	var eth: String = nm.eth
	var channel: String = U.pick(["Booking.com", "Expedia", "Direct", "Firma", "Booking.com"])
	var jet2: bool = not biz and t in ["QUE", "STD", "SUP"] and randf() < D.JET2[wd]
	if jet2:
		nat = "GB"
		wallet = U.pick(["budget", "mid", "mid"])
		N = D.NATS["GB"]
		nm = Nations.roll_name(N, fem)
		first = nm.first
		sur = nm.sur
		eth = nm.eth
		channel = "Jet2Holiday"
	var res := {"id": S.rid, "code": "IK%d" % U.ri(10000, 99999), "first": first, "sur": sur, "name": first + " " + sur, "nat": nat, "eth": eth, "fem": fem, "wallet": wallet, "type": t, "nights": nights, "arr": d,
		"rate": U.r10(D.TYPES[t].base * day_mul(d) * U.rnd(0.82, 0.98)), "channel": channel, "pay": "invoice" if channel == "Firma" else U.pick(["prepaid", "hotel", "hotel", "vcc"]),
		"arr_t": U.ri(540, 870) if randf() < 0.14 else U.ri(900, 1380), "tier": -1, "tier_shown": true, "status": "booked", "lux": randf() < 0.28, "noshow": false, "corp": false, "over": false, "biz": biz, "regular": -1, "nonref": randf() < 0.35}
	if randf() < 0.05 and not biz and not jet2:
		res.fake = true
		res.nonref = false
		res.pay = "hotel"
	if res.nonref:
		res.rate = U.r10(res.rate * 0.9)
		res.pay = "prepaid" if randf() < 0.7 else res.pay
	if jet2:
		res.pay = "prepaid"
		res.rate = U.r10(res.rate * 0.88)
		res.jet2 = true
	if biz:
		res.rate = U.r10(res.rate * 0.93)
		if randf() < 0.75:
			res.channel = "Firma"
			res.pay = "invoice"
	if randf() < 0.5:
		var q := randf() + (0.2 if wallet == "rich" else (-0.15 if wallet == "budget" else 0.0))
		res.tier = 0 if q < 0.35 else (1 if q < 0.6 else (2 if q < 0.8 else (3 if q < 0.93 else 4)))
		res.mem = "IHG %d" % U.ri(10000000, 99999999)
		res.tier_shown = randf() < 0.7
	res["board"] = "BB" if randf() < 0.38 else "RO"
	res["pax"] = 2 if randf() < 0.45 else 1
	if res.board == "BB": res.rate = res.rate + 40 * res.pax
	res["inv"] = res.pay != "invoice" and ((biz and randf() < 0.45) or randf() < 0.05)
	res["inv_note"] = res.inv and randf() < 0.55
	for k in o: res[k] = o[k]
	S.book.append(res)
	return res

func can_add(d: int, t: String, nights: int, extra: int) -> bool:
	for k in nights:
		if occ_on(d + k, t) + 1 > cap_of(t) + extra: return false
	return true

func fill_book(d: int) -> void:
	var sn := season_of(d)
	var walk: int = {"low": 3, "mid": 3, "high": 1}[sn]
	var goal := int(round(D.OCC_GOAL[sn] * NR)) - walk + U.ri(-1, 1)
	var tries := 0
	while occ_on(d) < goal and tries < 150:
		tries += 1
		if tries % 5 == 0 and randf() < 0.7:
			var av: Array = S.regs.filter(func(x): return x.until < d)
			if not av.is_empty():
				var rg: Dictionary = U.pick(av)
				if can_add(d, rg.type, rg.nights, 0):
					var rr2 := add_booking(d, rg.type, rg.nights, {"regular": rg.id, "first": rg.first, "sur": rg.sur, "name": rg.name, "nat": rg.nat, "eth": rg.get("eth", ""), "fem": rg.fem, "wallet": rg.wallet, "biz": rg.biz,
						"tier": rg.tier, "tier_shown": true, "mem": rg.mem, "visits": rg.visits})
					rr2.rate = U.r10(D.TYPES[rg.type].base * day_mul(d) * (0.85 if rg.biz else 0.95))
					rg.until = d + rg.nights + 3
					continue
		var t: String = U.pick(["QUE", "QUE", "STD", "STD", "STD", "SUP", "SUP", "PRM", "PRM", "APT"] if tries % 7 else ["STD", "STD", "SUP"])
		var nights: int = U.pick([1, 1, 2, 2, 2, 3, 3, 4])
		if randf() < 0.07 and t == "STD":
			nights = U.ri(5, 7)
			if can_add(d, t, nights, 0):
				var gg := add_booking(d, t, nights, {"corp": true, "channel": "Firma", "pay": "invoice", "nat": "IN", "wallet": "mid", "tier": -1, "tier_shown": false})
				gg.rate = U.r10(D.TYPES[t].base * day_mul(d) * 0.75)
				var Ni: Dictionary = D.NATS["IN"]
				var gfem: bool = randf() < 0.4
				var gnm: Dictionary = Nations.roll_name(Ni, gfem)
				gg.nat = "IN"
				gg.fem = gfem
				gg.first = gnm.first
				gg.sur = gnm.sur
				gg.eth = gnm.eth
				gg.name = gg.first + " " + gg.sur
			continue
		while nights > 1 and not can_add(d, t, nights, 0): nights -= 1
		if can_add(d, t, nights, 0): add_booking(d, t, nights)
	# Jolanta „optymalizuje”: w wysokim sezonie sprzedaje ponad stan
	var ov: int = D.SEASONS[sn].over
	if ov > 0:
		var t2: String = U.pick(["STD", "SUP", "QUE"])
		var g2 := 0
		while occ_on(d, t2) < cap_of(t2) and g2 < 12:
			g2 += 1
			add_booking(d, t2, 1)
		for i in ov:
			add_booking(d, t2, 1, {"over": true})
	# no-show: ukryty, nie więcej niż 2 dziennie
	var ns := 0
	for res in S.book:
		if res.arr == d and res.status == "booked" and ns < 2 and randf() < (0.3 if res.over else 0.07):
			res.noshow = true
			ns += 1

func overbook_calc(d: int) -> Dictionary:
	var short := {}
	var spare := {}
	for t in D.ORDER:
		var df: int = occ_on(d, t) - cap_of(t, d)
		short[t] = maxi(df, 0)
		spare[t] = maxi(-df, 0)
	for i in D.ORDER.size():
		var t: String = D.ORDER[i]
		for j in range(i + 1, D.ORDER.size()):
			var u: String = D.ORDER[j]
			while short[t] > 0 and spare[u] > 0:
				short[t] -= 1
				spare[u] -= 1
	var over := 0
	for t in short: over += short[t]
	return {"over": over, "short": short}

func overbook_info() -> Dictionary:
	var oc := overbook_calc(S.day)
	var cands: Array = []
	for res in S.book:
		if res.status == "booked" and res.arr == S.day and (oc.short.get(res.type, 0) > 0): cands.append(res)
	if cands.is_empty() and oc.over > 0:
		for res in S.book:
			if res.status == "booked" and res.arr == S.day: cands.append(res)
	cands.sort_custom(func(a, b): return a.rate < b.rate or (a.rate == b.rate and a.tier < b.tier))
	return {"over": oc.over, "short": oc.short, "cands": cands, "sug": cands[0] if cands.size() > 0 else null}

func expected_remaining(type: String = "") -> int:
	var n := 0
	for i in range(S.qi, S.queue.size()):
		var it: Dictionary = S.queue[i]
		if it.kind in ["checkin", "noshow"] and (type == "" or it.res.type == type): n += 1
	return n

func avail_rooms() -> int:
	return S.rooms.filter(func(r): return r.occ == null and not r.ooo).size()

func spare_total() -> int:
	return avail_rooms() - expected_remaining()

func walkin_mul() -> float:
	var sp := spare_total()
	var hi: bool = S.season == "high"
	if sp <= 1: return 1.6 if hi else 1.4
	if sp <= 2: return 1.3 if hi else 1.2
	if sp <= 4: return 1.1 if hi else 1.0
	return 1.0

func forecast() -> Array:
	var out: Array = []
	for d in range(S.day, S.day + 5):
		var arr := 0
		var dep := 0
		for res in S.book:
			if res.status != "booked": continue
			if res.arr == d: arr += 1
			if res.arr + res.nights == d: dep += 1
		for r in S.rooms:
			if r.occ != null and S.day + maxi(r.occ.nightsLeft, 0) == d and (d > S.day or r.occ.nightsLeft <= 0): dep += 1
		var oc := overbook_calc(d)
		out.append({"d": d, "name": D.DAYN[(d - 1) % 7], "season": season_of(d), "arr": arr, "dep": dep, "occ": occ_on(d), "over": oc.over})
	return out

func bump_res(res: Dictionary, comp: int, forced: bool, sug, pcost: int = 250, hname: String = "hotelu partnerskiego") -> String:
	res.status = "bumped"
	for i in range(S.qi, S.queue.size()):
		if is_res_item(S.queue[i], res):
			S.queue.remove_at(i)
			break
	var tier: int = res.tier
	S.today.bump_cost += pcost + comp
	S.today.bumps += 1
	if comp > 0: S.thank_ready = true
	S.bumped.append({"res": res, "comp": comp, "forced": forced})
	var j := 0.0
	var bw: float = S.today.get("best_walkin", 0)
	if bw > res.rate: j = clampf((bw - res.rate) / 40.0, 0.0, 4.0)
	if sug != null and res != sug and res.rate > sug.rate: j -= clampf((res.rate - sug.rate) / 60.0, 0.0, 2.0)
	if tier >= 1:
		S.rel.boz = clampi(S.rel.boz - 1, -10, 10)
		S.boz.alert = mini(S.boz.alert + (2 if (forced and tier >= 2) else 1), 5)
	j = float(int(round(j)))
	S.jol = clampf(S.jol + j, -20.0, 100.0)
	changed.emit()
	var txt := "%s przeniesiony(-a) do: %s (−%s%s)." % [res.name, hname, U.zl(pcost + comp), (", w tym rekompensata %s" % U.zl(comp)) if comp > 0 else ""]
	if j > 0: txt += " %s: ▲ +%d pkt (wyższa cena niż ta rezerwacja)." % [nm("jol_short"), int(j)]
	elif j < 0: txt += " %s: ▼ %d pkt (mogłeś przenieść tańszego gościa)." % [nm("jol_short"), int(j)]
	if tier >= 1: txt += " %s krzywi się: członek %s ma punkty, a Ty go wysłałeś do konkurencji." % [nm("boz"), D.TIERS[tier]]
	return txt

func start_day() -> void:
	S.hcalls = {}
	S.cover = 0
	S.season = season_of(S.day)
	var sd: Dictionary = D.SEASONS[S.season]
	S.mul = day_mul(S.day)
	S.dyn = 1.0
	S.clock = 420
	S.phase = "am"
	S.hsk = [480, 495]
	S.piotr_active = false
	Crew.new_day()
	S["pio_deep"] = maxi(0, int(S.get("pio_deep", 0)) - 1)
	S["wio_ask"] = maxi(0, int(S.get("wio_ask", 0)) - 2)   # irytacja Piotrem słabnie z dnia na dzień
	S.log = []
	S.today = {"extra": 0.0, "cash": 0, "card": 0, "premium": 0, "upsells": 0, "freeUp": 0, "deepDisc": 0, "incidents": 0, "revs": [], "served": 0, "dir": null,
		"lost": 0, "boz_done": 0, "piotr_n": 0, "tad_coffee": false, "outsider": false, "departed": 0, "dep_revs": 0, "best_walkin": 0, "bumps": 0, "noshow": 0, "walk_sold": 0, "signups": 0, "visitors": 0, "bump_cost": 0, "over0": 0, "cancel_acc": 0, "piotr_ok": null}
	S.today.dir = pick_dir()
	S.porter = U.pick(D.PORTERS.keys())
	var was_fee: bool = S.coffee_fee
	var rsum := 0.0
	var rn: int = mini(2, S.hist.size())
	for i in rn: rsum += S.hist[S.hist.size() - 1 - i].ratio
	S.coffee_fee = rn >= 2 and rsum / rn < 0.9
	for d in range(S.day, S.day + 5):
		if d > S.booked_to:
			fill_book(d)
			S.booked_to = d
	for r in S.rooms:
		r.ooo = r.ooo_until > S.day
		if r.ready >= 1440: r.ready -= 1440
	Hidden.run_payoffs()
	S.today.over0 = overbook_calc(S.day).over
	var wdi: int = (S.day - 1) % 7
	if wdi >= 5: S.coffee_avail = false
	elif not S.coffee_avail and S.day - S.last_coffee >= 2 and randf() < 0.5: S.coffee_avail = true
	var q: Array = []
	# wymeldowania
	var deps: Array = S.rooms.filter(func(r): return r.occ != null and r.occ.nightsLeft <= 0)
	deps.shuffle()
	var enc_n := 0
	for r in deps:
		var o: Dictionary = r.occ
		o.leave_at = 840 if o.get("late_deal", false) else U.ri(470, 680)
		o.enc = false
		if o.corp or o.long or o.ghost or o.bad: continue   # oszust wychodzi po cichu, stratę zapisuje depart_room
		if o.unpaid or (enc_n < 3 and randf() < 0.45):
			o.enc = true
			enc_n += 1
			q.append({"kind": "checkout", "room": r, "occ": o, "t": o.leave_at})
	# przyjazdy z księgi
	# późne wymeldowania: część gości, którzy wyjeżdżają dziś, prosi o więcej czasu
	var late_n := 0
	for r in deps:
		var o2: Dictionary = r.occ
		if o2.enc or o2.bad or o2.corp or o2.long or o2.ghost or late_n >= 3 or o2.get("late_deal", false): continue
		if randf() < 0.3:
			o2.leave_at = 720
			late_n += 1
			q.append({"kind": "latecheck", "room": r, "occ": o2, "t": U.ri(560, 690)})
	if randf() < 0.45: q.append({"kind": "noresv", "t": U.ri(900, 1350)})
	if randf() < 0.55: q.append({"kind": "cancel_call", "t": U.ri(540, 1250)})
	if randf() < 0.4: q.append({"kind": "hotelcall", "t": U.ri(600, 1200)})
	Romance.schedule(q)
	Hotels.daily()
	Act2.schedule_items(q)
	Act2.daily()
	var nsi := 0
	var arrivals := 0
	for res in S.book:
		if res.arr == S.day and res.status == "booked":
			if res.noshow:
				q.append({"kind": "noshow", "res": res, "t": 1350 + nsi * 12})
				nsi += 1
			else:
				q.append({"kind": "checkin", "res": res, "t": res.arr_t})
			arrivals += 1
	var rt := rating()
	var nw: int = U.ri(1, 3) + sd.nw + (1 if (rt > 9.0 or S.buzz > 0) else 0)
	for i in maxi(nw, 0): q.append({"kind": "walkin", "t": U.ri(800, 1400)})
	var ns: int = U.ri(2, 3)
	for i in ns:
		var pool: Array = Specials.ids().filter(func(x): return not S.used.has(x))
		if pool.is_empty():
			S.used = []
			pool = Specials.ids()
		var id: String = U.pick(pool)
		if S.day == 3 and not S.used.has("vip") and i == 0: id = "vip"
		S.used.append(id)
		q.append({"kind": "special", "id": id, "t": Specials.time_for(id)})
	for id in S.later: q.append({"kind": "special", "id": id, "t": Specials.time_for(id)})
	S.later = []
	if S.day == 2 or S.day == 4: q.append({"kind": "group", "t": U.ri(900, 1100)})
	# postacie
	if randf() < 0.7: q.append({"kind": "special", "id": "wiola", "t": U.ri(470, 700)})
	if S.day <= 5 and randf() < 0.5:
		var hp: Array = Hidden.IDS.filter(func(x): return not S.hid_used.has(x))
		if not hp.is_empty():
			var hid: String = U.pick(hp)
			S.hid_used.append(hid)
			q.append({"kind": "special", "id": hid, "t": U.ri(700, 1300)})
	if S.rooms.any(func(r): return r.occ != null and r.occ.jet2 and r.occ.nightsLeft > 0) and randf() < 0.6:
		q.append({"kind": "special", "id": "jet2_noise", "t": U.ri(1380, 1500)})
	if randf() < 0.04: q.append({"kind": "special", "id": "medical", "t": Specials.time_for("medical")})
	if randf() < 0.09: q.append({"kind": "special", "id": "joiner_new", "t": Specials.time_for("joiner_new")})
	if S.rooms.any(func(r): return r.occ != null and r.occ.get("silent_joiner", false) and r.occ.nightsLeft > 0) and randf() < 0.75: q.append({"kind": "special", "id": "joiner_late", "t": Specials.time_for("joiner_late")})
	S.amb = null
	if randf() < 0.3: q.append({"kind": "special", "id": "tip", "t": Specials.time_for("tip")})
	if S.rooms.any(func(r): return r.occ != null and r.occ.get("stag", false) and r.occ.nightsLeft > 0) and randf() < 0.7 and not q.any(func(x): return x.get("id", "") == "noise"):
		q.append({"kind": "special", "id": "noise", "t": U.ri(1380, 1500)})
	if randf() < 0.6: q.append({"kind": "special", "id": "jol_visit", "t": U.ri(560, 1300)})
	if randf() < 0.3 + 0.1 * clampi(S.fault_debt, 0, 3) + (0.1 if S.rel.tad < 0 else 0.0): q.append({"kind": "special", "id": "breakdown", "t": Specials.time_for("breakdown")})
	if randf() < 0.3: q.append({"kind": "special", "id": "filip", "t": Specials.time_for("filip")})
	if randf() < 0.12: q.append({"kind": "special", "id": "outsider", "t": Specials.time_for("outsider")})
	if randf() < 0.4 and S.rooms.any(func(r): return r.occ != null and r.type in ["QUE", "SUP"] and not r.occ.corp): q.append({"kind": "special", "id": "smallroom", "t": U.ri(480, 700)})
	if S.grudges.size() > 0 and randf() < 0.65: q.append({"kind": "special", "id": "returner_bad", "who": S.grudges.pop_front(), "t": U.ri(480, 1300)})
	if S.fans.size() > 0 and randf() < 0.55: q.append({"kind": "special", "id": "returner_good", "who": S.fans.pop_front(), "t": U.ri(800, 1300)})
	S.buzz = maxi(0, S.buzz - 1)
	q.sort_custom(func(a, b): return a.t < b.t)
	S.queue = q
	S.qi = 0
	E = null
	S.injury = maxi(0, S.injury - 1)
	# wymeldowania „po cichu” do 11:00 – pokoje zmieniają status razem z zegarem
	var occ_n := 0
	for r in S.rooms:
		if r.occ != null and r.occ.nightsLeft > 0: occ_n += 1
	var exp_goal: float = D.OCC_GOAL[S.season]
	S.target = int(round(NR * exp_goal * 444.0 * S.mul * (0.93 if S.raised else 0.85) / 100.0)) * 100
	# plotki Piotra
	var rumor_txt := ""
	if S.rel.pio <= -2 and randf() < 0.6:
		S.rumors += 1
		S.jol = clampf(S.jol - 3.0, -20, 100)
		review({"g": mk_guest("mid")}, 4.0, ["rumor"])
		rumor_txt = "%s rozpowiada, że nie sprzątasz po sobie toalety i „wszędzie syf”. Jolanta usłyszała (−3 pkt)." % nm("pio")
	var tad_txt := ""
	if S.rel.tad >= 3 and randf() < 0.5:
		S.fault_debt = maxi(0, S.fault_debt - 1)
		tad_txt = "%s przeszedł rano po hotelu i „na wszelki wypadek” dokręcił parę rzeczy. Mniej usterek." % nm("tad")
	if int(S.get("pio_news", 0)) > 0:
		S.pio_news = 0
		S.jol = clampf(S.jol - 1.0, -20, 100)
		rumor_txt += " %s opowiada wszystkim o „rzeźni po kawalerskim”. Jolanta słyszała, ale kasa się zgadza (−1 pkt)." % nm("pio")
	S.rumor_txt = rumor_txt
	S.tad_txt = tad_txt
	sync_rooms()
	changed.emit()
	save_game()
	brief("am")

const SAVE_PATH := "user://save.dat"

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

# Zapis stanu na początku doby. W wersji webowej user:// trafia do pamięci przeglądarki (IndexedDB), więc zapis zostaje na tym urządzeniu i w tej przeglądarce.
func save_game() -> void:
	if S.is_empty() or has_arg("--bot"): return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null: return
	f.store_var(S, false)
	f.close()

func load_game() -> bool:
	if not has_save(): return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null: return false
	var d = f.get_var(false)
	f.close()
	if typeof(d) != TYPE_DICTIONARY or not d.has("day") or not d.has("rooms"): return false
	S = d
	relink()
	E = null
	sync_rooms()
	changed.emit()
	brief("am")
	return true

# Zapis rozdziela wspólne słowniki na kopie: po wczytaniu kolejka i grupy muszą znów wskazywać na te same rezerwacje, pokoje i gości.
func relink() -> void:
	var by_id := {}
	for res in S.book: by_id[res.id] = res
	for it in S.queue:
		if typeof(it.get("res")) == TYPE_DICTIONARY: it.res = by_id.get(it.res.id, it.res)
		if typeof(it.get("room")) == TYPE_DICTIONARY:
			var rm := room_by_id(it.room.id)
			if not rm.is_empty():
				it.room = rm
				if it.has("occ") and rm.occ != null: it.occ = rm.occ
	for gr in S.grp:
		for i in gr.res.size(): gr.res[i] = by_id.get(gr.res[i].id, gr.res[i])
	for it in S.queue:
		if not it.has("gr"): continue
		for gr in S.grp:
			if gr.arr == it.gr.arr and gr.res[0].id == it.gr.res[0].id: it.gr = gr
	for b in S.bumped: b.res = by_id.get(b.res.id, b.res)

# Skrót do testów: zaczyna od wejścia w Akt II, tak jakby Akt I był już za Tobą (romans opcjonalnie).
func new_game_act2(love: bool = false) -> void:
	new_game()
	S.day = 7
	S.week = 1
	S.jol = 60.0
	S.hist = []
	if love:
		S.affair = 2
		S.rumors = 2
	Act2.intro("deputy_love" if love else "promoted")

# Tryb testowy: w przeglądarce parametr ?test w adresie, na desktopie flaga --test lub edytor Godota.
func test_mode() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("new URLSearchParams(window.location.search).has('test')", true))
	return OS.has_feature("editor") or has_arg("--test")

func has_arg(a: String) -> bool:
	return OS.get_cmdline_user_args().has(a)

func brief(kind: String) -> void:
	var si: int = S.day - 1
	var sd: Dictionary = D.SEASONS[S.season]
	var lines: Array = []
	var btns: Array = []
	var info := overbook_info()
	var dirty: int = S.rooms.filter(func(r): return is_dirty(r)).size()
	var clean: int = free_rooms().size()
	var pending := 0
	for i in range(S.qi, S.queue.size()):
		if S.queue[i].kind in ["checkin", "noshow"]: pending += 1
	if kind == "am":
		lines.append({"t": "Sezon: %s. %s" % [sd.n, sd.note], "cls": "gold"})
		lines.append({"t": D.WDNOTE[si % 7], "cls": ""})
		lines.append({"t": "Portier na zmianie: %s." % D.PORTERS[S.porter].n, "cls": ""})
		for pl in S.pay_lines: lines.append({"t": pl, "cls": "pos"})
		if S.raised: lines.append({"t": "%s: „Panie %s, przypominam, że dostał Pan podwyżkę. Oczekuję teraz więcej: inicjatywy, ADR-u i zero wpadek.”" % [nm("jol_short"), nm("me_voc")], "cls": "neg"})
		if S.coffee_fee: lines.append({"t": "%s: „Od dziś kawa dla personelu jest płatna. Wyniki są słabe, a ja nie będę dokładać do kawusi.” (poczęstowanie kogoś kawą może Cię kosztować)" % nm("jol_short"), "cls": "neg"})
		var deps: int = S.rooms.filter(func(r): return r.occ != null and r.occ.nightsLeft <= 0).size()
		lines.append({"t": "Wymeldowania dziś: %d (do 11:00 pokoje zmieniają status z zajętych na brudne, potem sprząta %s). Pokoi czystych teraz: %d." % [deps, nm("wio"), clean], "cls": ""})
		if S.rumor_txt != "": lines.append({"t": S.rumor_txt, "cls": "neg"})
		if S.tad_txt != "": lines.append({"t": S.tad_txt, "cls": "pos"})
	else:
		lines.append({"t": "Popołudnie i wieczór. Czyste: %d · sprzątane: %d · zajęte: %d · do przyjazdu jeszcze %d rezerwacji." % [clean, dirty, occupied_count(), pending], "cls": "gold"})
		for l in S.log: lines.append({"t": l, "cls": ""})
	lines.append({"t": "Przyjazdy dziś (%s):" % ("wszystkie" if kind == "am" else "jeszcze oczekiwani"), "cls": "gold"})
	var shown := 0
	for i in range(S.qi, S.queue.size()):
		var it: Dictionary = S.queue[i]
		if it.kind in ["checkin", "noshow"]:
			var rs: Dictionary = it.res
			var tr := (" · IHG %s" % D.TIERS[rs.tier]) if (rs.tier >= 0 and rs.tier_shown) else ""
			lines.append({"t": "  %s  %s · %s · %s/noc · %d n.%s%s" % [U.hhmm(rs.arr_t), rs.name, D.TYPES[rs.type].n, U.zl(rs.rate), rs.nights, tr, " · [WIĘCEJ NIŻ MAMY]" if rs.over else ""], "cls": ""})
			shown += 1
	if shown == 0: lines.append({"t": "  (brak)", "cls": ""})
	if kind == "am":
		lines.append({"t": "Prognoza kolejnych dni (z samych rezerwacji, bez walk-inów):", "cls": "gold"})
		for f in forecast().slice(1):
			lines.append({"t": "  %s · %s · przyjazdy %d · wyjazdy %d · obłożenie %d%%%s" % [f.name, D.SEASONS[f.season].n.to_lower(), f.arr, f.dep, int(round(f.occ * 100.0 / nr_eff(f.d))), "  ⚠ overbooking %d" % f.over if f.over > 0 else ""], "cls": "neg" if f.over > 0 else ""})
	if info.over > 0:
		lines.append({"t": "⚠ OVERBOOKING dziś: brakuje %d pok. (po uwzględnieniu darmowych upgrade’ów do wyższych kategorii). Dopóki nie zdecydujesz, kogo przenieść, ktoś zostanie na recepcji bez pokoju." % info.over, "cls": "neg"})
		btns.append({"label": "Rozwiąż overbooking (kogo przenieść do hotelu partnerskiego?)", "cb": func(): Bump.open(func(): brief(kind)), "cls": "danger", "id": "bump"})
	var jtxt := ""
	if kind == "am":
		jtxt = "„Plan na dziś: przychód %s. Katalog: Queen %s, Standard %s, Superior %s, Premium %s, Apartament %s. Ceny mogę zmieniać w ciągu dnia, bo ja patrzę na obłożenie. Cel: %d%%.”" % [U.zl(S.target), U.zl(rack("QUE")), U.zl(rack("STD")), U.zl(rack("SUP")), U.zl(rack("PRM")), U.zl(rack("APT")), int(D.OCC_GOAL[S.season] * 100)]
	var d := {"title": ("Doba %d/%d · %s · RANO" % [S.day, S.week * 7, D.DAYN[si % 7]]) if kind == "am" else "Doba %d/%d · POPOŁUDNIE I WIECZÓR" % [S.day, S.week * 7],
		"text": ("Witaj na recepcji %s. Za oknami jarmark bożonarodzeniowy, w lobby kolejka, a w pokojach cegła i zielone kafle. Rano: wymeldowania, rozliczenia, reklamacje i usterki." % nm("hotel")) if (S.day == 1 and kind == "am") else ("Nowy dzień." if kind == "am" else "Czas na przyjazdy, walk-iny i nocne atrakcje."),
		"lines": lines, "buttons": btns}
	if jtxt != "": d["jolbox"] = {"who": nm("jol") + ", Dyrektor Sprzedaży", "text": jtxt, "goal": S.today.dir.t}
	d.buttons.append({"label": "Otwórz recepcję ▶" if kind == "am" else "Zacznij zmianę popołudniową ▶", "cb": next_guest, "cls": "gold", "id": "start" if kind == "am" else "pm"})
	modal(d)

# ---------------- cykl pokoi ----------------
func cancel_res(res: Dictionary, premium: float) -> void:
	res.status = "cancelled"
	for i in range(S.qi, S.queue.size()):
		if is_res_item(S.queue[i], res):
			S.queue.remove_at(i)
			break
	if res.arr == S.day and S.clock < 1300 and randf() < premium:
		var t: int = S.clock + U.ri(40, 150)
		var it := {"kind": "walkin", "t": t, "type": res.type}
		if res.get("nonref", false): it["prem"] = 1.25
		var pos: int = S.queue.size()
		for i in range(S.qi, S.queue.size()):
			if S.queue[i].t > t:
				pos = i
				break
		S.queue.insert(pos, it)
	changed.emit()

# przeniesienie rezerwacji na późniejszy dzień, w którym jest jeszcze miejsce; zwraca nowy dzień albo 0
func reschedule_res(res: Dictionary) -> int:
	res.status = "moving"   # żeby rezerwacja nie zajmowała miejsca samej sobie
	for d in range(maxi(S.day, res.arr) + 1, S.booked_to + 1):
		if not can_add(d, res.type, res.nights, 0): continue
		for i in range(S.qi, S.queue.size()):
			if is_res_item(S.queue[i], res):
				S.queue.remove_at(i)
				break
		res.arr = d
		res.status = "booked"
		changed.emit()
		return d
	res.status = "booked"
	return 0

func make_noshow(res: Dictionary) -> void:
	res.noshow = true
	if res.arr > S.day: return   # kolejkę na ten dzień zbuduje start_day
	for i in range(S.qi, S.queue.size()):
		if is_res_item(S.queue[i], res) and S.queue[i].kind == "checkin":
			S.queue.remove_at(i)
			break
	S.queue.append({"kind": "noshow", "res": res, "t": 1350 + U.ri(0, 30)})
	S.queue.sort_custom(func(a, b): return a.t < b.t)
	# po sortowaniu qi nadal wskazuje na pierwszy nieobsłużony element, bo t bieżącego <= reszty

func piotr_late_ok() -> bool:
	if S.act == 2 and S.sched == "extra": return true
	if S.today.piotr_ok == null:
		S.today.piotr_ok = randf() < clampf(0.35 + 0.15 * S.rel.pio, 0.05, 0.9)
	return S.today.piotr_ok

func mark_dirty(r: Dictionary, at: int, long: bool = false, piotr: bool = false) -> void:
	var ct := float(clampi(38 - 5 * S.rel.wio, 20, 60)) * Act2.ct_mul()
	if wio_mood() < -0.5: ct *= 1.15
	ct *= 1.0 + 0.06 * clampf(float(S.get("wio_ask", 0)) - 2.0, 0.0, 5.0)   # Wiola zirytowana ciągłymi prośbami
	if long: ct *= 2.5
	if r.type == "APT": ct *= 1.6
	if r.type == "QUE": ct *= 0.8
	if piotr:
		ct *= 1.3
		r.ready = at + int(ct)
		return
	var i := 0 if S.hsk[0] <= S.hsk[1] else 1
	var st: int = maxi(maxi(at, S.hsk[i]), 480)
	if st + int(ct) > 960:
		r.ready = 1440 + 480 + int(ct)   # po 16:00 nikt nie sprząta: pokój będzie czysty dopiero jutro
		return
	S.hsk[i] = st + int(ct)
	r.ready = st + int(ct)

func reg_of(id: int):
	for x in S.regs:
		if x.id == id: return x
	return null

func reg_update(o: Dictionary, rtype: String) -> void:
	if o.corp or o.ghost or o.norev: return
	if o.reg >= 0:
		var rg = reg_of(o.reg)
		if rg == null: return
		rg.visits += 1
		if o.sat <= 4.0:
			S.regs.erase(rg)
			S.log.append("%s (stały gość) odszedł rozczarowany i więcej się nie pojawi." % o.name)
		elif o.sat >= 8.0:
			S.log.append("%s (stały gość) wyjechał zadowolony. Wróci." % o.name)
	elif o.sat >= 8.5 and S.regs.size() < 12 and randf() < (0.4 if o.biz else 0.2):
		var g: Dictionary = o.g
		S.rid += 1
		S.regs.append({"id": 1000 + S.rid, "first": g.first, "sur": g.sur, "name": g.name, "nat": g.nat, "eth": g.get("eth", ""), "fem": g.fem, "wallet": g.wallet, "biz": o.biz, "look": g.look, "visits": 1, "until": S.day + 2,
			"type": rtype, "nights": clampi(o.nights, 1, 3), "tier": o.tier, "mem": "IHG %d" % U.ri(10000000, 99999999)})
		S.log.append("%s zapisał(a) się u Ciebie w pamięci jako przyszły stały gość." % o.name)

func coffee_jolanta() -> void:
	if not S.coffee_avail: return
	if porter_busy():
		toast("Portier jest teraz zajęty, kawa musi poczekać.")
		return
	S.coffee_avail = false
	S.last_coffee = S.day
	var pk: String = S.porter
	var pn: String = D.PORTERS[pk].n
	send_porter(20)
	var q: Dictionary = {"grz": [0.85, 0.15, 0.0], "bog": [0.6, 0.4, 0.0], "pat": [0.35, 0.65, 0.0], "mar": [0.1, 0.35, 0.55]}[pk]
	var r := randf()
	var d := 0.0
	var t := ""
	if r < q[0]:
		d = 4.0 if pk == "grz" else (3.0 if pk == "bog" else (2.0 if pk == "pat" else 2.0))
		t = "%s zaniósł %s kawę. Smakowała. „Panie %s, to było miłe. Wie Pan, kto tu pamięta o ludziach.”" % [pn, nm("jol_short"), nm("me_voc")]
	elif r < q[0] + q[1]:
		t = U.pick(["%s zaniósł kawę. %s wypiła łyk, kiwnęła głową i wróciła do tabletu. Ani słowa, ale też bez grymasu.", "%s postawił kawę na biurku. %s nawet nie podniosła wzroku znad arkusza. Kawa stygnie, nikt nie wie, czy zauważyła gest.", "%s zaniósł kawę. „Dziękuję” padło machinalnie, bez patrzenia. Efekt na razie żaden."]) % [pn, nm("jol_short")]
	else:
		d = -3.0
		t = "%s zaniósł kawę. %s wypiła łyk i odstawiła ją bez słowa. „Kto to parzył?” Cały piętrowy zapach przyszedł z recepcji." % [pn, nm("jol_short")]
	S.jol = clampf(S.jol + d, -20.0, 100.0)
	var ln: Array = []
	if d != 0.0: ln.append({"t": "%s: %s%d pkt" % [nm("jol_short"), "▲ +" if d > 0 else "▼ ", int(d)], "cls": "pos" if d > 0 else "neg"})
	else: ln.append({"t": "%s: bez zmian" % nm("jol_short"), "cls": ""})
	changed.emit()
	modal({"title": "Kawa dla Jolanty", "text": t, "lines": ln, "buttons": [{"label": "Wracam do gości ▶", "cb": func(): pass, "cls": "gold", "id": "next"}]})

func coffee_given() -> void:
	if S.coffee_fee:
		S.coffee_debt += 1
		if randf() < 0.25:
			S.jol = clampf(S.jol - 3.0, -20, 100)
			toast("%s: „Panie %s, kawa jest teraz płatna. Pięć złotych do skarbonki.” (−3 pkt)" % [nm("jol_short"), nm("me_voc")])
			changed.emit()

func depart_room(r: Dictionary, review_it: bool = true) -> void:
	var o: Dictionary = r.occ
	if o == null: return
	r.occ = null
	reg_update(o, r.type)
	var at: int = maxi(o.leave_at, 420)
	var stag: bool = o.get("stag", false) and randf() < 0.7
	var mess: bool = (o.jet2 and randf() < 0.4) or stag
	mark_dirty(r, at, o.long or mess, o.get("piotr_clean", false))
	if stag:
		S.today.extra -= 150
		S.rel.wio = clampi(S.rel.wio - 1, -10, 10)
		S["pio_news"] = int(S.get("pio_news", 0)) + 1
		S.log.append("Pokój %s po wieczorze kawalerskim: wymioty w łazience i na wykładzinie. Sprzątanie trwa dwa razy dłużej (−150 zł). %s jest wściekła, a Piotr już zaciera ręce." % [r.id, nm("wio")])
		toast("%s: „Pokój %s?! Zarzygany! Moje dziewczyny nie będą tego sprzątać do jutra!”" % [nm("wio"), r.id])
	elif mess:
		S.today.extra -= 120
		S.log.append("Pokój %s po gościach Jet2Holiday wygląda jak po festiwalu (zarzygana łazienka). Sprzątanie trwa dwa razy dłużej, koszt dodatkowego prania: −120 zł." % r.id)
	S.today.departed += 1
	if o.bad:
		var loss: int = o.rate * o.nights - int(o.get("dep", 0))
		S.today.extra -= loss
		if o.get("runner", false):
			S.log.append("%s (%s) wyszedł(-a) bez płacenia. Zaufanie nie popłaciło (−%s)." % [o.name, r.id, U.zl(loss)])
			S.jol = clampf(S.jol - 5.0, -20, 100)
			S.boz.alert = mini(S.boz.alert + 1, 5)
			toast("Gość z pokoju %s wyszedł bez płacenia. Jolanta nie będzie zadowolona (−5 pkt)." % r.id)
		else: S.log.append("Chargeback: %s (%s) – karta zablokowana, pobyt niezapłacony (−%s)." % [o.name, r.id, U.zl(loss)])
	if review_it and not o.corp and not o.long and not o.ghost and not o.norev and randf() < 0.65:
		review_occ(o, "pobyt w pokoju %s" % r.id)
		S.today.dep_revs += 1

func review_occ(o: Dictionary, ctx: String) -> void:
	review({"g": o.g}, o.sat, o.tags)
	if o.sat <= 3.0 and S.grudges.size() < 3: S.grudges.append({"g": o.g, "ctx": ctx})
	if o.sat >= 9.0 and o.wallet != "budget" and S.fans.size() < 3: S.fans.append({"g": o.g})

func sync_rooms() -> void:
	for r in S.rooms:
		var o = r.occ
		if o != null and o.nightsLeft <= 0 and not o.enc and o.leave_at <= S.clock:
			depart_room(r)

func jol_reprice() -> void:
	var load := float(occupied_count() + expected_remaining()) / nr_eff()
	var old: int = rack("STD")
	var goal: float = D.OCC_GOAL[S.season]
	if load > 0.93: S.dyn = clampf(S.dyn * 1.05, 0.85, 1.35)
	elif load < goal - 0.2 and S.clock > 900: S.dyn = clampf(S.dyn * 0.95, 0.85, 1.35)
	if rack("STD") != old:
		toast("%s zmieniła ceny: Standard %s (było %s). Zajęte %d/%d, przed nami %d przyjazdów." % [nm("jol_short"), U.zl(rack("STD")), U.zl(old), occupied_count(), nr_eff(), expected_remaining()])

func next_guest() -> void:
	S.piotr_active = false
	var nxt_t: int = S.queue[S.qi].t if S.qi < S.queue.size() else 99999
	if S.phase == "am" and nxt_t >= NOON:
		S.phase = "pm"
		S.clock = maxi(S.clock, NOON)
		sync_rooms()
		S.log.append("Rano wymeldowało się %d gości (opinie z wymeldowań: %d)." % [S.today.departed, S.today.dep_revs])
		changed.emit()
		brief("pm")
		return
	if S.qi >= S.queue.size():
		E = null
		changed.emit()
		toast("Kolejka pusta – możesz zamknąć dobę.")
		return
	# Bożena sprawdza, gdy zaliczyłeś wpadkę
	if S.boz.alert > 0 and S.today.boz_done < 1 and randf() < 0.5:
		S.today.boz_done += 1
		E = Chars.boz_check()
		changed.emit()
		return
	var it: Dictionary = S.queue[S.qi]
	S.qi += 1
	S.clock = maxi(S.clock, it.t)
	sync_rooms()
	jol_reprice()
	E = build_enc(it)
	if S.cover > 0 and it.kind in ["checkin", "walkin"] and Romance.porter_handle(E):
		S.cover -= 1
		if S.cover == 0: toast("Wracasz na recepcję.")
		changed.emit()
		next_guest()
		return
	if int(S.get("wait_pen", 0)) > 0:   # ten gość czekał, bo poprzedni gadał z recepcjonistą
		E.pat -= 18.0 * int(S.wait_pen)
		E.sat -= 0.6
		S["wait_pen"] = 0
		toast("Ten gość czekał przy ladzie dłużej, niż by chciał.")
	if S.lobby_dirty:
		E.sat -= 0.8
		E.tags.append("dirty")
	if it.kind in ["checkin", "walkin", "checkout"] and S.today.piotr_n < 2 and (S.piotr_pending or randf() < (0.22 if S.clock >= 1230 else 0.14)):
		S.piotr_pending = false
		Crew.piotr_start()
	if S.injury > 0: E.decay *= 1.25
	E.decay *= Act2.decay_mul()
	if it.kind in ["checkin", "walkin", "checkout"] and not S.piotr_active and S.visitor == null and S.today.visitors < 2 and randf() < (0.27 if S.act == 2 else 0.17):
		Chars.spawn_visitor()
	changed.emit()
	guest_arrived.emit(it.kind)

func build_enc(it: Dictionary) -> Dictionary:
	match it.kind:
		"checkin": return Stay.build_checkin(it)
		"noshow": return Stay.build_noshow(it)
		"walkin": return Stay.build_walkin(it)
		"noresv": return Events.noresv()
		"cancel_call": return Events.cancel_call()
		"hotelcall": return Hotels.incoming()
		"joloffice": return Romance.office()
		"a2group": return Act2.group_req(it)
		"a2boz": return Act2.boz_task(it)
		"a2fil": return Act2.fil_favor(it)
		"a2papers": return Act2.papers(it)
		"a2rooming": return Act2.rooming(it)
		"porterfix": return Romance.porterfix(it)
		"latecheck": return Events.latecheck(it)
		"checkout":
			depart_room(it.room, false)
			return Stay.build_checkout(it.occ)
		"group": return Stay.build_group()
	return Specials.build(it)

func menu_items() -> Array:
	if E == null or E.done: return []
	if S.visitor != null: return Chars.visitor_menu()
	if S.piotr_active: return Chars.piotr_menu()
	var m: Array = E.menu.call()
	if S.lobby_dirty and E.pay == null:
		m.append({"label": "Posprzątaj lobby sam (30 min)", "cls": "", "cb": Chars.clean_self})
		m.append({"label": "Zadzwoń po %s (on to uwielbia)" % nm("pio"), "cls": "", "cb": Chars.call_piotr})
	return m

func _process(delta: float) -> void:
	if S.is_empty() or paused or modal_open: return
	if S.visitor != null:
		S.visitor.t -= delta
		if S.visitor.t <= 0.0: Chars.visitor_expired()
	if E == null or E.done: return
	var mult := 2.0 if S.piotr_active else 1.0
	E.pat -= E.decay * mult * delta
	if E.pat <= 0.0:
		var e = E
		if e.kind == "special" and e.flags.get("no_walkout", false):
			e.pat = 1.0
			return
		if e.kind == "checkin": e.res.status = "lost"
		if e.kind == "checkout" and int(e.get("owed", 0)) > 0:   # wyszedł bez zapłacenia za pobyt: to samo co wypuszczenie gościa z długiem
			e.pay = null
			S.today.extra -= e.owed
			var o := Checkout.finish_fail(e, e.occ)
			o.sat = 2.0
			o.tags.append("wait")
			o.txt = "Gość nie doczekał się końca rozliczenia i wyszedł z długiem (%s za pobyt przepadło). Jolanta chce wiedzieć, jak to możliwe." % U.zl(e.owed)
			end(e, o)
			return
		end(e, {"txt": "Gość stracił cierpliwość, wymamrotał coś o „tej obsłudze” i wyszedł trzaskając drzwiami.", "sat": 2, "jol": -2, "tags": ["wait"]})

# ---------------- płatności ----------------
# back: gdy podane, zamiast „Anuluj płatność” są dwie osobne decyzje: powrót do rachunku i wypuszczenie gościa bez zapłaty
func ask_pay(e: Dictionary, amount: int, label: String, ok: Callable, fail: Callable, back: Callable = Callable()) -> void:
	e.pay = {"amount": amount, "label": label, "ok": ok, "fail": fail, "back": back, "card_tries": 0}
	e.say = "Do zapłaty: %s (%s). Gość preferuje: %s." % [U.zl(amount), label, D.PAYN[e.g.pay_pref]]
	changed.emit()

func pay_menu(e: Dictionary) -> Array:
	var p: Dictionary = e.pay
	var back: Callable = p.back
	var m: Array = [
		{"label": "Karta", "cls": "", "cb": func(): _pay(e, "card")},
		{"label": "Gotówka", "cls": "", "cb": func(): _pay(e, "cash")},
	]
	m += blik_btn(e)
	if back.is_valid():
		m.append({"label": "Wróć do rachunku", "cls": "", "cb": func():
			e.pay = null
			back.call()})
	m.append({"label": "Wypuść gościa bez płacenia" if back.is_valid() else "Anuluj płatność", "cls": "danger", "cb": func():
		var f: Callable = p.fail
		e.pay = null
		f.call()})
	return m + _trust_option(e)

func blik_btn(e: Dictionary) -> Array:
	if e.g.nat != "PL": return []   # cudzoziemcy nie znają BLIK-a
	return [{"label": "BLIK", "cls": "", "cb": func(): _pay(e, "blik")}]

func _trust_option(e: Dictionary) -> Array:
	var p: Dictionary = e.pay
	if e.kind not in ["checkin", "walkin"] or p.card_tries < 1 or not e.g.card_bad or p.amount < 300: return []
	var dep: int = U.r10(float(p.amount) * 0.2)
	return [{"label": "Zaufaj gościowi: depozyt %s gotówką (20%%), reszta przy wymeldowaniu" % U.zl(dep), "cls": "gold", "cb": func():
		e.pat -= 3
		S.today.cash += dep
		e.paid = true
		e.trust = {"paid": dep}
		var f: Callable = p.ok
		e.pay = null
		say("„Dziękuję za zaufanie. Resztę ureguluję przy wymeldowaniu, obiecuję.” (Niczego nie możesz być pewien.)")
		f.call()}]

func _pay(e: Dictionary, m: String) -> void:
	var p: Dictionary = e.pay
	e.pat -= 4
	var iss: Dictionary = e.get("issue", {})
	if m == "card":
		p.card_tries += 1
		if e.g.card_bad and not (p.card_tries > 1 and not iss.get("fraud", false) and randf() < (0.15 if e.g.wallet == "budget" else 0.55)):
			e.sat -= 0.3
			say("Terminal: ODRZUCONO. Gość: „To jakaś awaria! Przecież dziś rano działała…”")
			return
	if m != "card" and iss.get("k", "") == "fakecard":   # oszust z cudzą kartą nie wyłoży własnych pieniędzy
		say("„Nie, nie, tylko kartą. Innych pieniędzy przy sobie nie mam. Proszę spróbować jeszcze raz.” (nerwowo zerka na drzwi)")
		return
	if m == "cash" and e.g.wallet == "budget" and p.amount > 900:
		say("„Tyle gotówki nie mam przy sobie.”")
		return
	if m == "blik" and e.g.nat != "PL":
		say("„BLIK? What is BLIK?”")
		return
	if m == "cash": S.today.cash += p.amount
	else: S.today.card += p.amount
	if e.g.pay_pref != m: e.sat -= 0.2
	e.paid = true
	var ok: Callable = p.ok
	e.pay = null
	ok.call()

# ---------------- opinie i zakończenie ----------------
func review(e: Dictionary, sat: float, tags: Array) -> Dictionary:
	var g: Dictionary = e.g
	var pl: bool = g.nat == "PL"
	var temp: String = g.get("temp", "calm")
	var L: Dictionary = D.REV["pl" if pl else "en"]
	# rozrzut zależny od temperamentu: wybuchowi i drobiazgowi skaczą po skali, spokojni trzymają się środka
	var spread: float = {"calm": 0.5, "fussy": 0.9, "liar": 0.9, "forget": 0.8, "fiery": 1.6}.get(temp, 0.6)
	var bias: float = {"calm": 0.2, "fussy": -0.4, "liar": 0.0, "forget": 0.1, "fiery": 0.0}.get(temp, 0.0)
	var swing := 0.0
	if temp == "fiery": swing = 0.5 if sat >= 6.0 else -0.5
	var score := clampi(int(round(sat + bias + swing + U.rnd(-spread, spread))), 1, 10)
	var b := "lo" if score <= 3 else ("mid" if score <= 6 else ("hi" if score <= 8 else "top"))
	var t: String
	var TP: Dictionary = (D.REV_T if pl else D.REV_T_EN).get(temp, {})
	if TP.has(b) and randf() < 0.65: t = U.pick(TP[b])
	else: t = U.pick(L[b])
	var tg: Array = tags.filter(func(x): return D.TAGS.has(x) or D.TAGS2.has(x))
	if tg.size() > 0:
		# tagi z przebiegiem rozmowy (pomyłka gościa, zasady) mają pierwszeństwo
		var pri: Array = tg.filter(func(x): return D.TAGS2.has(x))
		var tk: String = U.pick(pri) if not pri.is_empty() else U.pick(tg)
		var s: String
		if D.TAGS2.has(tk):
			var T2: Array = D.TAGS2[tk]
			var pos: bool = score >= 6
			s = U.pick(T2[(0 if pos else 2) + (0 if pl else 1)])
		else:
			var T: Array = D.TAGS[tk]
			s = T[0 if pl else 1] if score >= 6 else T[2 if pl else 3]
		if s != "": t += " " + s
	if pl: t = Talk.gfix(t, g.get("fem", false))
	S.rs += score
	S.rn += 1.0
	var r := {"score": score, "text": t, "name": "%s %s." % [g.first, (g.sur as String).substr(0, 1)], "flag": g.flag, "site": U.pick(["Booking.com", "Google", "TripAdvisor", "Expedia"]), "day": S.day}
	S.reviews.push_front(r)
	S.today.revs.append(r)
	return r

func end(e: Dictionary, o: Dictionary) -> void:
	if e.done: return
	e.done = true
	var tags: Array = o.get("tags", e.tags)
	S.today.served += 1
	S.clock += 5
	var sat: float = float(o.get("sat", e.sat))
	sat -= maxf(0.0, (45.0 - e.pat) / 45.0) * 1.8
	if e.pat < 45 and not tags.has("wait"): tags = tags + ["wait"]
	sat = clampf(sat, 1.0, 10.0)
	if o.has("store"):
		o.store.sat = sat
		o.store.tags = tags
	var rev := float(o.get("rev", 0))
	S.today.extra += rev
	var jol := float(o.get("jol", 0))
	if jol < 0: jol *= boz_factor() * (1.3 if S.raised else 1.0)
	jol = float(int(round(jol)))
	S.jol = clampf(S.jol + jol, -20.0, 100.0)
	if not o.get("no_review", false): Crew.after_enc(sat, jol, o.get("err", false))
	if o.get("err", false) or jol <= -4: S.boz.alert = mini(S.boz.alert + 2, 5)
	elif S.boz.alert > 0: S.boz.alert -= 1
	var rv = null
	if not o.get("no_review", false) and (o.get("always", false) or randf() < 0.88):
		rv = review(e, sat, tags)
	if rv != null and sat <= 3.0 and S.grudges.size() < 3 and e.kind != "special_char":
		S.grudges.append({"g": e.g, "ctx": e.title})
	if rv != null and sat >= 9.0 and e.g.wallet != "budget" and S.fans.size() < 3:
		S.fans.append({"g": e.g})
	if o.has("later"): S.later.append(o.later)
	if o.has("requeue"):
		var nt: Dictionary = {"kind": "checkin", "res": o.requeue, "t": U.ri(905, 965), "early_done": true, "kept": o.get("kept", {})}
		var pos: int = S.queue.size()
		for i in range(S.qi, S.queue.size()):
			if S.queue[i].t > nt.t:
				pos = i
				break
		S.queue.insert(pos, nt)
	if o.has("rel"):
		for k in o.rel: S.rel[k] = clampi(S.rel[k] + int(o.rel[k]), -10, 10)
	if jol >= 3: toast(U.pick(D.JOLQ.pos))
	elif jol <= -3: toast("%s: „Za TO dostaje Pan podwyżkę, panie %s?”" % [nm("jol_short"), nm("me_voc")] if S.raised else U.pick(D.JOLQ.neg))
	var lines: Array = []
	for nt in e.get("notes", []): lines.append({"t": str(nt), "cls": "pos"})
	if o.has("rel"):
		for k in o.rel:
			var rv2: int = int(o.rel[k])
			if rv2 != 0 and k != "":
				lines.append({"t": "Relacja z %s: %s%d" % [nm(k), "▲ +" if rv2 > 0 else "▼ ", rv2], "cls": "pos" if rv2 > 0 else "neg"})
	if rev != 0.0: lines.append({"t": "Przychód dodatkowy: %s%s" % ["+" if rev > 0 else "", U.zl(rev)], "cls": "pos" if rev > 0 else "neg"})
	if jol != 0.0:
		var why := jol_why(o, jol, rev, sat, tags)
		lines.append({"t": "%s: %s%d pkt%s" % [nm("jol_short"), "▲ +" if jol > 0 else "▼ ", int(jol), (" (" + why + ")") if why != "" else ""], "cls": "pos" if jol > 0 else "neg"})
	changed.emit()
	modal({"title": "Wynik rozmowy", "text": o.txt, "lines": lines, "review": rv if not o.get("no_review", false) else null, "no_rv_note": o.get("no_review", false),
		"buttons": [{"label": "Następny gość ▶", "cb": next_guest, "cls": "gold", "id": "next"}]})

# krótkie uzasadnienie zmiany punktów u Jolanty: z pola why, a gdy go brak, z danych wyniku
func jol_why(o: Dictionary, jol: float, rev: float, sat: float, tags: Array) -> String:
	if o.has("why"): return str(o.why)
	var w: Array = []
	if jol > 0:
		if rev > 0: w.append("dodatkowy przychód dla hotelu")
		if sat >= 8.0: w.append("zadowolony gość")
		if tags.has("recog") or tags.has("upgrade"): w.append("dobra sprzedaż lub upgrade")
		if w.is_empty(): w.append("sprawa załatwiona po jej myśli")
	else:
		if o.get("err", false): w.append("błąd w rozliczeniu lub reklamacja")
		if rev < 0 or int(o.get("waive", 0)) > 0: w.append("utracony przychód")
		if sat <= 4.0: w.append("niezadowolony gość i zła opinia")
		if tags.has("rude"): w.append("opryskliwa obsługa")
		if w.is_empty(): w.append("decyzja niezgodna z jej oczekiwaniami")
	return ", ".join(w)

func sell_rooms(type: String, qty: int, nights: int, rate: int, name: String, wallet: String, norev: bool = false) -> int:
	var n := 0
	for i in qty:
		var cand: Array = free_rooms(type)
		if cand.is_empty():
			for t in D.ORDER.slice(D.TYPES[type].tier + 1):
				cand = free_rooms(t)
				if not cand.is_empty(): break
		if cand.is_empty(): break
		var r: Dictionary = cand[0]
		var g := mk_guest(wallet)
		g.name = name
		g.first = name.get_slice(" ", 0)
		g.sur = name.get_slice(" ", 1)
		var o := mk_occ(g, nights, rate, {"sat": 7.5, "norev": norev})
		r.occ = o
		n += 1
		if D.TYPES[r.type].tier >= 3: S.today.premium += 1
	return n

func no_room(e: Dictionary) -> void:
	end(e, {"txt": "Hotel jest pełny (albo pokoje czekają na sprzątanie). Gość odchodzi z walizką w stronę konkurencji. Nie Twoja wina: tyle że to pokój, którego nie sprzedałeś.", "sat": 4, "jol": 0, "tags": ["upgrade"], "no_review": true})

# ---------------- zamknięcie doby ----------------
func close_day(force: bool = false) -> void:
	if modal_open or S.is_empty(): return
	var left: int = S.queue.size() - S.qi + (1 if (E != null and not E.done) else 0)
	if left > 0 and not force:
		modal({"title": "Zamknąć dobę?", "text": "W kolejce czeka jeszcze %d zdarzeń (przyjazdy, rozmowy, no-show). Nieobsłużeni odejdą rozczarowani, a Jolanta zapamięta, że zamknąłeś dobę przed czasem." % left,
			"buttons": [{"label": "Tak, zamknij dobę", "cb": func(): close_day(true), "cls": "danger"}, {"label": "Wróć do gości", "cb": func(): pass, "cls": ""}]})
		return
	var jolD := 0.0
	var lines: Array = []
	if left > 0:
		for i in left: review({"g": mk_guest("mid")}, 2.0, ["wait"])
		jolD -= 2.0 * left
		lines.append({"t": "%d zdarzeń nieobsłużonych (%d pkt)." % [left, -2 * left], "cls": "neg"})
	# kto miał przyjechać dziś i nie został obsłużony, nie zajmuje już miejsca w kolejnych dniach
	for res in S.book:
		if res.status == "booked" and res.arr <= S.day: res.status = "lost"
	# opinie od gości przeniesionych do innych hoteli
	for b in S.bumped:
		if b.get("done", false): continue
		b.done = true
		var res: Dictionary = b.res
		var sat: float = 3.0 if b.forced else (4.2 + b.comp / 150.0)
		if res.tier >= 2: sat -= 1.5
		elif res.tier >= 1: sat -= 0.8
		var g := mk_guest(res.wallet, {"nat": res.nat, "fem": res.fem, "first": res.first, "sur": res.sur, "eth": res.get("eth", "")})
		var rv := review({"g": g}, sat, ["upgrade"])
		lines.append({"t": "Opinia od przeniesionego gościa (%s): %d/10." % [res.name, rv.score], "cls": "neg" if rv.score <= 5 else ""})
	S.bumped = S.bumped.filter(func(b): return not b.get("done", false))
	var occn := 0
	var room_rev := 0
	for r in S.rooms:
		var o = r.occ
		if o == null: continue
		occn += 1
		room_rev += o.rate
		o.nightsLeft -= 1
	var T: Dictionary = S.today
	var nre: int = nr_eff()
	var occ := occn / float(nre)
	var adr := float(room_rev) / occn if occn > 0 else 0.0
	var revpar := room_rev / float(nre)
	var total: float = room_rev + T.extra
	var ratio: float = total / S.target
	var dok := dir_ok(T.dir, adr, occ)
	var avg_rev := -1.0
	if T.revs.size() > 0:
		avg_rev = 0.0
		for r in T.revs: avg_rev += r.score
		avg_rev /= T.revs.size()
	var ob: bool = T.over0 > 0 or T.bumps > 0
	var rc := clampf((ratio - 1.0) * 55.0, -18.0, 18.0)
	if ob: rc = maxf(rc, 0.0)   # overbooking to wina Jolanty, nie recepcji
	jolD += rc
	jolD += 7.0 if dok else -4.0
	var og: float = D.OCC_GOAL[S.season]
	if occn >= nre:
		jolD += 8.0 + (4.0 if ob else 0.0)
		lines.append({"t": "100%% obłożenia%s! Jolanta jest w siódmym niebie." % (" mimo overbookingu" if ob else ""), "cls": "pos"})
	elif ob:
		var pen := minf(12.0, 5.0 + 2.0 * (nre - occn))
		jolD -= pen
		lines.append({"t": "Przeniosłeś gości (lub był overbooking), a hotel NIE jest pełny (%d/%d). To najgorsza kombinacja: −%d pkt." % [occn, nre, int(pen)], "cls": "neg"})
	else:
		jolD += clampf((occ - og) * 30.0, -6.0, 5.0)
	if avg_rev >= 0.0: jolD += (avg_rev - 7.5) * 2.0
	var waived: float = float(T.get("waived", 0.0))
	if waived > 0.0:
		var tgt: float = float(S.target)
		if total >= tgt:
			pass   # cel wyrobiony: budżet dobrej woli nie ma znaczenia
		elif total + waived >= tgt * 0.97:
			var gp := minf(8.0, 2.0 + waived / 60.0)
			jolD -= gp
			lines.append({"t": "%s sprawdziła, skąd brak wyrobienia celu: zdjęte pozycje (%s) zrobiły różnicę. −%d pkt." % [nm("jol_short"), U.zl(waived), int(gp)], "cls": "neg"})
		elif waived >= 200.0:
			jolD -= 1.0
			lines.append({"t": "Rozdane rachunki (%s zdjętych pozycji) nie pomagają, ale %s ma większe zmartwienia niż cel. −1 pkt." % [U.zl(waived), nm("jol_short")], "cls": "neg"})
	jolD -= minf(12.0, T.incidents * 4.0)
	jolD -= maxf(0.0, T.freeUp - 2) * 2.0
	jolD -= maxf(0.0, T.deepDisc - 1) * 2.0
	if S.raised and jolD < 0: jolD *= 1.25
	if T.cancel_acc > 0 and occn < nre and og >= 0.95:
		var cp := minf(8.0, 3.0 + 2.0 * T.cancel_acc)
		jolD -= cp
		lines.append({"t": "Zgodziłeś się na anulacje bez opłat, a hotel nie jest pełny (%d/%d). −%d pkt." % [occn, nre, int(cp)], "cls": "neg"})
	jolD = float(int(round(jolD)))
	S.jol = clampf(S.jol + jolD, -20.0, 100.0)
	S.hist.append({"ratio": ratio, "day": S.day, "occ": occ, "adr": adr, "revpar": revpar, "total": total, "jolD": jolD, "season": S.season})
	var band := "great" if jolD >= 10 else ("ok" if jolD >= 0 else ("bad" if jolD >= -10 else "awful"))
	var msg: String = U.pick(D.JOL[band])
	if T.freeUp > 2: msg += " „I przestań rozdawać upgrade’y jak na wyprzedaży.”"
	if T.deepDisc > 1: msg += " „Stawki poniżej 80% katalogu? Naprawdę?”"
	var fin := "fired" if S.jol <= 0 else ("end" if S.day >= S.week * 7 else "next")
	var table: Array = [
		["Sezon", D.SEASONS[S.season].n, ""], ["Obłożenie", "%d/%d (%d%%) · cel %d%%" % [occn, nre, int(round(occ * 100)), int(round(og * 100))], "pos" if occ >= og else ""],
		["ADR", U.zl(adr), ""], ["RevPAR", U.zl(revpar), ""], ["Przychód z pokoi", U.zl(room_rev), ""],
		["Przychód dodatkowy (netto)", U.zl(T.extra), "neg" if T.extra < 0 else "pos"], ["Koszt przeniesień (po stronie sprzedaży)", U.zl(T.bump_cost), ""],
		["Razem vs plan " + U.zl(S.target), "%s (%d%%)" % [U.zl(total), int(round(ratio * 100))], "pos" if ratio >= 1.0 else "neg"],
		["Gotówka / karty", "%s / %s" % [U.zl(T.cash), U.zl(T.card)], ""],
		["Wymeldowani / przeniesieni / no-show", "%d / %d / %d" % [T.departed, T.bumps, T.noshow], ""],
		["Nowe opinie dziś", "brak" if avg_rev < 0.0 else "%d · śr. %.1f/10" % [T.revs.size(), avg_rev], ""],
		["Ocena hotelu", "★ %.2f" % rating(), ""],
		["Cel dnia", ("✔ " if dok else "✘ ") + T.dir.t, "pos" if dok else "neg"]]
	var btn: Dictionary
	if fin == "next": btn = {"label": "Otwórz nową dobę ▶", "cb": func(): S.day += 1; start_day(), "cls": "gold", "id": "nextday"}
	elif fin == "fired": btn = {"label": "Wezwano Cię na dywanik… ▶", "cb": func(): Campaign.ending("fired"), "cls": "gold", "id": "final"}
	else: btn = {"label": "Podsumowanie tygodnia ▶", "cb": func(): Campaign.week_end(), "cls": "gold", "id": "final"}
	changed.emit()
	modal({"title": "Night Audit · doba %d/%d" % [S.day, S.week * 7], "table": table, "lines": lines,
		"jolbox": {"who": "%s: %s%d pkt (razem %d/100)" % [nm("jol_short"), "▲ +" if jolD >= 0 else "▼ ", int(jolD), int(S.jol)], "text": msg, "goal": ""}, "buttons": [btn]})
