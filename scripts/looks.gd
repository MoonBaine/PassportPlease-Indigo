class_name Looks
# Generator wyglądu gości: 5 kolorów oczu, 20 fryzur w 10 kolorach, 31 strojów,
# zarost, wąsy, okulary, czapki. Rysowanie jest w Px (pixel.gd).

const EYES := ["4a2c15", "3b7bd6", "3f9a5a", "7a8a96", "a1752b"]   # brąz, niebieskie, zielone, szare, piwne
# czarny, ciemny brąz, brąz, blond, rudy, siwy, biały, fiolet, róż, turkus
const HAIRS := ["1c1410", "3b2416", "6b4423", "dcc47e", "b8501f", "9a9a9a", "e6e6e6", "8b3fd0", "ee5fa7", "1fb5b0"]
const SKINS := ["f7dcc4", "f4d3b5", "e6b48c", "cf9569", "a8714a", "7b4b2e"]
const SKIN_BY_NAT := {
	"IN": [2, 3, 3, 4, 4, 5], "ES": [1, 2, 2, 3], "IT": [1, 2, 2, 3], "FR": [0, 1, 1, 2], "UA": [0, 1, 1, 2],
	"PL": [0, 1, 1, 1, 2], "DE": [0, 1, 1, 2], "GB": [0, 1, 1, 2], "US": [0, 1, 1, 2],
	"NL": [0, 1, 1], "SE": [0, 0, 1], "NO": [0, 0, 1], "DK": [0, 0, 1], "CZ": [0, 1, 1], "HU": [0, 1, 1, 2],
	"PT": [1, 2, 2, 3], "IE": [0, 0, 1], "AT": [0, 1, 1], "GR": [1, 2, 2, 3], "TR": [1, 2, 2, 3], "IL": [1, 2, 2, 3],
	"JP": [0, 1, 1, 2], "KR": [0, 1, 1], "CN": [0, 1, 1, 2], "BR": [1, 2, 3, 3, 4, 5], "CA": [0, 1, 1, 2], "NG": [4, 5, 5, 5],
	"ZA": [0, 1, 3, 4, 5, 5], "MX": [2, 2, 3, 3, 4], "AU": [0, 1, 1, 2],
}
# narodowości, w których włosy są prawie zawsze ciemne
const DARK_HAIR := ["IN", "JP", "KR", "CN", "NG", "TR", "IL", "MX", "BR"]

# fryzury: 0 krótkie, 1 długie, 2 łysy, 3 czub, 5 miska, 6 loki, 7 do ramion, 8 bardzo krótkie, 9 siwe boki (starszy pan),
# 10 irokez, 11 afro, 12 koczek, 13 kucyk, 14 boby, 15 dwa kucyki, 16 przedziałek, 17 sterczące, 18 zaczesane do tyłu, 19 mullet, 20 dready
const STYLES_M := [0, 0, 2, 3, 5, 6, 8, 10, 11, 12, 13, 16, 16, 17, 18, 18, 19, 20]
const STYLES_F := [1, 1, 5, 6, 7, 7, 8, 11, 12, 13, 14, 14, 15, 16, 17, 18, 20]

