@tool
extends Node2D

const STONE := Color("#0c111a")
const EDGE := Color("#272e3b")
const SHADOW := Color("#05070c")
const COPPER := Color("#745039")


func _draw() -> void:
	_polygon(PackedVector2Array([
		Vector2(-640, 0), Vector2(-609, -264), Vector2(-502, -358),
		Vector2(-469, -461), Vector2(-396, -345), Vector2(-345, -332),
		Vector2(-331, -480), Vector2(-245, -498), Vector2(6, -678),
		Vector2(191, -521), Vector2(271, -477), Vector2(282, -316),
		Vector2(362, -351), Vector2(415, -454), Vector2(459, -353),
		Vector2(548, -248), Vector2(591, 0),
	]), SHADOW)
	var wall := PackedVector2Array([
		Vector2(-610, -5), Vector2(-572, -267), Vector2(-422, -337),
		Vector2(-307, -298), Vector2(-301, -479), Vector2(-191, -477),
		Vector2(2, -650), Vector2(185, -493), Vector2(252, -473),
		Vector2(258, -290), Vector2(397, -332), Vector2(517, -244), Vector2(559, -5),
	])
	_polygon(wall, STONE)
	_stonework(wall)

	for bay: Vector3 in [Vector3(-456, -128, 0.63), Vector3(-317, -185, 0.80),
			Vector3(-186, -228, 0.78), Vector3(168, -230, 0.81),
			Vector3(302, -171, 0.71), Vector3(433, -136, 0.53)]:
		_window(Vector2(bay.x, bay.y), bay.z)
	_window(Vector2(2, -415), 1.16)

	var doorway := Vector2(0, -10)
	_arch(doorway, 130, 254, SHADOW)
	_arch(doorway, 114, 238, COPPER.darkened(0.35))
	_arch(doorway, 105, 228, EDGE.darkened(0.28))
	_arch(doorway, 93, 212, Color("#110d12"))
	_arch(doorway, 82, 196, Color("#050508"))
	_door_details()

	var buttresses := PackedVector2Array([Vector2(-579, -235), Vector2(-378, -365), Vector2(-139, -436),
		Vector2(142, -417), Vector2(355, -345), Vector2(529, -264)])
	for tip in buttresses:
		_polygon(PackedVector2Array([tip, tip + Vector2(20, 42), Vector2(tip.x + 35, -2),
			Vector2(tip.x - 35, -2), tip + Vector2(-14, 56)]), SHADOW)
		draw_line(tip + Vector2(-2, 20), Vector2(tip.x - 20, -11), EDGE, 2.0, true)
		draw_line(Vector2(tip.x - 26, -15), Vector2(tip.x + 28, -15), EDGE.darkened(0.23), 2.0, true)

	for step in 3:
		var width := 213.0 + 32.0 * step
		var y := -12.0 + 4.0 * step
		var tread := Rect2(-width * 0.5, y, width, 4.0)
		draw_rect(tread, EDGE.darkened(0.24 + step * 0.12))
	draw_circle(Vector2(2, -18), 38.0, Color(0.86, 0.46, 0.21, 0.045))

	var rng := RandomNumberGenerator.new()
	rng.seed = 31971
	for index in 43:
		var x := rng.randf_range(-577.0, 520.0)
		var y := rng.randf_range(-5.2, 0.0)
		var tint := Color(0.61, 0.40, 0.25, rng.randf_range(0.12, 0.43))
		draw_line(Vector2(x, y), Vector2(x + rng.randf_range(5.0, 24.0), y), tint, 1.0, true)

	_lamp_glow(Vector2(-176, -96))
	_lamp_glow(Vector2(182, -99))


