extends Node2D

const PLUME_PROFILE := [0.15, 0.27, 0.35, 0.51, 0.94, 0.54, 1.0, 0.63, 0.83, 0.34, 0.17]
const FADE_IN_TIME := 0.19
const DAMAGE_ALPHA := 0.4
const HEAVY_DAMAGE_HEIGHT_RATIO := 0.56
const CREST_TIME := 0.27
const SPREAD_END_TIME := 0.57
const PLUME_SPREAD_DELAY := 0.07
const STREAK_COLORS := [Color.WHITE, Color(0.88, 0.94, 1.0), Color(0.81, 0.90, 0.99), Color.WHITE]
const DEFAULT_ACCELERATION_TIME := 0.65
const ZEMER_SPEED := 1450.0
const ZEMER_ACCELERATION_TIME := 0.04
const ZEMER_LIFETIME := 3.4
const ZEMER_SPREAD_TIME := 0.70
const ZEMER_WIDTH_MULTIPLIER := 3.0
const THREAT_GROUP := &"incoming_shockwaves"
const REFLECT_MIN_SPEED := 900.0
var heavy := false
var acceleration_time := DEFAULT_ACCELERATION_TIME
var spread_time_multiplier := 1.0
var spread_start_time := 0.075
var crest_width_multiplier := 1.0
var width := 24.0
var height := 54.0
var age := 0.0
var variations := PackedFloat32Array()

static func travel_speed(top_speed: float, elapsed: float, ramp_time := DEFAULT_ACCELERATION_TIME) -> float:
	return lerpf(top_speed * 0.18, top_speed, smoothstep(0.0, ramp_time, elapsed))


func configure_zemer_stab(direction: float) -> void:
	acceleration_time = ZEMER_ACCELERATION_TIME
	spread_time_multiplier = ZEMER_SPREAD_TIME
	spread_start_time = 0.0
	crest_width_multiplier = ZEMER_WIDTH_MULTIPLIER
	scale.x = direction


static func track(wave: Node2D, source: Node2D, speed: float) -> void:
	wave.set_meta(&"wave_source", source)
	wave.set_meta(&"wave_speed", speed)
	wave.add_to_group(THREAT_GROUP)


static func reflected_speed(incoming_speed: float) -> float:
	return -signf(incoming_speed) * maxf(REFLECT_MIN_SPEED, absf(incoming_speed))


static func reflected_hit(wave: Node2D, sender: Node2D, damage: int) -> bool:
	if not is_instance_valid(sender) or not sender.has_method(&"take_damage"):
		return false
	var hurt := sender.get_node_or_null("Hurtbox/CollisionShape2D") as CollisionShape2D
	if hurt == null:
		hurt = sender.get_node_or_null("Body") as CollisionShape2D
	if hurt == null:
		hurt = sender.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if hurt == null or hurt.disabled or hurt.shape == null:
		return false
	var hit: bool
	if wave.has_method(&"overlaps_player"):
		hit = wave.call(&"overlaps_player", hurt.global_transform * hurt.shape.get_rect())
	else:
		var wave_shape := wave.get_node_or_null("CollisionShape2D") as CollisionShape2D
		hit = wave_shape != null and wave_shape.shape != null and wave_shape.shape.collide(wave_shape.global_transform, hurt.shape, hurt.global_transform)
	return hit and bool(sender.call(&"take_damage", damage, wave.global_position, "reflected_shockwave"))


static func approaches(wave: Node2D, fighter: Node2D, bounds: Rect2, lead: float) -> bool:
	if wave.is_queued_for_deletion() or wave.get_meta(&"wave_source") == fighter:
		return false
	var speed: float = wave.get_meta(&"wave_speed")
	var current: Rect2
	if wave.has_method(&"hit_bounds"):
		var floor_y := wave.global_position.y
		var crest_height := 136.0 * (1.67 * HEAVY_DAMAGE_HEIGHT_RATIO if wave.get(&"heavy") == true else 1.0)
		crest_height *= wave.global_transform.y.length()
		current = wave.call(&"hit_bounds")
		current.position.y = floor_y - crest_height
		current.size.y = crest_height
		speed = travel_speed(speed, float(wave.get(&"age")) + lead * 0.5, float(wave.get(&"acceleration_time")))
	else:
		var shape := wave.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape == null or shape.shape == null:
			return false
		current = shape.global_transform * shape.shape.get_rect()
	var future := Rect2(current.position + Vector2(speed * lead, 0.0), current.size)
	return current.merge(future).grow(18.0).intersects(bounds)


func _ready() -> void:
	expand(0.0)
	var wave_random := RandomNumberGenerator.new()
	wave_random.randomize()
	for index in PLUME_PROFILE.size():
		variations.append(wave_random.randf_range(0.88, 1.0))

