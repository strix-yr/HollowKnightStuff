extends Node2D

const PETAL_TEXTURE := preload("res://zemer/petal-test.png")
const PETAL_COLOR := Color(0.94, 0.97, 1.0)
const RELEASE_TIME := 0.52
const GATHER_PETALS := 16
const RELEASE_PETALS := 24

var charge := 0.0
var elapsed := 0.0
var release_elapsed := -1.0
var flash_center := Vector2.UP * 18.0
var glow := GradientTexture2D.new()
var petals: Array[Vector4] = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.38, 0.64, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(0.94, 0.97, 1.0, 0.32), Color(0.94, 0.97, 1.0, 0.0)])
	glow.gradient = ramp
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	for i in RELEASE_PETALS:
		petals.append(Vector4(randf_range(-0.18, 0.18), randf_range(0.83, 1.20), randf_range(0.85, 1.28), randf_range(-26.0, 26.0)))


func release() -> void:
	release_elapsed = 0.0


func _process(delta: float) -> void:
	elapsed += delta
	if release_elapsed >= 0.0:
		release_elapsed += delta
		if release_elapsed >= RELEASE_TIME:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	if release_elapsed >= 0.0:
		var progress := release_elapsed / RELEASE_TIME
		var expansion := 1.0 - pow(1.0 - progress, 2.0)
		var alpha := 1.0 - progress
		var flash := 1.0 - smoothstep(0.065, 0.34, release_elapsed)
		var glow_radius := Vector2(111.0, 116.0).lerp(Vector2(141.0, 140.0), expansion)
		draw_texture_rect(glow, Rect2(flash_center - glow_radius, glow_radius * 2.0), false, Color(1.0, 1.0, 1.0, flash))
		draw_arc(Vector2.ZERO, lerpf(17.0, 85.0, expansion), 0.0, TAU, 48, Color(PETAL_COLOR, alpha * 0.38), 1.3, true)
		for i in RELEASE_PETALS:
			var petal := petals[i]
			var angle := i * TAU / RELEASE_PETALS + petal.x
			var spread := Vector2.from_angle(angle) * lerpf(23.0, 103.0 * petal.y, expansion)
			spread.y = spread.y * 0.78 + petal.w - 32.0 * progress
			_draw_petal(spread, angle + progress, alpha, (7.0 * alpha + 2.0) * petal.z)
		return

	var light := smoothstep(0.0, 0.6, charge)
	draw_circle(Vector2.ZERO, lerpf(18.0, 27.0, charge), Color(PETAL_COLOR, light * 0.10), true, -1.0, true)
	draw_circle(Vector2.ZERO, lerpf(3.0, 10.0, charge), Color(PETAL_COLOR, light * 0.30), true, -1.0, true)
	for i in GATHER_PETALS:
		var petal := petals[i]
		var angle := elapsed * 3.8 + i * TAU / GATHER_PETALS + petal.x
		var radius := lerpf(72.0 * petal.y, 14.0, charge)
		var offset := Vector2.from_angle(angle) * radius
		offset.y = offset.y * 0.75 + petal.w * (1.0 - charge)
		_draw_petal(offset, angle + 0.8, light * (0.60 + 0.10 * (i % 4)), (5.0 + charge * 2.0) * petal.z)


func _draw_petal(center: Vector2, angle: float, alpha: float, length: float) -> void:
	var size := PETAL_TEXTURE.get_size() * (length * 2.5 / PETAL_TEXTURE.get_width())
	draw_set_transform(center, angle)
	draw_texture_rect(PETAL_TEXTURE, Rect2(-size * 0.5, size), false, Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO)
