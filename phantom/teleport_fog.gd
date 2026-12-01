extends Node2D

const FADE_IN := 0.30
const LANDING_FADE := 0.95

class Cloud:
	var sprite: Sprite2D
	var velocity: Vector2
	var start_scale: Vector2
	var floor_y: float
	var opacity: float
	var lifespan: float
	var drift_phase: float
	var landed_for := 0.0

var clouds: Array[Cloud] = []
var age := 0.0
var playback_speed := 1.0

func start(source: Sprite2D, floor_origin: Vector2, descending: bool, speed: float, finale: bool, compact := false) -> void:
	top_level = true
	global_position = floor_origin
	z_as_relative = source.z_as_relative
	z_index = source.z_index
	playback_speed = speed

	var material := ShaderMaterial.new()
	material.shader = (source.material as ShaderMaterial).shader
	material.set_shader_parameter(&"local_plume", true)
	material.set_shader_parameter(&"drifting_pipe_mist", true)

	var random := RandomNumberGenerator.new()
	random.seed = hash(floor_origin)
	var size := source.region_rect.size * source.scale.abs()
	var height := floor_origin.y - source.global_position.y + size.y * 0.5
	var count := 2 if compact else (5 if finale else 8)
	for i in count:
		var cloud := Cloud.new()
		var layer := (float(i) + random.randf_range(0.25, 0.75)) / count
		var spread := random.randf_range(-1.0, 1.0)
		var sprite := Sprite2D.new()
		sprite.texture = source.texture
		sprite.texture_repeat = source.texture_repeat
		sprite.region_enabled = true
		sprite.region_rect = Rect2(Vector2(0.0, random.randf_range(0.0, 600.0)), source.region_rect.size)
		sprite.material = material
		sprite.position = Vector2(spread * size.x * 0.13, -height * layer)
		sprite.rotation = random.randf_range(-0.19, 0.19)
		sprite.modulate.a = 0.0
		cloud.start_scale = Vector2(
			source.scale.x * random.randf_range(0.66, 0.87),
			height / (8 if compact else count) / source.region_rect.size.y * random.randf_range(1.45, 2.1)
		)
		sprite.scale = cloud.start_scale
		cloud.floor_y = -minf(26.0, sprite.region_rect.size.y * cloud.start_scale.y * 0.21)
		cloud.sprite = sprite
		var vertical_speed := random.randf_range(200.0, 310.0) if descending else random.randf_range(-255.0, -155.0)
		cloud.velocity = Vector2(spread * 40.0, vertical_speed)
		cloud.opacity = lerpf(0.53, 0.27, layer) * (0.62 if finale else 1.0)
		cloud.lifespan = lerpf(1.25, 2.5, layer) if compact else lerpf(3.0, 5.6, layer)
		cloud.drift_phase = random.randf_range(0.0, TAU)
		add_child(sprite)
		clouds.append(cloud)

func _physics_process(delta: float) -> void:
	delta *= playback_speed
	age += delta
	for i in range(clouds.size() - 1, -1, -1):
		var cloud := clouds[i]
		var sprite := cloud.sprite
		if cloud.landed_for > 0.0:
			cloud.landed_for += delta
			cloud.velocity.x *= exp(-1.8 * delta)
			sprite.position.x += cloud.velocity.x * delta
		else:
			var crosswind := sin(age * 1.65 + cloud.drift_phase) * 34.0
			cloud.velocity.x = lerpf(cloud.velocity.x, crosswind, 1.0 - exp(-1.7 * delta))
			# Gravity and drag carry rising fog through its apex and keep falling fog moving down.
			cloud.velocity.y = lerpf(cloud.velocity.y, 155.0, 1.0 - exp(-2.15 * delta))
			sprite.position += cloud.velocity * delta
			if sprite.position.y >= cloud.floor_y and cloud.velocity.y > 0.0:
				sprite.position.y = cloud.floor_y
				cloud.landed_for = delta
				cloud.velocity.x += cos(cloud.drift_phase) * 45.0
		var flatten := smoothstep(0.0, 0.45, cloud.landed_for)
		sprite.scale = cloud.start_scale * Vector2(1.0 + age * 0.11 + flatten * 0.44, 1.0 - 0.55 * flatten)
		sprite.rotation = lerpf(sprite.rotation, 0.0, minf(flatten * delta * 8.0, 1.0))
		var airborne_fade := 1.0 - smoothstep(FADE_IN, cloud.lifespan, age)
		var ground_fade := 1.0 - smoothstep(0.0, LANDING_FADE, cloud.landed_for)
		sprite.modulate.a = cloud.opacity * smoothstep(0.0, FADE_IN, age) * airborne_fade * ground_fade
		if age >= cloud.lifespan or cloud.landed_for >= LANDING_FADE:
			sprite.queue_free()
			clouds.remove_at(i)
	if clouds.is_empty():
		queue_free()
