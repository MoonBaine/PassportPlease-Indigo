class_name Nations
# Składa D.NATS z plików danych NationsA i NationsB (listy napisów rozdzielane przecinkami).
# Pozycja może mieć przyrostek pochodzenia ~a/~s/~e/~l (wygląd), a nazwisko formę żeńską po ukośniku.

const ETH_SKIN := {"a": [4, 5, 5, 4, 3], "s": [2, 3, 3, 4], "e": [0, 1, 1, 2], "l": [2, 2, 3, 3, 1]}

static func _split(s: String) -> Array:
	var out: Array = []
	for p in s.split(","):
		var t := p.strip_edges()
		if t != "": out.append(t)
	return out

static func build() -> Dictionary:
	var all := {}
	for src in [NationsA.DATA, NationsB.DATA]:
		for k in src:
			var d: Dictionary = src[k]
			var N := {"w": float(d.w), "wk": float(d.get("wk", 1.0)), "bz": float(d.get("bz", 1.0)), "hs": float(d.get("hs", 1.0)),
				"flag": d.flag, "code": d.code, "cn": d.cn, "m": _split(d.m), "f": _split(d.f), "s": [], "talk": d.get("talk", {})}
			for s in _split(d.s):
				var eth := ""
				var t: String = s
				var ti := t.rfind("~")
				if ti >= 0:
					eth = t.substr(ti + 1)
					t = t.substr(0, ti)
				var parts := t.split("/")
				N.s.append([parts[0], parts[1] if parts.size() > 1 else parts[0], eth])
			all[k] = N
	return all

# rozbija pozycję imienia: [czyste imię, pochodzenie]
static func first_of(raw: String) -> Array:
	var ti := raw.rfind("~")
	if ti < 0: return [raw, ""]
	return [raw.substr(0, ti), raw.substr(ti + 1)]

# losuje imię i nazwisko; zwraca {first, sur, eth}
static func roll_name(N: Dictionary, fem: bool) -> Dictionary:
	var fr: Array = first_of(U.fresh("nf" + str(fem) + str(N.code), N.f if fem else N.m, 14))
	var sn: Array = U.fresh("ns" + str(N.code), N.s, 20)
	var eth: String = sn[2] if sn[2] != "" else fr[1]
	return {"first": fr[0], "sur": sn[1] if fem else sn[0], "eth": eth}
