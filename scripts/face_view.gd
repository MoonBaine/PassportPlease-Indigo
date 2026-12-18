class_name FaceView
extends Control

var look: Dictionary = {}
var mood := "neutral"
var px := 5.0
var full := false

func _init(l: Dictionary = {}, p: float = 5.0, m: String = "neutral") -> void:
	look = l
	px = p
	mood = m
	custom_minimum_size = Vector2(20 * p, 22 * p)
	size = custom_minimum_size

func _draw() -> void:
	if look.is_empty(): return
	draw_rect(Rect2(Vector2.ZERO, size), Color("9fb8a8"))
	if full: Px.person(self, look, mood, Vector2(0, 0), px, false)
	else: Px.person(self, look, mood, Vector2(0, -2.5 * px), px, true)
