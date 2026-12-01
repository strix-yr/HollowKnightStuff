extends Camera2D

const IMPACT_SHAKE_DURATION := 0.23
const IMPACT_SHAKE_PIXELS := 11.0
const ORGAN_SHAKE_PIXELS := 0.68
const GROUNDED_TOP := -584.0
const MAX_JUMP_LIFT := 170.0
const COMBAT_ZOOM_SCALE := 1.18
const TRACKING_DEAD_ZONE := 0.23
const FULL_VIEW_MARGIN := 48.0

@onready var fighter := get_parent().get_node_or_null("Zemer") as Node2D
@onready var floor_anchor := get_parent().get_node_or_null("PhantomCombatFloor") as Marker2D
@onready var room_center := global_position
var resting_center: Vector2
var organ_overview := false
var overview_weight := 0.0
var combat_zoom := 1.0
var overview_zoom := 1.0
var full_arena_view := false
var full_view_weight := 0.0
var full_view_bounds: Rect2
var stage_left: float
var stage_right: float
var full_view_zoom := 1.0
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
	var left: CollisionShape2D = $"../Stage/Left"
	var right: CollisionShape2D = $"../Stage/Right"
	stage_left = (left.global_transform * left.shape.get_rect()).end.x
	stage_right = (right.global_transform * right.shape.get_rect()).position.x
	full_view_bounds = measure_arena()
	fit_room()
	update_framing()
	global_position = resting_center

func fit_room() -> void:
	var size := get_viewport_rect().size
	var fitted_zoom := minf(size.x / 1790.0, size.y / 940.0)
	var base_zoom := minf(fitted_zoom * 1.16, size.x / 1520.0)
	combat_zoom = base_zoom * COMBAT_ZOOM_SCALE
	overview_zoom = minf(base_zoom, size.x / (stage_right - stage_left))
	var padded_size := full_view_bounds.grow(FULL_VIEW_MARGIN).size
	full_view_zoom = minf(size.x / padded_size.x, size.y / padded_size.y)

func measure_arena() -> Rect2:
	var arena := get_parent() as Node2D
	var roof := arena.get_node_or_null("OrganExhaustRoof") as Node2D
	var top := roof.global_position.y if roof else room_center.y - 580.0
	var bottom := floor_anchor.global_position.y + 145.0 if floor_anchor else room_center.y + 440.0
	var bounds := Rect2(Vector2(stage_left, top), Vector2(stage_right - stage_left, bottom - top))
	var organ := arena.get_node_or_null("Organparts")
	if organ:
		for child in organ.get_children():
			if child is Sprite2D and child.visible:
				var pipe := child as Sprite2D
				var art := pipe.global_transform * pipe.get_rect()
				bounds = bounds.expand(art.position).expand(Vector2(art.end.x, minf(art.end.y, bottom)))
	return bounds

func toggle_full_arena_view() -> void:
	full_arena_view = not full_arena_view

func set_organ_overview(active: bool) -> void:
	organ_overview = active

func update_framing() -> void:
	var normal_zoom := lerpf(combat_zoom, overview_zoom, overview_weight)
	zoom = Vector2.ONE * lerpf(normal_zoom, full_view_zoom, full_view_weight)
	var half_height := get_viewport_rect().size.y / (2.0 * zoom.y)
	var normal_center := Vector2(room_center.x, maxf(room_center.y, GROUNDED_TOP + half_height))
	resting_center = normal_center.lerp(full_view_bounds.get_center(), full_view_weight)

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
	full_view_weight = move_toward(full_view_weight, 1.0 if full_arena_view else 0.0, 2.8 * delta)
	update_framing()
	var target := resting_center
	if is_instance_valid(fighter):
		var half_width := get_viewport_rect().size.x / (2.0 * zoom.x)
		var x := fighter.global_position.x - room_center.x
		var side_room := (room_center.x - stage_left if x < 0.0 else stage_right - room_center.x) - half_width
		var follow := clampf(absf(x) - half_width * TRACKING_DEAD_ZONE, 0.0, maxf(0.0, side_room))
		target.x += signf(x) * follow * (1.0 - overview_weight) * (1.0 - full_view_weight)
		if is_instance_valid(floor_anchor):
			var rise := floor_anchor.global_position.y - fighter.global_position.y - 55.0
			var lift := clampf(rise * 0.85, 0.0, MAX_JUMP_LIFT)
			target.y -= lerpf(lift, lift * 0.55, overview_weight) * (1.0 - full_view_weight)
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
