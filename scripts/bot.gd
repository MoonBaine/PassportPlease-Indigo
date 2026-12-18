extends Node
# Bot testowy: uruchom z `-- --bot [--smart]`. Gra przez API logiki (G) i raportuje wynik na stdout.

var smart := false
var stats := {"enc": 0, "forced": 0, "kinds": {}}

func start(s: bool) -> void:
	smart = s
	run()

func pick_btn(m: Array, label_part: String):
	for b in m:
		if (b.label as String).contains(label_part): return b
	return null

func run() -> void:
	await get_tree().process_frame
	G.new_game()
	if "--act2" in OS.get_cmdline_user_args():
		Act2.setup()
		G.S.affair = 2
		G.S.lobby = 2
		if "--clean" in OS.get_cmdline_user_args():
			G.S.affair = 0
			G.S.affair_off = true
			G.S.ev_jol = 2
			G.S.team = 3
	if "--affair" in OS.get_cmdline_user_args():
		G.S.affair = 1
		G.S.lobby = 2
	var steps := 0
	var enc_steps := 0
	var last = null
	var max_days := 0
	while steps < 30000:
		steps += 1
		if steps % 40 == 0: await get_tree().process_frame
		if G.modal_open:
			var m: Dictionary = G.cur_modal
			if m.has("rooms"):
				var pick = null
				for r in m.rooms:
					if r.ok and (pick == null or (smart and r.tag in ["zgodny", "upgrade"] and (pick.tag != "zgodny" or r.tag == "zgodny"))): pick = r
				if pick != null and (smart or randf() < 0.9):
					G.modal_close()
					m.on_room.call(pick.id)
					continue
				G.modal_close()
				continue
			var btns: Array = m.get("buttons", [])
			var chosen = btns[0]
			if "--verbose" in OS.get_cmdline_user_args() and str(m.get("title", "")).begins_with("Night Audit"):
				var T: Dictionary = G.S.today
				print("AUDIT d%d extra=%d bumps=%d noshow=%d inc=%d revs=%s served=%d" % [G.S.day, T.extra, T.bumps, T.noshow, T.incidents, JSON.stringify(T.revs.map(func(x): return x.score)), T.served])
				for r in m.table: print("   ", r[0], " = ", r[1])
				for l in m.lines: print("   ! ", l.t)
			if "--raise" in OS.get_cmdline_user_args() and str(m.get("title", "")).begins_with("Koniec tygodnia"):
				G.S.invest = 6
				for b in btns:
					if (b.label as String).contains("podwyżk"): chosen = b
				G.modal_close()
				chosen.cb.call()
				continue
			if str(m.get("title", "")).begins_with("Overbooking: kogo"):
				chosen = btns[0] if (smart or randf() < 0.7) else btns[btns.size() - 1]
				G.modal_close()
				chosen.cb.call()
				continue
			for b in btns:
				if b.get("id", "") in ["again"]:
					print("BOT DONE jol=%d rating=%.2f days=%d enc=%d forced=%d hist=%s kinds=%s" % [G.S.jol, G.rating(), G.S.hist.size(), stats.enc, stats.forced, JSON.stringify(G.S.hist.map(func(x): return [int(x.occ * 100), int(x.adr), int(x.total), x.jolD])), JSON.stringify(stats.kinds)])
					get_tree().quit()
					return
				if b.get("id", "") in ["start", "pm", "next", "nextday", "final", "bumpdone"]: chosen = b
			G.modal_close()
			chosen.cb.call()
			continue
		var E = G.E
		if E == null:
			if G.S.qi >= G.S.queue.size():
				G.S.jol = 90.0
				G.close_day(true)
			else:
				G.next_guest()
			continue
		if E != last:
			last = E
			enc_steps = 0
			stats.enc += 1
			var key: String = E.kind + ":" + E.title.substr(0, 18)
			stats.kinds[key] = stats.kinds.get(key, 0) + 1
		enc_steps += 1
		if enc_steps > 50:
			stats.forced += 1
			print("FORCE END ", E.title)
			G.S.piotr_active = false
			G.end(E, {"txt": "bot", "sat": 5})
			continue
		act(E)
	print("BOT STEP LIMIT")
	get_tree().quit()

func act(E: Dictionary) -> void:
	var m: Array = G.menu_items()
	if m.is_empty():
		G.end(E, {"txt": "bot-empty", "sat": 5})
		return
	if G.S.piotr_active or G.S.visitor != null:
		m[0].cb.call()
		return
	if E.pay != null:
		if "--trust" in OS.get_cmdline_user_args():
			for bb in m:
				if (bb.label as String).begins_with("Zaufaj"):
					bb.cb.call()
					return
		(pick_btn(m, "Karta") if smart else m.pick_random()).cb.call()
		return
	if E.nego != null and not E.get("deal", false):
		if smart or randf() < 0.7:
			var p: int = U.r10(E.W * 0.97) if smart else U.r10(G.rack(E.type) * U.rnd(0.8, 1.15))
			Stay.propose(E, p)
			return
	var b = null
	if smart:
		b = smart_pick(E, m)
	if b == null: b = m.pick_random()
	b.cb.call()

func smart_pick(E: Dictionary, m: Array):
	if E.kind == "noshow":
		return pick_btn(m, "Obciąż") if E.tries < 2 else pick_btn(m, "Zwolnij")
	if E.kind == "checkin" or E.kind == "walkin":
		var iss: Dictionary = E.issue
		if Stay.needs_alt(E) and not E.get("alt_shown", false): return pick_btn(m, "drugi dokument")
		if iss.fraud or iss.k == "underage" or (Stay.needs_alt(E) and not E.g.alt):
			return pick_btn(m, "Odmów zameldowania")
		if E.kind == "checkin" and Stay.no_room_for(E) and E.get("room") == null: return pick_btn(m, "przenieś TEGO")
		if E.kind == "walkin" and (G.free_rooms(E.type).is_empty() or G.spare_total() <= 0) and E.get("room") == null: return pick_btn(m, "Odmów (brak")
		if not E.get("asked_tier", false): return pick_btn(m, "członkostwo")
		if E.has("reg") and not E.get("greeted", false): return pick_btn(m, "Przywitaj jak")
		if E.get("asked_tier", false) and E.tier < 0 and not E.get("signup_tried", false) and E.kind == "checkin": return pick_btn(m, "zapis do IHG")
		if E.get("tier", -1) >= 0 and E.get("tier_known", false) and not E.get("recog", false): return pick_btn(m, "Rozpoznaj status")
		if E.get("tier", -1) >= 3 and E.get("tier_known", false) and not E.has("amen"): return pick_btn(m, "welcome amenity")
		if E.get("early", false) and E.get("room") == null and G.free_rooms(E.type).is_empty(): return pick_btn(m, "Przechowaj bagaż")
		if E.get("room") == null: return pick_btn(m, "Wybierz pokój")
		if not E.get("paid", false) and Stay.due_amt(E) > 0: return pick_btn(m, "Pobierz płatność")
		return pick_btn(m, "Zamelduj")
	if E.kind == "group":
		return pick_btn(m, "Zatwierdź")
	if E.kind == "checkout":
		if not E.checked: return pick_btn(m, "Sprawdź w systemie")
		return pick_btn(m, "Pobierz pełną") if E.legit else pick_btn(m, "Zdejmij sporną")
	for x in m:
		if x.get("cls", "") == "good": return x
	return m[0]
