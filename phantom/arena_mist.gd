extends Node2D

const ArenaCamera := preload("res://phantom/arena_camera.gd")
const MistFlow := preload("res://phantom/mist_flow.gd")
const FLOW_STEP := 1.0 / 30.0
const PIPE_CASING_SCROLL := Vector2(0.56, 0.82)
const ORGAN_SCROLL := Vector2(0.74, 0.88)

@onready var distant_mist: Sprite2D = $DistantMist
@onready var falling_mist: Sprite2D = $RisingMist
@onready var foreground_mist: Sprite2D = $ForegroundMist
@onready var foreground_floor_mist: Sprite2D = $ForegroundFloorMist
@onready var player: CharacterBody2D = $Zemer
@onready var boss: Node2D = $Phantom
@onready var floor_shape: CollisionShape2D = $Stage/Floor
@onready var floor_y := (floor_shape.global_transform * floor_shape.shape.get_rect()).position.y
@onready var idle_alphas := Vector4(distant_mist.modulate.a, falling_mist.modulate.a,
	foreground_mist.modulate.a, foreground_floor_mist.modulate.a)

var last_player := Vector2.ZERO
var last_boss := Vector2.ZERO
var player_was_grounded := false
var boss_was_near_floor := false
var player_wake: CPUParticles2D
var boss_wake: CPUParticles2D
var mist_flow: MistFlow
var flow_elapsed := 0.0
var depth_origins: Dictionary[Node2D, Vector2]
var scroll_rates: Dictionary[Node2D, Vector2]

@onready var organ: Node2D = $Organ
@onready var organ_bg: Sprite2D = $Organ/Organbg
@onready var organ_bg_origin := organ_bg.position
@onready var arena_camera: ArenaCamera = $ArenaCamera
@onready var night_grade: ColorRect = $NightLighting/Grade
@onready var night_material := night_grade.material as ShaderMaterial
var night_mode := false
var night_amount := 0.0

func _ready() -> void:
	# Use the tracked camera position after it updates, independent of impact shake.
	process_priority = 10
	process_physics_priority = 10
	add_depth_layer($ChamberDepth, Vector2(0.08, 0.13))
	add_depth_layer($BackWall, Vector2(0.18, 0.24))
	add_depth_layer($InnerVault, Vector2(0.32, 0.38))
	add_depth_layer(distant_mist, Vector2(0.28, 0.42))
	add_depth_layer(organ, ORGAN_SCROLL)
	for part: Node2D in $Organparts.get_children():
		var part_name := String(part.name).to_lower()
		if part_name.begins_with("pipecover") or part_name.begins_with("column"):
			add_depth_layer(part, PIPE_CASING_SCROLL)
		else:
			add_depth_layer(part, pipe_scroll_rate(part_name))
	for marker: Marker2D in $Exhaustspawners.get_children():
		add_depth_layer(marker, pipe_scroll_rate(String(marker.name).to_lower()))
	add_depth_layer($LeftButtress, Vector2(1.12, 1.08))
	add_depth_layer($RightButtress, Vector2(1.12, 1.08))
	var left_wall: CollisionShape2D = $Stage/Left
	var right_wall: CollisionShape2D = $Stage/Right
	var inner_left := (left_wall.global_transform * left_wall.shape.get_rect()).end.x
	var inner_right := (right_wall.global_transform * right_wall.shape.get_rect()).position.x
	mist_flow = MistFlow.new(Rect2(inner_left, floor_y - 1090.0, inner_right - inner_left, 1090.0))
	for layer: Sprite2D in [distant_mist, $Mist, falling_mist, foreground_mist, foreground_floor_mist]:
		var material := layer.material.duplicate() as ShaderMaterial
		material.set_shader_parameter("interactive_mist", true)
		material.set_shader_parameter("arena_light_mix", 0.33 if layer == distant_mist else 0.17)
		material.set_shader_parameter("flow_map", mist_flow.texture)
		material.set_shader_parameter("ground_flow", layer == $Mist or layer == foreground_floor_mist or layer == foreground_mist)
		material.set_shader_parameter("flow_bounds", Vector4(
			mist_flow.bounds.position.x, mist_flow.bounds.position.y,
			mist_flow.bounds.size.x, mist_flow.bounds.size.y))
		layer.material = material
	var edge := Gradient.new()
	edge.offsets = PackedFloat32Array([0.0, 0.27, 0.63, 1.0])
	edge.colors = PackedColorArray([Color(0.69, 0.69, 0.69, 1.0), Color(0.62, 0.62, 0.62, 0.79),
		Color(0.49, 0.49, 0.49, 0.34), Color(0.38, 0.38, 0.38, 0.0)])
	var cloud := GradientTexture2D.new()
	cloud.gradient = edge
	cloud.width = 128
	cloud.height = 100
	cloud.fill = GradientTexture2D.FILL_RADIAL
	cloud.fill_from = Vector2(0.5, 0.5)
	cloud.fill_to = Vector2(0.5, 1.0)
	player_wake = create_wake("PlayerMistWake", cloud)
	boss_wake = create_wake("PhantomMistWake", cloud)
	last_player = player.global_position
	last_boss = boss.global_position


