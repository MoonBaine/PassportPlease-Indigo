extends Node
# Muzyka w tle (autoload "Music"). Gra pętlę lo-fi z audio/music/ (wygenerowaną przez tools/gen_lofi.py)
# albo dowolne pliki .ogg/.mp3/.wav wrzucone do tego folderu (kilka plików = playlista po kolei).
# Brzmienie zależy od pory doby (S.clock): rano jasno, wieczorem i w nocy ciszej i bardziej przytłumiono.
# Pauza i okna modalne (np. Night Audit) tłumią muzykę. W trybie headless i botów nic się nie dzieje.

const DIR := "res://audio/music"
const BUS := "Music"
const SETTINGS := "user://settings.cfg"
const BASE_DB := -15.0
# klucze pory doby: godzina -> [filtr dolnoprzepustowy Hz, korekta głośności dB]; 24 = to samo co 0
const DAY_KEYS := [[0.0, 2600.0, -5.0], [6.0, 2600.0, -5.0], [9.0, 9000.0, 0.0],
		[17.0, 9000.0, 0.0], [21.0, 3600.0, -2.5], [24.0, 2600.0, -5.0]]

var enabled := true
var volume := 0.5                # 0..1
var active := false              # false w headless / botach

var player: AudioStreamPlayer
var lp: AudioEffectLowPassFilter
var bus_i := -1
var tracks: Array = []
var cur := 0
var cutoff := 6000.0
var gain_db := 0.0

func _ready() -> void:
	_load_settings()
	if DisplayServer.get_name() == "headless" or "--bot" in OS.get_cmdline_user_args():
		set_process(false)
		return
	tracks = _find_tracks()
	if tracks.is_empty():
		set_process(false)
		return
	AudioServer.add_bus()
	bus_i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus_i, BUS)
	AudioServer.set_bus_send(bus_i, "Master")
	lp = AudioEffectLowPassFilter.new()
	lp.cutoff_hz = cutoff
	AudioServer.add_bus_effect(bus_i, lp)
	player = AudioStreamPlayer.new()
	player.bus = BUS
	player.finished.connect(_next)
	add_child(player)
	active = true
	_play(0)
	_apply()

func _find_tracks() -> Array:
	var out: Array = []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	var names: Array = []
	for f in d.get_files():
		var n := String(f).trim_suffix(".import").trim_suffix(".remap")   # w eksporcie pliki mają przyrostki
		if n.get_extension().to_lower() in ["ogg", "mp3", "wav"] and not names.has(n):
			names.append(n)
	names.sort()
	for n in names:
		var st = load(DIR + "/" + n)
		if st is AudioStream:
			out.append(st)
	return out

func _play(i: int) -> void:
	cur = i % tracks.size()
	var st: AudioStream = tracks[cur]
	if st is AudioStreamOggVorbis or st is AudioStreamMP3:
		st.loop = tracks.size() == 1       # jedna pętla zapętla się sama, playlista idzie po kolei
	player.stream = st
	player.play()

func _next() -> void:
	_play(cur + 1)

# ---------------------------------------------------------------- ustawienia
func set_enabled(on: bool) -> void:
	enabled = on
	_save_settings()
	_apply()

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_save_settings()
	_apply()

func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		enabled = bool(c.get_value("audio", "music_on", true))
		volume = clampf(float(c.get_value("audio", "music_vol", 0.5)), 0.0, 1.0)

func _save_settings() -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS)                       # zachowaj inne sekcje, jeśli kiedyś powstaną
	c.set_value("audio", "music_on", enabled)
	c.set_value("audio", "music_vol", volume)
	c.save(SETTINGS)

func _apply() -> void:
	if not active: return
	player.stream_paused = not enabled or volume <= 0.001
	player.volume_db = BASE_DB + linear_to_db(maxf(volume, 0.001))

# ---------------------------------------------------------------- pora doby
func _day_curve(h: float) -> Vector2:
	for i in range(DAY_KEYS.size() - 1):
		var a: Array = DAY_KEYS[i]
		var b: Array = DAY_KEYS[i + 1]
		if h >= a[0] and h <= b[0]:
			var t: float = (h - a[0]) / maxf(b[0] - a[0], 0.001)
			t = t * t * (3.0 - 2.0 * t)
			return Vector2(exp(lerpf(log(a[1]), log(b[1]), t)), lerpf(a[2], b[2], t))
	return Vector2(6000.0, 0.0)

func _process(delta: float) -> void:
	if not active or not enabled: return
	var h := 12.0
	if not G.S.is_empty():
		h = fmod(float(G.S.clock) / 60.0, 24.0)
	var k := _day_curve(h)
	var target_cut: float = k.x
	var target_db: float = k.y
	if G.modal_open:
		target_db -= 5.0
	if G.paused:
		target_cut = minf(target_cut, 1500.0)
		target_db -= 3.0
	var s := 1.0 - exp(-delta * 1.8)
	cutoff = exp(lerpf(log(cutoff), log(target_cut), s))
	gain_db = lerpf(gain_db, target_db, s)
	lp.cutoff_hz = cutoff
	AudioServer.set_bus_volume_db(bus_i, gain_db)