# kind: rodzaj rysowania. Pola dodatkowe: tie, vest, stripe, ... (patrz Px._outfit)
const OUTFITS := [
	{"k": "suit", "n": "garnitur granatowy z czerwonym krawatem", "c": ["1f2a5c", "162040"], "a": ["b3262e", "8a1f2d"], "tie": true},
	{"k": "suit", "n": "garnitur grafitowy z niebieskim krawatem", "c": ["3a3d44", "2f3238"], "a": ["2f6bd0", "3b82f6"], "tie": true},
	{"k": "suit", "n": "czarny garnitur, koszula rozpięta", "c": ["15151a", "1b1b22"], "a": ["f8fafc"], "tie": false},
	{"k": "suit", "n": "brązowy garnitur z zielonym krawatem", "c": ["5a3e2b", "6b4a33"], "a": ["2f7a55", "b8761f"], "tie": true},
	{"k": "suit", "n": "jasny garnitur z poszetką", "c": ["9aa0a8", "b7a98f"], "a": ["e5484d", "f0b429", "3b82f6"], "tie": false, "pocket": true},
	{"k": "suit", "n": "garnitur w prążki ze złotym krawatem", "c": ["22262f", "2a2f3d"], "a": ["d4a63a"], "tie": true, "stripe": "v"},
	{"k": "suit", "n": "garnitur z kamizelką", "c": ["3b3b3f", "47403a"], "a": ["8a1f2d", "1f5a40"], "tie": true, "vest": true},
	{"k": "shirt", "n": "biała koszula z krawatem", "c": ["f1f3f6"], "a": ["2f6bd0", "1f2a5c", "b3262e"], "tie": true},
	{"k": "shirt", "n": "błękitna koszula z ciemnym krawatem", "c": ["a8c8ee", "b9d3f2"], "a": ["1f2a5c", "3a1f2e"], "tie": true},
	{"k": "shirt", "n": "koszula w paski z krawatem", "c": ["eef2f8"], "a": ["b3262e", "2f7a55"], "tie": true, "stripe": "v", "s2": "7fa6d9"},
	{"k": "shirt", "n": "koszula z podwiniętymi rękawami", "c": ["f1f3f6", "d9e6f5", "e8d9c4"], "a": ["8a8f98"], "tie": false, "rolled": true},
	{"k": "blouse", "n": "bluzka z apaszką", "c": ["f1d9e3", "d9e6f5", "e8e0f4", "f6efe0"], "a": ["b3262e", "2f6bd0", "1f7a6a", "8b3fd0"]},
	{"k": "tee", "n": "koszulka jednokolorowa", "c": ["3b82f6", "10b981", "e08a2e", "b04a6a", "6b7280", "e5e7eb", "7c3aed"]},
	{"k": "tee", "n": "koszulka w paski", "c": ["f1f3f6", "1f2a5c"], "a": ["1f2a5c", "d9d9d9", "b3262e"], "stripe": "h"},
	{"k": "tee", "n": "koszulka z nadrukiem", "c": ["e5e7eb", "f0b429", "10b981", "3b82f6"], "a": ["e5484d", "1f2a5c", "7c3aed"], "print": true},
	{"k": "tee", "n": "koszulka w serek", "c": ["4b5563", "7c8a5a", "b04a6a", "1f2a5c"], "vneck": true},
	{"k": "tee", "n": "koszulka z zespołem", "c": ["15151a", "1b1b22"], "a": ["f8fafc"], "band": true},
	{"k": "hoodie", "n": "bluza z kapturem", "c": ["6b7280", "1f2a5c", "7c8a5a", "8b5e3c", "b04a6a", "15151a"], "a": ["f8fafc"]},
	{"k": "hoodie", "n": "bluza rozpinana", "c": ["4b5563", "2f3a5a", "5a3e2b", "15151a"], "zip": true},
	{"k": "hoodie", "n": "bluza z nadrukiem", "c": ["15151a", "e08a2e", "10b981", "6b7280"], "a": ["f0b429", "e5484d", "f8fafc"], "print": true},
	{"k": "hoodie", "n": "bluza dwukolorowa", "c": ["1f2a5c", "3a3d44"], "a": ["e5484d", "f0b429", "10b981"], "block": true},
	{"k": "parka", "n": "parka z futerkiem", "c": ["4e5a3a", "3a4a3f", "5a5f3a"], "a": ["b8a98a", "9a9a9a"]},
	{"k": "denim", "n": "kurtka jeansowa", "c": ["3a5f8f", "4a6fa0", "2f4a73"], "a": ["f1f3f6", "15151a", "b3262e"]},
	{"k": "leather", "n": "skórzana kurtka", "c": ["1b1b1f", "2a1f1a"], "a": ["15151a", "f1f3f6", "b3262e"]},
	{"k": "rags", "n": "znoszony płaszcz łatany", "c": ["3a3a2e", "4a4338", "36404a"], "a": ["6b4a2e", "5a6a4a", "7a2e2e"]},
	{"k": "polo", "n": "koszulka polo", "c": ["10b981", "3b82f6", "f1f3f6", "e08a2e", "1f2a5c", "b04a6a"]},
	{"k": "sweater", "n": "sweter w norweski wzór", "c": ["6b4a33", "1f3a5c", "7a2a3a", "4a5a3a", "6b6f78"], "a": ["f1f3f6", "e8c46a"]},
	{"k": "blouse", "n": "elegancka bluzka z kokardą", "c": ["15151a", "1f2a5c", "7a2a3a", "1f5a40"], "a": ["f8fafc", "d4a63a"], "bow": true},
	{"k": "hawaii", "n": "koszula hawajska", "c": ["e08a2e", "3b82f6", "10b981", "e5484d"], "a": ["f8fafc"]},
	{"k": "track", "n": "dres", "c": ["15151a", "1f2a5c", "b3262e", "2f3a5a"], "a": ["f8fafc", "f0b429"]},
	{"k": "overcoat", "n": "elegancki płaszcz z futrzanym kołnierzem", "c": ["2a2a32", "3a2a2a", "20303a", "4a3f35"], "a": ["8a8a8a", "c9c2a8"]},
]
# które stroje do jakiego portfela / typu
const OUT_BUDGET := [12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 25, 28, 29, 7, 26]
const OUT_MID := [7, 8, 9, 10, 11, 12, 13, 14, 15, 17, 18, 22, 25, 26, 27, 28, 0, 1, 20, 23]
const OUT_RICH := [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 27, 30, 30, 23, 26, 25]
const OUT_STREET := [24, 24, 21, 17, 17, 18, 24]
const OUT_BIZ := [0, 1, 2, 5, 6, 7, 8, 11, 27]
const OUT_FEM := [11, 27, 26, 25, 12, 13, 15, 17, 18, 22, 8, 7, 0, 1, 30, 14]
const FEM_OK := [0, 1, 2, 3, 4, 5, 6, 7, 8, 11, 12, 13, 14, 15, 17, 18, 22, 25, 26, 27, 28, 30, 23]