func pipe_scroll_rate(pipe_name: String) -> Vector2:
	# Keep the ranks seated in the casing, with a small difference in screen travel.
	if pipe_name.begins_with("pedal16ft") or pipe_name.begins_with("bigpipe"):
		return PIPE_CASING_SCROLL - Vector2(0.03, 0.03)
	if pipe_name.begins_with("principal8ft") or pipe_name.begins_with("normalpipe"):
		return PIPE_CASING_SCROLL
	if pipe_name.contains("quint"):
		return PIPE_CASING_SCROLL + Vector2(0.02, 0.02)
	if pipe_name.begins_with("octave4ft") or pipe_name.begins_with("halfpipe") or pipe_name.begins_with("cuttedpipe") or pipe_name.begins_with("smallpipe"):
		return PIPE_CASING_SCROLL + Vector2(0.06, 0.06)
	return Vector2.ONE

func add_depth_layer(layer: Node2D, scroll_rate: Vector2) -> void:
	depth_origins[layer] = layer.position
	scroll_rates[layer] = scroll_rate

func _process(delta: float) -> void:
	# Rates describe screen motion. Move far layers with the camera in world
	# space so they scroll less on screen. Camera shake stays common to all layers.
	var travel := to_local(arena_camera.global_position) - to_local(arena_camera.room_center)
	travel *= 1.0 - arena_camera.full_view_weight
	for layer: Node2D in scroll_rates:
		layer.position = depth_origins[layer] + travel * (Vector2.ONE - scroll_rates[layer])
	# Organbg already inherits the organ movement. Apply only the difference.
	organ_bg.position = organ_bg_origin + travel * (ORGAN_SCROLL - PIPE_CASING_SCROLL)
	if is_instance_valid(boss):
		boss.call(&"align_pipe_exhausts")
		boss.call(&"set_organ_parallax", organ.position - depth_origins[organ])
	update_arena_lighting(delta)

func toggle_night_mode() -> void:
	night_mode = not night_mode

func update_arena_lighting(delta: float) -> void:
	var target := 1.0 if night_mode else 0.0
	night_amount = move_toward(night_amount, target, delta * 2.8)
	var to_world := get_viewport().get_canvas_transform().affine_inverse()
	var screen := get_viewport_rect().size
	var origin := to_world * Vector2.ZERO
	var span := (to_world * screen) - origin
	night_material.set_shader_parameter("world_view", Vector4(origin.x, origin.y, span.x, span.y))
	night_material.set_shader_parameter("stage_y", floor_y)
	var outside := origin - span * 2.0
	night_material.set_shader_parameter("player_position", player.global_position if is_instance_valid(player) else outside)
	night_material.set_shader_parameter("phantom_position", boss.global_position if is_instance_valid(boss) else outside)
	night_material.set_shader_parameter("night_amount", night_amount)
	night_grade.show()

func mist_lifetime() -> Gradient:
	var opacity := Gradient.new()
	opacity.offsets = PackedFloat32Array([0.0, 0.24, 0.64, 1.0])
	opacity.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color.WHITE,
		Color(1.0, 1.0, 1.0, 0.58), Color(1.0, 1.0, 1.0, 0.0)])
	return opacity

func create_wake(wake_name: String, cloud: Texture2D) -> CPUParticles2D:
	var wake := CPUParticles2D.new()
	wake.name = wake_name
	wake.texture = cloud
	wake.emitting = false
	wake.local_coords = false
	wake.z_index = 1
	wake.amount = 13
	wake.lifetime = 0.92
	wake.spread = 38.0
	wake.gravity = Vector2(0.0, 92.0)
	wake.initial_velocity_min = 50.0
	wake.initial_velocity_max = 110.0
	wake.scale_amount_min = 0.42
	wake.scale_amount_max = 0.90
	wake.color_ramp = mist_lifetime()
	wake.modulate.a = 0.28
	add_child(wake)
	return wake