func _stonework(wall: PackedVector2Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9703
	for row in 27:
		var start := -620.0 + (22.0 if row % 2 == 0 else 0.0)
		var y := -28.0 - row * 23.0
		for bay in 30:
			var base := Vector2(start + bay * 43.0, y)
			var right := base + Vector2(43.0, 0.0)
			if not Geometry2D.is_point_in_polygon(base, wall) or not Geometry2D.is_point_in_polygon(right, wall):
				continue
			var joint := Color(0.035, 0.053, 0.085, rng.randf_range(0.20, 0.58))
			draw_line(base, right, joint, 1.1, true)
			draw_line(base + Vector2.DOWN * 1.3, right + Vector2.DOWN * 1.3, Color(0.27, 0.29, 0.36, 0.083), 0.8, true)
			var upper := base + Vector2.UP * 23.0
			if Geometry2D.is_point_in_polygon(upper, wall):
				draw_line(base, upper, joint, 1.0, true)
			if rng.randf() < 0.27:
				draw_line(base + Vector2(5.0, -4.0), base + Vector2(rng.randf_range(6.0, 34.0), -5.0),
					Color(0.59, 0.49, 0.40, 0.12), 1.0, true)


func _door_details() -> void:
	for side in [-1.0, 1.0]:
		var bottom := Vector2(63.0 * side, -10.0)
		var hinge := Vector2(63.0 * side, -113.0)
		var rim := PackedVector2Array([bottom, hinge, Vector2(35.0 * side, -151.0), Vector2(12.0 * side, -165.0)])
		draw_polyline(rim, Color("#302531"), 1.6, true)
		for offset in [28.0, 86.0]:
			var band := Vector2(36.0 * side, -offset)
			draw_line(band - Vector2(26, 0), band + Vector2(26, 0), Color("#221e2a"), 3.0, true)
			for spacing in [-16.0, 15.0]:
				draw_circle(band + Vector2(spacing, 0.0), 1.35, Color("#806448"))
		var handle := Vector2(10.0 * side, -57.0)
		draw_arc(handle, 3.8, 0.0, TAU, 12, COPPER, 1.3, true)
		var pillar := Vector2(104.0 * side, -10.0)
		for height in [33.0, 62.0, 104.0]:
			var line := pillar + Vector2.UP * float(height)
			draw_line(line - Vector2.RIGHT * 8.0, line + Vector2.RIGHT * 8.0, Color("#302739"), 1.1, true)
	draw_line(Vector2(1, -149), Vector2(1, -9), Color("#c28752"), 1.6, true)


func _window(foot: Vector2, size: float) -> void:
	_arch(foot, 26.0 * size, 120.0 * size, SHADOW)
	_arch(foot, 20.0 * size, 111.0 * size, COPPER.darkened(0.38))
	_arch(foot + Vector2.UP * 4.0, 16.0 * size, 100.0 * size, Color("#987043"))
	_arch(foot + Vector2.UP * 7.0, 12.0 * size, 92.0 * size, Color("#513634"))
	draw_line(foot + Vector2.UP * 9.0, foot + Vector2.UP * 92.0 * size, STONE, 2.0, true)
	draw_line(foot + Vector2(-17.0 * size, -35.0 * size), foot + Vector2(17.0 * size, -35.0 * size), STONE, 2.0, true)


func _arch(foot: Vector2, half_width: float, height: float, tint: Color) -> void:
	var points := PackedVector2Array([foot + Vector2(-half_width, 0.0)])
	for side in [-1.0, 1.0]:
		for step in 9:
			var t := float(step) / 8.0
			if side > 0.0:
				t = 1.0 - t
			var x: float = side * half_width * (1.0 - pow(t, 2.6))
			var y := -height * lerpf(0.54, 1.0, t)
			var point := foot + Vector2(x, y)
			if points[-1] != point:
				points.append(point)
	points.append(foot + Vector2(half_width, 0.0))
	_polygon(points, tint)


func _lamp_glow(point: Vector2) -> void:
	for radius in [46.0, 34.0, 24.0, 16.0, 10.0]:
		draw_circle(point, radius, Color(1.0, 0.55, 0.24, 0.027))
	draw_line(point + Vector2(0.0, -26.0), point + Vector2(0.0, 13.0), SHADOW, 4.0, true)
	draw_rect(Rect2(point - Vector2(5.0, 9.0), Vector2(10.0, 18.0)), Color("#f1ba79"))
	draw_line(point + Vector2(-6.0, -9.0), point + Vector2(6.0, -9.0), SHADOW, 3.0, true)
	draw_line(point + Vector2(-6.0, 9.0), point + Vector2(6.0, 9.0), SHADOW, 3.0, true)


func _polygon(points: PackedVector2Array, tint: Color) -> void:
	draw_colored_polygon(points, tint)