func expand(elapsed: float) -> void:
	var previous_age := age
	age = elapsed
	if previous_age < FADE_IN_TIME or age < FADE_IN_TIME:
		self_modulate.a = lerpf(0.12, 1.0, smoothstep(0.0, FADE_IN_TIME, age))
	var shape_end := maxf(CREST_TIME, (SPREAD_END_TIME + PLUME_SPREAD_DELAY) * spread_time_multiplier)
	if previous_age >= shape_end and age >= shape_end:
		return
	# Let the wave rise before it fans out horizontally.
	var rise := smoothstep(0.0, CREST_TIME, age)
	var spread := spread_progress()
	width = lerpf(26.0 if heavy else 24.0, _crest_width(), spread)
	height = lerpf(54.0, 136.0, rise) * (1.67 if heavy else 1.0)
	queue_redraw()

func can_hit() -> bool:
	return self_modulate.a >= DAMAGE_ALPHA

func hit_bounds() -> Rect2:
	var damage_height := height * (HEAVY_DAMAGE_HEIGHT_RATIO if heavy else 0.88)
	return global_transform * Rect2(Vector2(-width * 0.46, -damage_height), Vector2(width * 0.92, damage_height))

func spread_progress(delay := 0.0) -> float:
	return smoothstep(spread_start_time + delay, SPREAD_END_TIME + delay, age / spread_time_multiplier)

func _crest_width() -> float:
	return (356.0 if heavy else 264.0) * crest_width_multiplier

func plume_offset(index: int) -> float:
	var lane := float(index) / (PLUME_PROFILE.size() - 1)
	var delay := lane * PLUME_SPREAD_DELAY
	var spread := spread_progress(delay)
	var span := lerpf(24.0, _crest_width(), spread)
	return (0.5 - lane) * span * 0.88

func plume_height(index: int) -> float:
	var lane := float(index) / (PLUME_PROFILE.size() - 1)
	var delay := lane * 0.12
	var rise := smoothstep(delay, delay + 0.15, age)
	return height * rise * float(PLUME_PROFILE[index]) * variations[index]

func overlaps_player(player_bounds: Rect2) -> bool:
	if not can_hit() or not hit_bounds().intersects(player_bounds):
		return false
	var local_bounds := global_transform.affine_inverse() * player_bounds
	var plume_width := current_plume_width()
	for index in PLUME_PROFILE.size():
		var center := plume_offset(index)
		var streak_height := plume_height(index)
		var plume_bounds := Rect2(center - plume_width, -streak_height, plume_width * 2.0, streak_height)
		if not local_bounds.intersects(plume_bounds):
			continue
		for streak in 4:
			var outline := streak_outline(center, plume_width, streak_height, streak)
			var damage_top := outline[2].y * (HEAVY_DAMAGE_HEIGHT_RATIO if heavy else 1.0)
			var top := maxf(local_bounds.position.y, damage_top)
			if top >= local_bounds.end.y:
				continue
			var player_outline := PackedVector2Array([
				Vector2(local_bounds.position.x, top), Vector2(local_bounds.end.x, top),
				local_bounds.end, Vector2(local_bounds.position.x, local_bounds.end.y),
			])
			if not Geometry2D.intersect_polygons(player_outline, outline).is_empty():
				return true
	return false

func current_plume_width() -> float:
	var plume_scale := lerpf(1.0, crest_width_multiplier, spread_progress())
	return minf(width * 0.60, (48.0 if heavy else 38.0) * plume_scale)

func streak_outline(center: float, plume_width: float, peak_height: float, index: int) -> PackedVector2Array:
	var lane := float(index) / 3.0
	var streak_height := peak_height * (1.0 - absf(lane - 0.60) * 0.95)
	var x := center + (lane - 0.5) * plume_width * 0.64
	var root_width := plume_width * 0.19
	var tip := Vector2(x + plume_width * 0.16, -streak_height)
	var shoulder := Vector2(x - root_width * 0.35, -streak_height * 0.42)
	return PackedVector2Array([Vector2(x - root_width, 0), shoulder, tip, Vector2(x + root_width, 0)])

func _draw() -> void:
	var plume_width := current_plume_width()
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for index in range(PLUME_PROFILE.size() - 1, -1, -1):
		var plume_peak := plume_height(index)
		if plume_peak <= 1.0:
			continue
		var center := plume_offset(index)
		for streak in 4:
			var first := points.size()
			points.append_array(streak_outline(center, plume_width, plume_peak, streak))
			colors.append_array(STREAK_COLORS)
			indices.append_array([first + 3, first, first + 1, first + 1, first + 2, first + 3])
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
