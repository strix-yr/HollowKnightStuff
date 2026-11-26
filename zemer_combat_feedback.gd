extends Node2D

const PETAL_TEXTURE := preload("res://zemer/petal-test.png")
const MAX_GUARD_PETALS := 24
const IMPACT_COLOR := Color(1.0, 0.94, 0.80)
const IMPACT_TIME := 0.16

var guard_strength := 0.0
var guard_radius := 34.0
var guard_glow := GradientTexture2D.new()
var guard_overlay := Sprite2D.new()
var white_petal_texture: ImageTexture
var guard_petals: Array[Dictionary] = []
var petal_random := RandomNumberGenerator.new()
var petal_time := 0.0
var last_petal_position := Vector2.ZERO
var impact_time_left := 0.0
var impact_position := Vector2.ZERO
var impact_direction := Vector2.RIGHT


func _ready() -> void:
	petal_random.randomize()
	var petal_image := PETAL_TEXTURE.get_image()
	petal_image.adjust_bcs(1.25, 0.72, 0.0)
	white_petal_texture = ImageTexture.create_from_image(petal_image)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.48), Color(1, 1, 1, 0.0)])
	guard_glow.gradient = gradient
	guard_glow.fill = GradientTexture2D.FILL_RADIAL
	guard_glow.fill_from = Vector2(0.5, 0.5)
	guard_glow.fill_to = Vector2(1.0, 0.5)
	guard_glow.width = 128
	guard_glow.height = 128

	var white_shader := Shader.new()
	white_shader.code = "shader_type canvas_item; render_mode unshaded; void fragment() { COLOR.rgb = vec3(1.0); }"
	var white_overlay := ShaderMaterial.new()
	white_overlay.shader = white_shader
	guard_overlay.material = white_overlay
	guard_overlay.top_level = true
	guard_overlay.z_as_relative = false
	guard_overlay.hide()
	add_child(guard_overlay)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_process(false)


func update_guard(source: AnimatedSprite2D, center: Vector2, radius: float, protected_now: bool, delta: float) -> void:
	if not protected_now:
		guard_strength = 0.0
		guard_overlay.hide()
		queue_redraw()
		return
	global_position = center
	guard_radius = radius
	var new_guard := guard_strength == 0.0
	guard_strength = minf(1.0, guard_strength + delta * 30.0)
	var frame := source.sprite_frames.get_frame_texture(source.animation, source.frame)
	guard_overlay.texture = frame
	guard_overlay.global_transform = source.global_transform
	guard_overlay.centered = source.centered
	guard_overlay.offset = source.offset
	guard_overlay.flip_h = source.flip_h
	guard_overlay.flip_v = source.flip_v
	guard_overlay.z_index = source.z_index + 1
	guard_overlay.modulate.a = 0.28 * guard_strength * source.self_modulate.a * source.modulate.a
	guard_overlay.show()

	petal_time -= delta
	var distance := last_petal_position.distance_to(center)
	if new_guard or petal_time <= 0.0 or distance >= 32.0:
		var spread_origin := center
		if not new_guard and distance < 260.0:
			spread_origin = last_petal_position.lerp(center, 0.55)
		_emit_guard_petals(spread_origin, 5 if new_guard else 2)
		last_petal_position = center
		petal_time = 0.09
	queue_redraw()


func _emit_guard_petals(center: Vector2, count: int) -> void:
	for index in count:
		var drift := Vector2(petal_random.randf_range(-36.0, 36.0), petal_random.randf_range(-12.0, 32.0))
		var offset := Vector2(petal_random.randf_range(-0.8, 0.8), petal_random.randf_range(-0.8, 0.8)) * guard_radius
		guard_petals.append({"origin": center + offset, "drift": drift, "age": 0.0,
			"lifetime": petal_random.randf_range(0.33, 0.57), "angle": petal_random.randf_range(-PI, PI),
			"length": petal_random.randf_range(12.0, 20.0)})
	while guard_petals.size() > MAX_GUARD_PETALS:
		guard_petals.pop_front()
	set_process(true)


func confirm_hit(point: Vector2, direction: Vector2) -> void:
	if impact_time_left > IMPACT_TIME * 0.5:
		return
	impact_position = point
	impact_direction = direction.normalized()
	impact_time_left = IMPACT_TIME
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	impact_time_left = maxf(0.0, impact_time_left - delta)
	for index in range(guard_petals.size() - 1, -1, -1):
		var petal := guard_petals[index]
		petal.age += delta
		if petal.age >= petal.lifetime:
			guard_petals.remove_at(index)
	if impact_time_left == 0.0 and guard_petals.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if guard_strength > 0.0:
		var glow_size := Vector2(3.7, 4.4) * guard_radius
		draw_texture_rect(guard_glow, Rect2(-glow_size * 0.5, glow_size), false, Color(1, 1, 1, 0.20 * guard_strength))
	for petal in guard_petals:
		var age: float = petal.age
		var size := PETAL_TEXTURE.get_size() * (float(petal.length) / PETAL_TEXTURE.get_width())
		var point: Vector2 = petal.origin + petal.drift * age
		var alpha := 0.92 * (1.0 - smoothstep(0.08, petal.lifetime, age))
		draw_set_transform(to_local(point), float(petal.angle) + age * 2.0)
		draw_texture_rect(white_petal_texture, Rect2(-size * 0.5, size), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
	if impact_time_left > 0.0:
		var progress := 1.0 - impact_time_left / IMPACT_TIME
		var center := to_local(impact_position)
		var spark_tint := Color(IMPACT_COLOR, 1.0 - progress)
		for angle in [-0.78, -0.36, 0.0, 0.36, 0.78]:
			var direction := impact_direction.rotated(angle)
			var inner := 4.0 + progress * 28.0
			draw_line(center + direction * inner, center + direction * (inner + 14.0),
				spark_tint, lerpf(2.8, 0.8, progress), true)