func set_phase_mist(progress: float) -> void:
	mist_flow.phase = progress
	distant_mist.modulate.a = lerpf(idle_alphas.x, 0.70, progress)
	falling_mist.modulate.a = lerpf(idle_alphas.y, 0.78, progress)
	foreground_mist.modulate.a = lerpf(idle_alphas.z, 0.40, progress)
	foreground_floor_mist.modulate.a = lerpf(idle_alphas.w, 0.52, progress)
	(distant_mist.material as ShaderMaterial).set_shader_parameter("phase_breakup", progress * 0.40)
	(falling_mist.material as ShaderMaterial).set_shader_parameter("phase_breakup", progress * 0.70)
	(foreground_mist.material as ShaderMaterial).set_shader_parameter("phase_breakup", progress)
	var wake_alpha := lerpf(0.28, 0.56, progress)
	player_wake.modulate.a = wake_alpha
	boss_wake.modulate.a = wake_alpha

func _physics_process(delta: float) -> void:
	if is_instance_valid(player):
		var grounded: bool = player.is_on_floor()
		last_player = update_wake(player, player_wake, last_player, delta, true, grounded, player_was_grounded)
		player_was_grounded = grounded
		update_player_strike_mist()
	else:
		player_wake.emitting = false
	if is_instance_valid(boss):
		var near_floor := boss.global_position.y >= floor_y - 105.0
		last_boss = update_wake(boss, boss_wake, last_boss, delta, false, near_floor, boss_was_near_floor)
		boss_was_near_floor = near_floor
	else:
		boss_wake.emitting = false
	flow_elapsed += delta
	while flow_elapsed >= FLOW_STEP:
		mist_flow.step(FLOW_STEP)
		flow_elapsed -= FLOW_STEP

func push_mist_jet(ground: Vector2, width: float, height: float, descending: bool, fill: float, strength: float, delta: float) -> void:
	mist_flow.push_jet(ground, width, height, descending, fill, strength, delta)

func deposit_pipe_mist(world_x: float, width: float, amount: float) -> void:
	if mist_flow:
		mist_flow.deposit_at_floor(world_x, width, amount)

func push_combat_mist(point: Vector2, wind: Vector2, radius: float, pressure := 1.0) -> void:
	mist_flow.push_combat(point, wind, radius, get_physics_process_delta_time(), pressure)

func update_player_strike_mist() -> void:
	for shape: CollisionShape2D in player.call(&"parry_strike_shapes"):
		if shape == null or shape.shape == null:
			continue
		var area := shape.global_transform * shape.shape.get_rect()
		var point := area.get_center()
		var direction := player.global_position.direction_to(point + Vector2.UP * 10.0)
		push_combat_mist(point, direction * 610.0 + Vector2.UP * 135.0,
			clampf(area.size.length() * 0.72, 108.0, 245.0), 1.35)

func update_wake(actor: Node2D, wake: CPUParticles2D, previous: Vector2, delta: float,
		is_player: bool, near_floor: bool, was_near_floor: bool) -> Vector2:
	var point := actor.global_position
	var motion := point - previous
	var travel := motion.x
	var visible_actor: bool = not bool(actor.call(&"_is_vanished")) if is_player else actor.get_node("Visual/Pose").visible
	var continuous := motion.length_squared() < 135.0 * 135.0
	var radius := 110.0 if is_player else 136.0
	if visible_actor and continuous and motion.length_squared() > pow(delta * 23.0, 2.0):
		var wind := (motion / delta).limit_length(MistFlow.MAX_SPEED)
		if near_floor and absf(travel) > delta * 36.0:
			mist_flow.lift_floor_mist(point.x - signf(travel) * 16.0, wind.x, delta)
		else:
			var body_offset := Vector2.DOWN * (28.0 if is_player else 54.0)
			var sample := point.lerp(previous, 0.5) + body_offset
			sample.y = minf(sample.y, floor_y - 22.0)
			mist_flow.push_wind(sample, wind, radius, delta)
		if near_floor != was_near_floor and absf(motion.y) > delta * 130.0:
			var vertical := 720.0 if motion.y > 0.0 else -570.0
			mist_flow.push_wind(Vector2(point.x, floor_y - 32.0), Vector2(wind.x * 0.4, vertical),
				radius * 1.3, delta, 2.4)
	wake.global_position = Vector2(point.x - signf(travel) * 16.0, floor_y - 16.0)
	wake.direction = Vector2(-signf(travel) * 0.52, -1.0).normalized()
	wake.emitting = visible_actor and continuous and near_floor and absf(travel) > delta * 36.0
	return point
