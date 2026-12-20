class_name RelBar
extends Control
# Pasek relacji -10..+10: środek to zero, w prawo zielony, w lewo czerwony.

var value := 0

func _init(v: int = 0) -> void:
	value = v
	custom_minimum_size = Vector2(60, 14)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), Color("0c1f19"))
	draw_rect(Rect2(0, 0, w, h), Color("2f6b57"), false, 1.0)
	var mid := w / 2.0
	var f: float = clampf(float(value) / 10.0, -1.0, 1.0)
	if f > 0.0: draw_rect(Rect2(mid, 2, (w / 2.0 - 2) * f, h - 4), Color("4cc38a"))
	elif f < 0.0: draw_rect(Rect2(mid + (w / 2.0 - 2) * f, 2, (w / 2.0 - 2) * -f, h - 4), Color("ef6b6b"))
	draw_line(Vector2(mid, 0), Vector2(mid, h), Color("9fb8a8"), 1.0)
