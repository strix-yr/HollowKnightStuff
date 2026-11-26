@tool
extends Node2D

const STREET_EDGE := 57960.0
const DARK_IRON := Color(0.023, 0.044, 0.094)
const WET_IRON := Color(0.123, 0.204, 0.316)
const WET_STONE := Color(0.27, 0.39, 0.55, 0.36)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6305
	for start in [-1740.0, -890.0, 480.0, 1540.0]:
		_draw_railing(start, rng.randi_range(2, 4))
		_draw_wet_stone(start + 110.0, rng)
	_draw_bollards(744.0)
	_draw_bollards(-1310.0)
	for direction in [-1.0, 1.0]:
		var distance := 2780.0
		while distance < STREET_EDGE - 500.0:
			var x: float = distance * direction
			if rng.randf() < 0.72:
				_draw_railing(x, rng.randi_range(2, 5))
			else:
				_draw_bollards(x)
			_draw_wet_stone(x + rng.randf_range(-380.0, 270.0), rng)
			distance += rng.randf_range(1180.0, 2800.0)


func _draw_railing(start: float, bays: int) -> void:
	var span := 50.0
	var end := start + span * bays
	var upper := 237.0
	var lower := 272.0
	for y in [upper, lower]:
		draw_line(Vector2(start, y), Vector2(end, y), DARK_IRON, 4.0, true)
		draw_line(Vector2(start, y - 1.2), Vector2(end, y - 1.2), WET_IRON, 1.1, true)
	for bay in bays:
		var center := start + (bay + 0.5) * span
		draw_arc(Vector2(center, upper + 1.0), 18.0, 0.0, PI, 14, DARK_IRON, 2.7, true)
		draw_arc(Vector2(center, lower - 1.0), 18.0, PI, TAU, 14, DARK_IRON, 2.7, true)
		draw_circle(Vector2(center, (upper + lower) * 0.5), 3.2, WET_IRON, false, 1.4, true)
		draw_line(Vector2(center, upper), Vector2(center, upper + 11.0), WET_IRON, 1.2, true)
	for post in bays + 1:
		var x := start + post * span
		if post == 0 or post == bays:
			draw_line(Vector2(x, 224), Vector2(x, 290), DARK_IRON, 8.0, true)
			draw_line(Vector2(x - 1.5, 225), Vector2(x - 1.5, 285), WET_IRON, 1.6, true)
			draw_circle(Vector2(x, 221), 5.0, DARK_IRON, true, -1.0, true)
			draw_arc(Vector2(x, 221), 5.0, PI, TAU, 10, WET_IRON, 1.4, true)
			draw_rect(Rect2(x - 7.0, 281.0, 14.0, 8.0), DARK_IRON)
		else:
			draw_line(Vector2(x, 231), Vector2(x, 278), DARK_IRON, 3.5, true)


func _draw_bollards(center: float) -> void:
	for offset in [-32.0, 23.0]:
		var x: float = center + offset
		draw_line(Vector2(x, 269), Vector2(x, 289), DARK_IRON, 9.0, true)
		draw_circle(Vector2(x, 268), 6.5, DARK_IRON, true, -1.0, true)
		draw_arc(Vector2(x, 268), 5.6, PI, TAU, 10, WET_IRON, 1.3, true)
		draw_rect(Rect2(x - 8.0, 284.0, 16.0, 5.0), DARK_IRON)
	var ring := Vector2(center + 10.0, 342.0)
	draw_circle(ring, 9.0, DARK_IRON, false, 4.0, true)
	draw_arc(ring, 10.0, PI, TAU, 12, WET_IRON, 1.45, true)


func _draw_wet_stone(center: float, rng: RandomNumberGenerator) -> void:
	for index in rng.randi_range(6, 10):
		var x := center + rng.randf_range(-120.0, 120.0)
		var y := rng.randf_range(289.0, 299.0)
		draw_line(Vector2(x, y), Vector2(x + rng.randf_range(3.0, 22.0), y - 0.45),
			WET_STONE, rng.randf_range(0.7, 1.15), true)