static func _pick(a: Array):
	return a[randi() % a.size()]

static func _wchoice(a: Array, w: Array) -> int:
	var t := 0.0
	for x in w: t += x
	var r := randf() * t
	for i in a.size():
		r -= w[i]
		if r <= 0.0: return a[i]
	return a[a.size() - 1]

# role: "guest" | "street" | "biz"
static func make(wallet: String, fem: bool, age: int = 40, nat: String = "PL", role: String = "guest", eth: String = "") -> Dictionary:
	var L := {"wallet": wallet, "fem": fem}
	# skóra wg narodowości
	var sk_i: int = _pick(Nations.ETH_SKIN[eth]) if Nations.ETH_SKIN.has(eth) else _pick(SKIN_BY_NAT.get(nat, [0, 1, 2]))
	if nat == "IN": sk_i = _pick(SKIN_BY_NAT["IN"])
	L.skin = Color(SKINS[sk_i])
	var dark: bool = eth in ["a", "s", "e"] or nat in DARK_HAIR
	L.eye = Color(_pick(EYES))
	if (sk_i >= 4 or dark) and randf() < 0.9: L.eye = Color(EYES[0])
	# --- fryzura ---
	var st: int = _pick(STYLES_F if fem else STYLES_M)
	if age >= 60 and (fem or randf() < 0.5): st = 9 if not fem else _pick([7, 14, 8, 12])
	if age >= 60 and not fem and randf() < 0.3: st = 2
	if (eth == "a" or nat == "NG" or (nat in ["ZA", "BR"] and sk_i >= 4)) and randf() < 0.45: st = _pick([11, 20, 6, 8, 2] if not fem else [11, 20, 6, 12, 14, 7, 13])
	if age >= 45 and not fem and randf() < 0.25: st = 2
	if age >= 30 and st == 15: st = 13
	if wallet == "rich" and st in [10, 20, 3] and randf() < 0.75: st = _pick([16, 18, 14] if fem else [16, 18, 0])
	if role == "biz" and st in [10, 20, 17, 11] and randf() < 0.8: st = _pick([16, 18, 0, 14] if fem else [16, 18, 0])
	L.style = st
	# --- kolor włosów ---
	var hi: int = _wchoice([0, 1, 2, 3, 4, 5, 6], [18, 24, 22, 14, 8, 6, 2])
	if dark: hi = _wchoice([0, 1, 2], [70, 24, 6])
	elif nat in ["SE", "NO", "DK", "IE"] and randf() < 0.4: hi = _pick([3, 3, 4, 2])
	if age >= 60: hi = _pick([5, 5, 6, 6, 5, 1]) if randf() < 0.85 else hi
	elif age >= 45 and randf() < 0.28: hi = 5
	if dark and age >= 50 and age < 60 and randf() < 0.3: hi = 5
	var crazy := 0.0
	if age < 36: crazy = 0.10
	if wallet == "budget" and age < 36: crazy = 0.18
	if st in [10, 17, 15, 20, 11]: crazy += 0.22
	if wallet == "rich" or role == "biz": crazy *= 0.12
	if role == "street": crazy = 0.0
	if randf() < crazy: hi = _pick([7, 8, 9, 7, 9, 8, 3])
	L.hair = Color(HAIRS[hi])
	var natural: bool = hi < 7
	# kolor zarostu: zwykle jak włosy, a przy farbowanych brąz
	var fh: Color = L.hair if natural else Color(HAIRS[1])
	if age >= 55 and randf() < 0.6: fh = Color(HAIRS[5])
	L.fh = fh
	# --- strój ---
	var pool: Array = OUT_MID
	if role == "street": pool = OUT_STREET
	elif role == "biz": pool = OUT_BIZ
	elif wallet == "budget": pool = OUT_BUDGET
	elif wallet == "rich": pool = OUT_RICH
	if fem: pool = pool.filter(func(i): return i in FEM_OK)
	if pool.is_empty(): pool = OUT_FEM
	var oid: int = _pick(pool)
	set_outfit(L, oid)
	# --- zarost, wąsy ---
	L.beardstyle = 0
	L.stachestyle = 0
	if not fem and st != 9:
		var bp := 0.28 if age >= 24 else 0.1
		if role == "street": bp = 0.6
		if randf() < bp:
			L.beardstyle = _pick([1, 1, 2, 2, 3, 4, 5, 6, 7, 8])
		if randf() < 0.17 or L.beardstyle == 8:
			L.stachestyle = _pick([1, 2, 2, 3, 4, 5]) if L.beardstyle in [0, 2, 3, 5, 7] else 0
		if L.beardstyle == 8: L.stachestyle = 1
		if st == 9 and randf() < 0.3: L.stachestyle = 2
	if not fem and st == 9 and randf() < 0.35: L.stachestyle = _pick([2, 4])
	# --- okulary ---
	L.glasses = false
	L.gstyle = 0
	if randf() < (0.34 if age >= 45 else 0.22):
		L.glasses = true
		L.gstyle = _pick([1, 2, 2, 3, 4, 5, 6, 7] if fem else [1, 2, 3, 4, 4, 6, 7, 2])
		if not fem and L.gstyle == 5: L.gstyle = 1
		L.gcol = Color(_pick(["14141a", "14141a", "3a2a22", "a3173f", "1f3a5c", "b8761f", "8a8f98", "2f7a55", "7c3aed"] if (fem or randf() < 0.3) else ["14141a", "14141a", "3a2a22", "8a8f98", "1f3a5c"]))
	# --- czapki ---
	L.hat = 0
	var hp := 0.14 if wallet == "budget" else (0.06 if wallet == "mid" else 0.04)
	if role == "street": hp = 0.5
	if st == 2 and not fem: hp += 0.1
	if randf() < hp:
		L.hat = _pick([1, 1, 2, 2] if role != "biz" and wallet != "rich" else [3])
		if role == "street": L.hat = _pick([2, 2, 1])
		if (L.hat == 3) and fem: L.hat = 1
		L.hatc = Color(_pick(["15151a", "1f2a5c", "b3262e", "4e5a3a", "6b7280", "e08a2e", "3b82f6"] if L.hat != 3 else ["2a2a32", "5a3e2b", "8a8f98"]))
	# --- drobiazgi ---
	L.earring = fem and randf() < 0.35 or ((not fem) and randf() < 0.06)
	L.freckles = randf() < 0.08 and sk_i <= 2 and not dark
	L.old = age >= 60
	L.heavy = randf() < (0.12 if not fem else 0.09)
	L.round = L.heavy and randf() < 0.5
	return L

static func set_outfit(L: Dictionary, oid: int) -> void:
	var d: Dictionary = OUTFITS[oid]
	L.outfit = oid
	L.cloth = Color(_pick(d.c))
	L.acc = Color(_pick(d.a)) if d.has("a") else Color("f8fafc")
	L.acc2 = Color(d.get("s2", "7fa6d9"))

# garnitur biznesowy (np. korporacja)
static func suit(L: Dictionary) -> void:
	set_outfit(L, _pick([0, 1, 2, 5, 6]))
	if L.fem and L.style in [10, 20]: L.style = 18

static func outfit_name(L: Dictionary) -> String:
	if not L.has("outfit"): return ""
	return OUTFITS[L.outfit].n
