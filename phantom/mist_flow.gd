extends RefCounted

const COLUMNS := 48
const ROWS := 30
const CELLS := COLUMNS * ROWS
const MAX_SPEED := 740.0

var bounds: Rect2
var texture: ImageTexture
var phase := 0.0
var image := Image.create_empty(COLUMNS, ROWS, false, Image.FORMAT_RGBA8)
var velocity := PackedVector2Array()
var density := PackedFloat32Array()
var next_velocity := PackedVector2Array()
var next_density := PackedFloat32Array()
var resting_density := PackedFloat32Array()
var cell_size: Vector2

func _init(area: Rect2) -> void:
	bounds = area
	cell_size = area.size / Vector2(COLUMNS, ROWS)
	velocity.resize(CELLS)
	density.resize(CELLS)
	next_velocity.resize(CELLS)
	next_density.resize(CELLS)
	resting_density.resize(ROWS)
	image.fill(Color8(128, 128, 128))
	texture = ImageTexture.create_from_image(image)
	for row in ROWS:
		var height := cell_size.y * (ROWS - row - 0.5)
		var baseline := 0.11 + 0.76 * exp(-height / 103.0)
		resting_density[row] = baseline
		for col in COLUMNS:
			density[row * COLUMNS + col] = baseline

func push_actor(point: Vector2, movement: Vector2, radius: float, delta: float) -> void:
	var center := (point - bounds.position) / cell_size
	var reach := Vector2(radius, radius) / cell_size
	var force := (movement / delta).limit_length(MAX_SPEED)
	for row in range(maxi(0, floori(center.y - reach.y)), mini(ROWS, ceili(center.y + reach.y))):
		for col in range(maxi(0, floori(center.x - reach.x)), mini(COLUMNS, ceili(center.x + reach.x))):
			var offset := (Vector2(col + 0.5, row + 0.5) - center) / reach
			var weight := maxf(0.0, 1.0 - offset.length_squared())
			var direction := offset.normalized()
			var target := force * 0.86 + direction * force.length() * 0.28
			var index := row * COLUMNS + col
			velocity[index] = velocity[index].lerp(target, weight * (1.0 - exp(-18.0 * delta)))

func push_jet(ground: Vector2, width: float, height: float, descending: bool, fill: float, strength: float, delta: float) -> void:
	var center := (ground.x - bounds.position.x) / cell_size.x
	var reach := width * 0.83 / cell_size.x
	var front := height * (1.0 - clampf(fill, 0.0, 1.0) if descending else clampf(fill, 0.0, 1.0))
	for row in ROWS:
		var above_floor := ground.y - (bounds.position.y + (row + 0.5) * cell_size.y)
		if above_floor < -cell_size.y or above_floor > height + cell_size.y:
			continue
		var coverage := smoothstep(front - 46.0, front + 46.0, above_floor)
		if not descending:
			coverage = 1.0 - coverage
		var floor_spread := (1.0 - smoothstep(15.0, 125.0, above_floor)) if descending else 0.0
		for col in range(maxi(0, floori(center - reach)), mini(COLUMNS, ceili(center + reach))):
			var offset := (col + 0.5 - center) / reach
			var core := maxf(0.0, 1.0 - offset * offset)
			var vertical := 700.0 * (1.0 - floor_spread) if descending else -680.0
			var horizontal := offset * lerpf(-245.0, 1500.0, floor_spread)
			var index := row * COLUMNS + col
			var blend := core * coverage * (1.0 - exp(-13.0 * strength * delta))
			velocity[index] = velocity[index].lerp(Vector2(horizontal, vertical), blend)

func step(delta: float) -> void:
	var momentum := exp(-2.45 * delta)
	var refill := 1.0 - exp(-0.62 * delta)
	var settle := lerpf(50.0, 82.0, phase)
	var inv_cell := Vector2.ONE / cell_size
	var drift := Vector2(0.0, settle * delta * inv_cell.y)
	for row in ROWS:
		for col in COLUMNS:
			var index := row * COLUMNS + col
			var point := Vector2(col, row)
			var backtrack := point - velocity[index] * inv_cell * delta
			var wind := sample_velocity(backtrack) * momentum
			if (col == 0 and wind.x < 0.0) or (col == COLUMNS - 1 and wind.x > 0.0):
				wind.x = 0.0
			if (row == 0 and wind.y < 0.0) or (row == ROWS - 1 and wind.y > 0.0):
				wind.y = 0.0
			next_velocity[index] = wind
			var baseline := resting_density[row]
			# Settling moves displaced mist down while the floor blanket is replenished.
			var displaced := sample_density(backtrack - drift) - sample_resting(backtrack.y - drift.y)
			var mist := clampf(lerpf(sample_resting(backtrack.y) + displaced, baseline, refill), 0.0, 1.0)
			next_density[index] = mist
			var encoded := (wind / MAX_SPEED).clamp(-Vector2.ONE, Vector2.ONE) * 127.0
			image.set_pixel(col, row, Color8(
				128 + roundi(encoded.x), 128 + roundi(encoded.y),
				128 + roundi(clampf(mist - baseline, -1.0, 1.0) * 127.0)))
	var old_velocity := velocity
	var old_density := density
	velocity = next_velocity
	density = next_density
	next_velocity = old_velocity
	next_density = old_density
	texture.update(image)

func sample_velocity(point: Vector2) -> Vector2:
	var cell := point.clamp(Vector2.ZERO, Vector2(COLUMNS - 1.001, ROWS - 1.001))
	var x := floori(cell.x)
	var y := floori(cell.y)
	var index := y * COLUMNS + x
	return velocity[index].lerp(velocity[index + 1], cell.x - x).lerp(
		velocity[index + COLUMNS].lerp(velocity[index + COLUMNS + 1], cell.x - x), cell.y - y)

func sample_density(point: Vector2) -> float:
	var cell := point.clamp(Vector2.ZERO, Vector2(COLUMNS - 1.001, ROWS - 1.001))
	var x := floori(cell.x)
	var y := floori(cell.y)
	var index := y * COLUMNS + x
	return lerpf(lerpf(density[index], density[index + 1], cell.x - x),
		lerpf(density[index + COLUMNS], density[index + COLUMNS + 1], cell.x - x), cell.y - y)

func sample_resting(row: float) -> float:
	var cell := clampf(row, 0.0, ROWS - 1.001)
	var low := floori(cell)
	return lerpf(resting_density[low], resting_density[low + 1], cell - low)
