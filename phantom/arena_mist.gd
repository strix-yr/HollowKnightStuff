extends Node2D

const ArenaCamera := preload("res://phantom/arena_camera.gd")
const MistFlow := preload("res://phantom/mist_flow.gd")
const FLOW_STEP := 1.0 / 30.0

@onready var distant_mist: Sprite2D = $DistantMist
@onready var falling_mist: Sprite2D = $RisingMist
@onready var foreground_mist: Sprite2D = $ForegroundMist
@onready var foreground_floor_mist: Sprite2D = $ForegroundFloorMist
@onready var player: Node2D = $Zemer
@onready var boss: Node2D = $Phantom
@onready var floor_shape: CollisionShape2D = $Stage/Floor
@onready var floor_y := (floor_shape.global_transform * floor_shape.shape.get_rect()).position.y
@onready var idle_alphas := Vector4(distant_mist.modulate.a, falling_mist.modulate.a,
	foreground_mist.modulate.a, foreground_floor_mist.modulate.a)

var last_player := Vector2.ZERO
var last_boss := Vector2.ZERO
var player_wake: CPUParticles2D
var boss_wake: CPUParticles2D
var falling_clouds: CPUParticles2D
var mist_flow: MistFlow
var flow_elapsed := 0.0
var depth_origins: Dictionary[Node2D, Vector2]
var depth_motion: Dictionary[Node2D, Vector2]

@onready var arena_camera: ArenaCamera = $ArenaCamera

func _ready() -> void:
	# Use the tracked camera position after it updates, independent of impact shake.
	process_priority = 10
	add_depth_layer($ChamberDepth, Vector2(0.95, 0.92))
	add_depth_layer($BackWall, Vector2(0.88, 0.84))
	add_depth_layer($InnerVault, Vector2(0.60, 0.53))
	add_depth_layer(distant_mist, Vector2(0.45, 0.36))
	# Keep the organ, pipe bodies and exhaust mouths in world space. Covers are
	# shallow decoration, so their outline barely shifts against the pipes.
	for part: Node2D in $Organparts.get_children():
		var part_name := String(part.name).to_lower()
		if part_name.begins_with("pipecover") or part_name.begins_with("column"):
			add_depth_layer(part, Vector2(0.055, 0.035))
	add_depth_layer($LeftButtress, Vector2(-0.16, -0.12))
	add_depth_layer($RightButtress, Vector2(-0.16, -0.12))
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

	falling_clouds = CPUParticles2D.new()
	falling_clouds.name = "FallingFogClouds"
	falling_clouds.texture = cloud
	falling_clouds.color_ramp = mist_lifetime()
	falling_clouds.emitting = false
	falling_clouds.local_coords = false
	falling_clouds.amount = 29
	falling_clouds.lifetime = 6.4
	falling_clouds.position = Vector2(0.0, -720.0)
	falling_clouds.direction = Vector2.DOWN
	falling_clouds.spread = 22.0
	falling_clouds.gravity = Vector2(0.0, 10.0)
	falling_clouds.initial_velocity_min = 57.0
	falling_clouds.initial_velocity_max = 108.0
	falling_clouds.scale_amount_min = 1.25
	falling_clouds.scale_amount_max = 3.6
	falling_clouds.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	falling_clouds.emission_rect_extents = Vector2(930.0, 75.0)
	add_child(falling_clouds)

func add_depth_layer(layer: Node2D, motion: Vector2) -> void:
	depth_origins[layer] = layer.position
	depth_motion[layer] = motion

func _process(_delta: float) -> void:
	var travel := to_local(arena_camera.global_position) - to_local(arena_camera.resting_center)
	for layer: Node2D in depth_motion:
		layer.position = depth_origins[layer] + travel * depth_motion[layer]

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
	wake.amount = 10
	wake.lifetime = 0.92
	wake.spread = 38.0
	wake.gravity = Vector2(0.0, -17.0)
	wake.initial_velocity_min = 26.0
	wake.initial_velocity_max = 81.0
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
	falling_clouds.modulate.a = 0.21 * progress
	falling_clouds.emitting = progress > 0.0
	var wake_alpha := lerpf(0.28, 0.56, progress)
	player_wake.modulate.a = wake_alpha
	boss_wake.modulate.a = wake_alpha

func _physics_process(delta: float) -> void:
	if is_instance_valid(player):
		last_player = update_wake(player, player_wake, last_player, delta)
	else:
		player_wake.emitting = false
	if is_instance_valid(boss):
		last_boss = update_wake(boss, boss_wake, last_boss, delta)
	else:
		boss_wake.emitting = false
	flow_elapsed += delta
	while flow_elapsed >= FLOW_STEP:
		mist_flow.step(FLOW_STEP)
		flow_elapsed -= FLOW_STEP

func push_mist_jet(ground: Vector2, width: float, height: float, descending: bool, fill: float, strength: float, delta: float) -> void:
	mist_flow.push_jet(ground, width, height, descending, fill, strength, delta)

func update_wake(actor: Node2D, wake: CPUParticles2D, previous: Vector2, delta: float) -> Vector2:
	var point := actor.global_position
	var motion := point - previous
	var travel := motion.x
	if motion.length_squared() < 125.0 * 125.0 and motion.length_squared() > pow(delta * 30.0, 2.0):
		var sample := point.lerp(previous, 0.5) + Vector2(0.0, 24.0)
		mist_flow.push_actor(sample, motion, 115.0 if actor == player else 138.0, delta)
	wake.global_position = Vector2(point.x, floor_y - 16.0)
	wake.direction = Vector2(-signf(travel), -0.24).normalized()
	wake.emitting = point.y > floor_y - 108.0 and absf(travel) > delta * 72.0 and absf(travel) < 72.0
	return point
