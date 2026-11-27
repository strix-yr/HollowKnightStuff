extends Camera2D

const IMPACT_SHAKE_DURATION := 0.23
const IMPACT_SHAKE_PIXELS := 11.0
const ORGAN_SHAKE_PIXELS := 0.68
const ARENA_HALF_WIDTH := 850.0
const GROUNDED_TOP := -584.0
const MAX_JUMP_LIFT := 170.0
const COMBAT_ZOOM_SCALE := 1.10
const TRACKING_DEAD_ZONE := 0.40

@onready var fighter := get_parent().get_node_or_null("Zemer") as Node2D
@onready var floor_anchor := get_parent().get_node_or_null("PhantomCombatFloor") as Marker2D
@onready var room_center := global_position
var resting_center: Vector2
var organ_overview := false
var overview_weight := 0.0
var combat_zoom := 1.0
var overview_zoom := 1.0
var shake_remaining := 0.0
var shake_duration := IMPACT_SHAKE_DURATION
var shake_pixels := IMPACT_SHAKE_PIXELS
var resting_offset := Vector2.ZERO
var organ_rumble_remaining := 0.0
var organ_rumble_weight := 0.0
var organ_rumble_phase := 0.0

func _ready() -> void:
	resting_offset = offset
	make_current.call_deferred()
	get_viewport().size_changed.connect(fit_room)
	fit_room()
	update_framing()
	global_position = resting_center

func fit_room() -> void:
	var size := get_viewport_rect().size
	var fitted_zoom := minf(size.x / 1790.0, size.y / 940.0)
	var base_zoom := minf(fitted_zoom * 1.16, size.x / 1520.0)
	combat_zoom = base_zoom * COMBAT_ZOOM_SCALE
	overview_zoom = minf(base_zoom, size.x / (ARENA_HALF_WIDTH * 2.0))

func set_organ_overview(active: bool) -> void:
	organ_overview = active

func update_framing() -> void:
	zoom = Vector2.ONE * lerpf(combat_zoom, overview_zoom, overview_weight)
	var half_height := get_viewport_rect().size.y / (2.0 * zoom.y)
	resting_center = Vector2(room_center.x, maxf(room_center.y, GROUNDED_TOP + half_height))

func shake_on_impact() -> void:
	shake(IMPACT_SHAKE_DURATION, IMPACT_SHAKE_PIXELS)

func shake(duration: float, pixels: float) -> void:
	shake_duration = duration
	shake_remaining = duration
	shake_pixels = pixels

func rumble_organ(duration: float) -> void:
	organ_rumble_remaining = maxf(organ_rumble_remaining, duration)

func _process(delta: float) -> void:
	var overview_target := 1.0 if organ_overview else 0.0
	overview_weight = lerpf(overview_weight, overview_target, 1.0 - exp(-5.5 * delta))
	update_framing()
	var target := resting_center
	if is_instance_valid(fighter):
		var half_width := get_viewport_rect().size.x / (2.0 * zoom.x)
		var side_room := maxf(0.0, ARENA_HALF_WIDTH - half_width)
		var x := fighter.global_position.x - resting_center.x
		var follow := clampf(absf(x) - half_width * TRACKING_DEAD_ZONE, 0.0, side_room)
		target.x += signf(x) * follow * (1.0 - overview_weight)
		if is_instance_valid(floor_anchor):
			var rise := floor_anchor.global_position.y - fighter.global_position.y - 55.0
			var lift := clampf(rise * 0.85, 0.0, MAX_JUMP_LIFT)
			target.y -= lerpf(lift, lift * 0.55, overview_weight)
	global_position = global_position.lerp(target, 1.0 - exp(-7.5 * delta))

	var displacement := Vector2.ZERO
	if shake_remaining > 0.0:
		shake_remaining = maxf(shake_remaining - delta, 0.0)
		var weight := shake_remaining / shake_duration
		var time := shake_duration - shake_remaining
		displacement += Vector2(sin(time * 76.0) * 0.42, cos(time * 96.0)) * shake_pixels * weight * weight

	var organ_target := 1.0 if organ_rumble_remaining > 0.0 else 0.0
	organ_rumble_remaining = maxf(0.0, organ_rumble_remaining - delta)
	organ_rumble_weight = move_toward(organ_rumble_weight, organ_target, delta * 8.0)
	if organ_rumble_weight > 0.0:
		organ_rumble_phase = fposmod(organ_rumble_phase + delta * 34.0, TAU)
		displacement += Vector2(sin(organ_rumble_phase) * 0.38, cos(organ_rumble_phase)) * ORGAN_SHAKE_PIXELS * organ_rumble_weight

	offset = resting_offset + displacement / zoom.x
