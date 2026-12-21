extends Node
# Efekty dźwiękowe (autoload "Sfx"). Na razie dzwonek na ladzie, gdy gość podchodzi na zameldowanie
# (sygnał G.guest_arrived). Kolejne efekty (stempel, telefon) dopisuj w SOUNDS i wołaj Sfx.play("nazwa").
# W headless i z --bot nic nie robi. Ustawienie wł./wył. w user://settings.cfg (sekcja audio, klucz sfx_on).

const SETTINGS := "user://settings.cfg"
const SOUNDS := {"bell": "res://audio/sfx/bell.ogg"}
const BASE_DB := -7.0

var enabled := true
var active := false
var player: AudioStreamPlayer
var streams := {}

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		enabled = bool(c.get_value("audio", "sfx_on", true))
	if DisplayServer.get_name() == "headless" or "--bot" in OS.get_cmdline_user_args():
		return
	for k in SOUNDS:
		var st = load(SOUNDS[k])
		if st is AudioStream:
			streams[k] = st
	player = AudioStreamPlayer.new()
	player.volume_db = BASE_DB
	add_child(player)
	active = not streams.is_empty()
	G.guest_arrived.connect(_on_guest)

func _on_guest(kind: String) -> void:
	if kind in ["checkin", "walkin"]:
		play("bell")

func play(name: String) -> void:
	if not active or not enabled or not streams.has(name): return
	player.stream = streams[name]
	player.play()

func set_enabled(on: bool) -> void:
	enabled = on
	var c := ConfigFile.new()
	c.load(SETTINGS)
	c.set_value("audio", "sfx_on", enabled)
	c.save(SETTINGS)
