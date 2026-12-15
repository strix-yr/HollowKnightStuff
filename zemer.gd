extends CharacterBody2D

const RestLoadout := preload("res://zemer_loadout.gd")
const ATTACK_EDGE_FADE := preload("res://zemer_attack_fade.gdshader")

signal health_changed(current: int, maximum: int)
signal focus_changed(current: int, maximum: int)
signal focus_blocked(required: int)
signal low_health_mode_changed(enabled: bool, bonus_percent: int)
signal flow_mode_changed(enabled: bool)
signal flow_echo_mode_changed(enabled: bool)
signal died
signal ground_stab_impact(origin: Vector2)
signal parry_succeeded(source: Node)

const GroundWave = preload("res://ground_wave.gd")
const StatusHud = preload("res://zemer_status_hud.gd")
const HealPetals = preload("res://zemer_heal_petals.gd")
const CombatHitboxDebug = preload("res://combat_hitbox_debug.gd")
const CombatFeedback = preload("res://zemer_combat_feedback.gd")
const MAX_FOCUS := 6
const ATTACK_BUFFER_SECONDS := 0.30
const HEAL_FOCUS_COST := 2
const HEAL_MASK_FRACTION := 0.10
const HEAL_CAST_TIME := 0.5
const POGO_HIT_START := 0.36
const POGO_HIT_END := 0.80
const POGO_PLAYBACK_MULTIPLIER := 1.25
const POGO_MAX_SWEEP_STEP := 120.0
const AERIAL_LAUNCH_FRAME := 5
const AERIAL_LAST_HIT_FRAME := 10
const PLAYER_AERIAL_WINDUP_FRAME_WEIGHT := 0.94
const LOW_HEALTH_SPEED_BONUS := [0, 55, 40, 25, 15, 5]
const IMPACT_GUARD_SECONDS := 0.12
const GROUND_STAB_GUARD_SECONDS := 0.20
const QUICK_WAVE_PLAYBACK := 1.42
const QUICK_WAVE_WALK_SPEED := 0.80
const WEAPON_CLASH_SECONDS := 0.055
const PARRY_GUARD_SECONDS := 0.333
const FOCUS_COSTS := {
	&"throw_nail": 2, &"small_wave": 1, &"small_wave_ground": 1,
	&"air_kick": 2, &"thrust": 2, &"estocada": 2, &"aerial_combo": 2,
	&"small_wave_air": 1, &"air_wave_dash": 1, &"air_wave_landing": 1, &"air_cut_landing": 3,
	&"air_wave_dive": 1, &"large_wave_dive": 2, &"air_cut_chase": 3, &"air_cut_dive": 3,
	&"slam": 3, &"spinattack": 3, &"dashingattacks": 3, &"hypercut": 4,
	&"sprite_disappear": 3, &"aerial_strike": 3,
	&"lock_kick": 3, &"kick_wave": 3, &"kick_airattack": 3,
	&"counter": 3, &"counterattack": 3, &"large_wave": 2, &"hyper_dash": 3,
	&"long_combo": 4, &"petal_guard": 4,
}
const HURTBOX_HEIGHT_SCALE := 0.85
const HURTBOX_FEET_TRIM := 0.17
# Base Knight tuning from the Unity build, at this project's 42 px/world unit.
const WORLD_UNIT := 42.0
const KNIGHT_RUN_SPEED := 8.3 * WORLD_UNIT
const PLAYER_RUN_SPEED := KNIGHT_RUN_SPEED * 1.22
const PLAYER_WALK_PLAYBACK := 1.30
const FLOW_ACTION_SPEED := 2.65
const FLOW_RUN_MULTIPLIER := 1.85
const FLOW_DASH_MULTIPLIER := 1.75
const FLOW_WAVE_SPEED := 2.25
const NAIL_FOLLOWUP_HOLD_SECONDS := 0.30
const PLAYER_NAIL_THROW_SPEED := 1.12
const FLOW_NAIL_THROW_SPEED := 2.20
const FLOW_ALPHA := 0.42
const FLOW_TRAIL_LIFETIME := 0.075
const FLOW_TRAIL_INTERVAL := 0.045
const FLOW_ECHO_POGO_VARIATION_CHANCE := 0.18
const FLOW_ECHO_CHAIN_CHANCE := 0.45
const FLOW_ECHO_DAMAGE_SCALE := 0.4
const FLOW_ECHO_LUNGE_SPEED := 1375.0
const FLOW_ECHO_LUNGE_DISTANCE := 208.0
const FLOW_ECHO_REPOSITION_DISTANCE := 175.0
const FLOW_ECHO_DASH_TRAIL_SPACING := 42.0
const FLOW_ECHO_DELAY := 0.08
const FLOW_ECHO_FADE := 0.20
const FLOW_ECHO_RATE := 0.55
const FLOW_ECHO_LIMIT := 1
const FLOW_PETAL_BANDS := 6
const FLOW_PETAL_LIMIT := 192
const FLOW_SPECIAL_GAP := 0.22
const FLOW_SPECIAL_COOLDOWNS := {
	&"wave": 0.85, &"thrust": 0.75, &"aerial": 0.90, &"dash": 0.90,
	&"air_cut": 0.90, &"kick": 0.85, &"heavy": 1.10, &"petal_guard": 2.0,
	&"sprite_disappear": 0.85, &"counterattack": 0.75, &"heal": 1.25,
}
const PLAYER_DASH_SPEED_MULTIPLIER := 1.20
const MAX_LOW_HEALTH_DASH_SPEED_BONUS := 0.35
const MAX_LOW_HEALTH_DASH_DURATION_BONUS := 0.12
const DASH_JUMP_CANCEL_WINDOW := 0.055
const DASH_JUMP_CARRY_LIMIT := PLAYER_RUN_SPEED * 1.65
const DASH_JUMP_CARRY_DECEL := PLAYER_RUN_SPEED * 4.0
const KNIGHT_JUMP_SPEED := 16.65 * WORLD_UNIT
const KNIGHT_GRAVITY := 60.0 * 0.79 * WORLD_UNIT
const KNIGHT_JUMP_MIN_TIME := 0.08
const KNIGHT_JUMP_DRIVE_TIME := 0.20
const KNIGHT_DRIVEN_SPEED := KNIGHT_JUMP_SPEED - KNIGHT_GRAVITY * 0.02
const JUMP_RELEASE_GRAVITY := KNIGHT_GRAVITY * 4.0
const PLAYER_FALL_LIMIT := 25.0 * WORLD_UNIT
const PLAYER_REENTRY_DIVE_SPEED_MULTIPLIER := 3.0
const PLAYER_AIRATTACK_SPEED_MULTIPLIER := 1.5
const PLAYER_CROSSING_SPEED_MULTIPLIER := 1.15

@export_group("Playable Ze'mer")
@export var controls_enabled: bool = true
@export var register_as_player: bool = true
@export var max_health: int = 1500
@export var walk_speed: float = 350.0
@export var jump_velocity: float = -660.0
@export var double_jump_speed: float = 820.0
@export var normal_jump_gravity: float = 2330.0
@export var gravity: float = 2100.0
# Extra acceleration only during descent, so the I attack keeps its launch height.
@export var falling_gravity_multiplier: float = 1.40
@export var fall_speed_limit: float = 1350.0
@export var aerial_steering: float = 165.0
@export var main_sprite_faces_right: bool = true
# Idle, walking, and both combo sheets can have different native facings.
@export var idle_sprite_faces_right: bool = false
@export var combo_sprite_faces_right: bool = false
@export var long_combo_sprite_faces_right: bool = true
@export var walk_sprite_faces_right: bool = false
# Existing SpriteFrames animation "turn" plays when reversing direction.
@export var turn_sprite_faces_right: bool = true
@export_range(0.5, 3.0, 0.1) var turn_animation_speed: float = 3.0
# These source sprite sheets face LEFT, unlike the default battle animations.
@export var thrust_sprite_faces_right: bool = false
@export var aerial_strike_sprite_faces_right: bool = false
@export var counter_sprite_faces_right: bool = false
@export var dash_combo_sprite_faces_right: bool = false
# These animation sheets face the opposite direction from default combat art.
@export var slam_sprite_faces_right: bool = false
@export var dodge_sprite_faces_right: bool = false
# Kick sprites face the opposite way from her default combat sprite sheet.
@export var kick_sprite_faces_right: bool = false
# New property avoids older Inspector overrides from V22 restoring the wrong flip.
@export var hypercut_sprite_faces_right_corrected: bool = false
@export_range(0, 40, 1) var hypercut_hit_frame: int = 7
# Let the impact effect/hitbox survive the final sprite long enough to register.
# T large-wave casting animation also has its own native direction.
@export var large_shockwave_cast_faces_right: bool = false
@export var small_shockwave_cast_faces_right: bool = false
@export var estocada_sprite_faces_right: bool = false
@export var ground_wave_variation_faces_right: bool = false # Legacy Inspector value from V41.
# Fresh V42 property avoids old saved scene values overriding the corrected flip.
@export var ground_wave_variation_corrected_faces_right: bool = true
# New dedicated property, so the older scene override cannot keep airshockwave reversed.
@export var airshockwave_sprite_faces_right_corrected: bool = true
@export var disappear_sprite_faces_right_corrected: bool = false
# Q's automatic nail-teleport preparation and follow-up have their OWN
# native facing. They do not inherit X or the generic aerial descent flip.
@export var nail_teleport_prepare_faces_right: bool = false
@export var nail_teleport_attack_faces_right: bool = false
@export var movement_dash_sprite_faces_right: bool = true # Old Inspector setting; superseded below.
@export var movement_dash_flip_corrected_faces_right: bool = false
@export var movement_dash_speed: float = 1680.0
# Applies even if the scene saved its original dash-speed Inspector override.
# Double speed over the same animation duration means twice the dash distance.
@export var movement_dash_speed_multiplier: float = 1.0
@export var movement_dash_cooldown: float = 0.60
@export var movement_dash_duration: float = 0.16
@export var disappear_sprite_animation_speed_multiplier: float = 1.85
# Applied once to Ze'mer's entire scene tree, including collisions and attack effects.
@export var attack_effects_face_right: bool = false
@export var slash_hitboxes_face_right: bool = true
# This is the dedicated aerial CollisionShape2D under zemerslashes.
# Do NOT use the separate aerialcut Area2D or any other slash shapes for I/P.
@export var aerial_slash_hitbox_name: String = "aerialattack1"
@export var aerial_forward_speed: float = 885.0
@export var aerial_gravity_multiplier: float = 1.35
@export var aerial_landing_grace: float = 0.65
@export_group("I attack - fast aerial arc")
# Strong forward travel the ENTIRE I attack, without changing its parabolic jump.
@export var aerial_strike_forward_speed: float = 950.0
# Slightly higher than V8's 55 pixels; still much lower than the original giant jump.
@export var aerial_strike_arc_height: float = 80.0
@export var aerial_strike_min_flight_time: float = 0.30
# I and P play the preparation frames in place; jump and dash start
# together exactly as sprite index 3 becomes active (no timed delay).
@export_group("Aerial kick")
@export var kick_launch_frame: int = 6
@export var kick_hit_frame: int = 7
@export var kick_diagonal_speed: float = 675.0
@export var kick_down_speed: float = 530.0
@export var kick_dash_duration: float = 0.12
@export_group("M / B airborne kick chains")
# M and B appear above the ground immediately, then play the existing
# kick animation. They do not have a slow ground-based jump wind-up.
@export var chained_kick_appearance_height: float = 250.0
@export var chained_kick_landing_down_speed: float = 2450.0
@export var chained_kick_dive_forward_speed: float = 1350.0

@export_group("New aerial attacks: N / B")
@export var descent_appear_height: float = 205.0
@export var descent_hit_frame: int = 3
@export var descent_forward_speed: float = 1720.0
@export var descent_minimum_down_speed: float = 2450.0
@export var descent_hitbox_name: String = "counter"
@export var descent_sprite_faces_right: bool = false
@export var quick_airattack_spawn_height: float = 145.0
@export_group("Disappear / followups")
# N toggles a white-fog disappearance after attacks; never use dissapear sprites.
@export var vanish_mode_default_on: bool = false
@export var vanish_flash_duration: float = 0.18
# The flash/fog begins during the last 0.18s of each terminal attack,
# rather than adding an extra 0.18s AFTER its final sprite.
@export var vanish_sync_with_attack_end: bool = true
@export var vanish_hidden_duration: float = 0.12
@export var vanish_reappear_duration: float = 0.24
@export var vanish_reappear_distance: float = 115.0
@export var vanish_fog_puff_count: int = 13
@export var idle_disappear_after: float = 0.0 # Legacy setting; auto-idle vanish disabled.
@export var airkick_auto_shockwave_chance: float = 0.70
@export var disappear_slide_speed: float = 720.0
@export var disappear_particle_count: int = 12
@export var vanish_glow_radius: float = 90.0
@export var disappear_sprite_jump_forward_speed: float = 1780.0
@export var disappear_sprite_jump_up_speed: float = 1080.0 # Legacy Inspector field.
@export var disappear_small_jump_up_speed: float = 260.0
@export var disappear_frame4_rise_speed: float = 18.0
# X: ignore gravity beginning on animation frame 4 until disappearance completes.
@export_range(0, 30, 1) var disappear_gravity_off_frame: int = 4
# Short safe teleport at the end of the actual dissapear animation.
@export var disappear_sprite_teleport_distance: float = 115.0

@export_group("Attacks")
@export var basic_damage: int = 40
@export var long_combo_damage: int = 42
@export var dash_damage: int = 45
@export var aerial_damage: int = 45
@export var playable_retreating_aerial_damage: int = 65
@export var playable_landing_cut_damage: int = 80
@export var playable_nail_followup_damage: int = 90
@export var counter_damage: int = 55
@export var playable_counter_damage: int = 130
@export var hypercut_damage: int = 50
@export var playable_hypercut_damage: int = 220
@export var estocada_damage: int = 48
@export var playable_estocada_damage: int = 70
@export_range(0, 20, 1) var estocada_hit_frame: int = 2
# shockwavevariation may be just a few sprites; clamp release to its last.
@export_range(0, 30, 1) var grounded_shockwave_release_frame: int = 7 # Legacy Inspector property.
# New IDs avoid previously saved V43 Inspector values overriding exact frames.
@export_range(0, 30, 1) var ground_wave_frame3_corrected: int = 3
@export var shockwave_damage: int = 45
@export var quick_ground_wave_damage: int = 55
@export var quick_ground_wave_speed: float = 1100.0
@export var large_shockwave_damage: int = 65
@export var playable_large_shockwave_damage: int = 120
@export var shockwave_release_frame: int = 7
@export var shockwave_recovery: float = 0.45
@export var shockwave_animation_hold_time: float = 1.30
@export var shockwave_length_multiplier: float = 1.0
@export var shockwave_thickness_multiplier: float = 1.0
@export_range(0, 60, 1) var large_shockwave_spawn_frame: int = 7
# Both wave casts need their own direction independent of idle art.
@export var large_shockwave_speed: float = 735.0
@export var large_shockwave_lifetime: float = 1.12
@export var large_shockwave_animation_hold_time: float = 1.30
# T is exactly the SAME animated shockwave2 projectile as R, uniformly
# enlarged to 3x. No special artwork, shape geometry, or ground alignment.
@export_range(1.0, 8.0, 0.25) var large_shockwave_size_multiplier: float = 3.0
@export var m_followup_wave_speed: float = 1075.0
# Additional per-move multipliers preserve earlier scene speed overrides.
@export_range(0.1, 2.0, 0.05) var m_wave_speed_multiplier: float = 0.80
@export var m_followup_wave_lifetime: float = 2.55
@export_group("Ground slam: two accelerating shockwaves")
@export var slam_impact_frame: int = 5
@export var slam_wave_start_speed: float = 480.0
@export var slam_wave_exponential_acceleration: float = 3.3
@export var slam_wave_max_speed: float = 3100.0
@export var slam_wave_lifetime: float = 0.80
@export var slam_wave_length_multiplier: float = 1.40
@export var slam_wave_thickness_multiplier: float = 1.65
@export_range(0.1, 2.0, 0.05) var e_wave_speed_multiplier: float = 0.80
@export_range(1.0, 3.0, 0.05) var e_wave_extra_thickness: float = 1.35
@export var slam_wave_damage: int = 55
@export var ground_stab_impact_damage: int = 115
@export var ground_attack_scale := 1.0
@export var low_attack_draw_order := -20
@export_group("Stab the ground: quick camera shake")
@export var slam_camera_shake_enabled: bool = true
@export_range(0.02, 0.5, 0.01) var slam_camera_shake_duration: float = 0.13
@export_range(0.0, 40.0, 0.5) var slam_camera_shake_strength: float = 12.0
@export_group("Throwable nail (Q)")
# Uses the existing nail Area2D, its Sprite2D and CollisionShape2D.
# These distances and speeds are WORLD pixels; the projectile art and
# collision preserve Ze'mer's quarter-scale size from the scene.
@export var nail_throw_sprite_faces_right: bool = true
@export var nail_sprite_faces_right: bool = false
@export_range(0.25, 1.0, 0.05) var nail_windup_speed_multiplier := 0.8
@export_range(0, 40, 1) var nail_throw_frame: int = 3
@export var nail_throw_spawn_offset: Vector2 = Vector2(105.0, -18.0)
@export var nail_throw_speed: float = 2247.5
@export var nail_return_speed: float = 1356.0
@export var nail_throw_range: float = 580.0
# V30: 580 base x 5 = 2900 world pixels. Multiplier is separate so any
# existing Inspector override of the original range still gains 5x reach.
@export_range(1.0, 15.0, 0.5) var nail_range_multiplier: float = 5.0
@export var nail_mouse_throw_gravity: float = 180.0
@export var nail_mouse_lock_radius: float = 150.0
# Kept for existing Inspector compatibility; the nail now recalls immediately
# on reaching maximum range in open air, instead of pausing and falling.
@export var nail_max_range_fall_timeout: float = 1.65
@export var nail_catch_radius: float = 24.0
# After powered flight distance runs out the nail FALLS, rather than
# instantly returning and making the next Q start a new throw.
@export var nail_post_range_gravity: float = 2650.0
@export var nail_post_range_horizontal_deceleration: float = 360.0
@export var nail_post_range_auto_recall_seconds: float = 18.0
@export var nail_outbound_damage: int = 46
@export var nail_return_damage: int = 40
@export_group("Nail terrain embedding / retrieval")
# Must match the physics layer containing walls, ground, and TileMapLayers.
@export_flags_2d_physics var nail_terrain_mask: int = 1
const NAIL_ANCHOR_LAYER := 1 << 6
@export var nail_throw_upward_speed: float = 140.0
@export var nail_throw_gravity: float = 1850.0
@export var nail_embed_offset: float = 5.0
@export var nail_wall_retrieval_hover: float = 0.14
@export var nail_wall_side_offset: float = 38.0
@export var nail_floor_teleport_height: float = 175.0
@export var nail_min_air_clearance: float = 130.0
@export var nail_target_search_range: float = 1450.0
@export var nail_lockon_dash_speed: float = 2700.0
@export_group("Q Nail Teleport -> Airattack")
@export var nail_airattack_dash_speed: float = 6200.0
@export var nail_followup_void_distance: float = 1040.0
@export var nail_followup_max_travel_time: float = 0.30
@export var nail_followup_ground_search_depth: float = 380.0
@export var nail_ground_probe_total_depth: float = 50000.0
@export var nail_dash_ground_contact_margin: float = 6.0
# Airattack's native pose slopes slightly less than 45 degrees downward.
@export_range(0.0, 89.0, 1.0) var nail_airattack_native_down_angle: float = 40.0
@export var nail_teleport_fog_time: float = 0.18
@export var nail_lockon_max_dash_seconds: float = 1.0
@export var nail_lockon_contact_distance: float = 38.0
# The kick artwork's baseline slash direction, measured from horizontal.
# Nail lock-on rotates its attack art/hitbox relative to this built-in angle,
# so a mouse target above, below, or behind her is actually aimable.
@export_range(0.0, 89.0, 1.0) var nail_kick_native_downward_angle_degrees: float = 40.0
# Legacy compatibility setting from V30, no longer forces a downward approach.
@export var nail_lockon_minimum_height_above_enemy: float = 100.0
@export_group("Attack timing")
# Speeds up attacks and slash art without accelerating idle or walking.
@export_range(1.0, 3.0, 0.05) var attack_animation_speed_multiplier: float = 1.55
var low_health_mode_enabled := true
var flow_mode_enabled := false
var phantom_ultra_enabled := false
var flow_combat_time := 0.0
var flow_special_ready_at := 0.0
var flow_family_ready_at: Dictionary = {}
var flow_petal_glow: CanvasItemMaterial
var flow_petal_remaining := 0.0
var flow_petal_count := 0
var flow_petal_samples: Dictionary = {}
var flow_petal_random := RandomNumberGenerator.new()
var rest_loadout
var rest_companion_cooldown := 1.4
var reflection_target: Node2D
var reflection_arrival: Node2D
var reflection_windup := 0.0
var reflection_move: StringName
var reflection_aim := Vector2.ZERO
var rest_companion_last_attack: StringName
var flow_echo_enabled := false
var flow_echo_seen_action := -1
var flow_echoes: Array[Dictionary] = []
var flow_echo_rescue: AnimatedSprite2D
var flow_echo_followup: Dictionary = {}
var flow_echo_random := RandomNumberGenerator.new()
var flow_echo_guard_frame := -1
var flow_echo_guard_replayed := false
var flow_echo_nails: Array[Dictionary] = []
var action_speed_multiplier := 1.0
var shown_low_health_bonus := 0
@export_range(1.0, 3.0, 0.05) var attack_effect_speed_multiplier: float = 1.45
@export var basic_recovery: float = 0.0
@export var special_recovery: float = 0.0
# Buffer attack inputs and start the next attack as early as the penultimate
# sprite, provided the outgoing move's damaging sprite has already happened.
@export var instant_attack_chaining: bool = true
@export_group("Mouse combo variations")
@export_range(2, 6, 1) var hyper_dash_passes: int = 3
@export var hyper_dash_speed: float = 1850.0
# HYPER_DASH uses the hypercut art, but its traveling direction needs a
# DIFFERENT flip from the stationary hypercut animation.
@export var hyper_dash_sprite_faces_right: bool = true # Legacy, ignored by the moving flurry.
# The traveling Hypercut sprites face LEFT natively, just like the stationary pose.
# Fresh setting avoids old scene Inspector overrides of the legacy setting.
@export var hyper_dash_corrected_sprite_faces_right: bool = false
@export_range(1.0, 5.0, 0.1) var hyper_dash_speed_multiplier_corrected: float = 2.0
# Cap EACH pass independently. Fast travel is kept, but the flurry no longer
# crosses an entire arena during each Hypercut animation.
@export_range(50.0, 1600.0, 10.0) var hyper_dash_pass_distance: float = 1250.0
@export_range(0.05, 0.5, 0.01) var hyper_dash_pause_seconds: float = 0.16
@export var hyper_dash_damage: int = 45
@export var long_combo_dash_enabled: bool = true
@export var long_combo_dash_speed: float = 1700.0
@export_range(1, 4, 1) var long_combo_crossings: int = 2
@export var long_combo_opening_height: float = 450.0
@export var long_combo_dive_height: float = 330.0
@export var long_combo_crossing_entry_height: float = 120.0
@export var long_combo_backdash_speed: float = 1050.0
@export_range(1.0, 2.5, 0.05) var long_combo_animation_speed_multiplier: float = 1.25
@export_group("Petal Slash Guard (Z)")
@export var slash_petals_enabled: bool = true
@export_range(3, 12, 1) var slash_petal_count: int = 6
# Legacy V47 fields kept for existing Inspector scenes; this defensive
# ability uses the independent settings below instead of V47's 0.26s burst.
@export var slash_petal_visual_scale: float = 0.55
@export var slash_petal_duration: float = 0.26
@export var petal_guard_duration: float = 4.5
# Petal guard uses the exact V47 art layout (same sprite, position, angle,
# and transparency). Its size is twice the original slash_petal_visual_scale.
@export var petal_guard_visual_scale: float = 1.10 # Legacy V48 setting.
@export_range(1.0, 5.0, 0.1) var petal_original_art_size_multiplier: float = 2.0
@export var petal_guard_orbit_radius: float = 85.0 # Legacy, NOT used.
@export var petal_guard_orbit_angular_speed: float = 3.1 # Legacy, NOT used.
@export var petal_guard_contact_damage: int = 24
@export var petal_guard_hit_interval: float = 0.50
@export var parry_hold_duration: float = 0.48
@export var parry_cooldown: float = 0.75
@export_group("Frame-fitted body collision")
# Animation-specific alignment. The playable body keeps its scene shape.
@export var frame_fitted_body_enabled: bool = true
@export var frame_fitted_body_animations: PackedStringArray = PackedStringArray(["counter", "dodge", "slam", "stabtheground"])
@export_range(0.35, 1.0, 0.05) var frame_body_min_height_ratio: float = 0.60
@export_range(0.30, 1.0, 0.05) var frame_body_max_width_ratio: float = 0.85
# Small sprite-only lift for poses that draw below the physical floor line.
# All dimensions here are LOCAL sprite pixels, before 0.25 root scaling.
@export_range(0.0, 80.0, 1.0) var frame_visual_max_lift: float = 38.0
# Fine tune only the affected poses without modifying their damaging hitboxes.
# Positive moves artwork DOWN; negative moves it UP (WORLD pixels).
@export var slam_visual_y_correction: float = 2.5
@export var counter_visual_y_correction: float = -6.0
@export var damage_invulnerability: float = 1.30 # Hollow Knight: 1.3 s after a hit.
@export var dodge_invulnerability: float = 0.0
@export var attack_collision_mask: int = 2147483647

@export_group("Dash movement")
@export var dash_early_speed: float = 690.0
@export var dash_mid_speed: float = 1375.0
@export var dash_last_burst_speed: float = 2700.0
# K: short bursts start 1 sprite BEFORE its damaging frames (3, 11, 17).
@export var dash_short_burst_speed: float = 1450.0
@export var dash_slide_speed: float = 1230.0
@export_range(0, 20, 1) var dash_slide_start_frame: int = 9
@export_range(0, 30, 1) var dash_slide_end_frame: int = 12
@export var dash_random_finisher_enabled: bool = true
@export_group("R: airborne shockwave prep + dash")
@export_range(0, 30, 1) var r_air_wave_release_frame: int = 3 # Legacy property.
@export_range(0, 30, 1) var r_air_wave_frame7_corrected: int = 7
@export_range(0.1, 3.0, 0.1) var r_air_dash_speed_multiplier: float = 1.0
@export_flags_2d_physics var slash_terrain_exclusion_mask: int = 1
@export var dash_short_burst_duration: float = 0.082
@export var dash_final_burst_duration: float = 0.17
@export var dash_last_burst_start: float = 0.76
@export var dash_last_burst_end: float = 0.91
@export var long_combo_final_burst_speed: float = 1770.0
@export var long_combo_short_lunge_speed: float = 525.0
@export var thrust_short_lunge_speed: float = 910.0
@export var counter_short_lunge_speed: float = 480.0
@export var long_combo_final_burst_start: float = 0.76
@export var long_combo_final_burst_end: float = 0.90
@export var shockwave_speed: float = 550.0
@export var shockwave_lifetime: float = 1.15
# Approximately 10x projectile travel distance, without making the waves
# enormous or forcing them to linger for 10x as long.
@export_range(1.0, 15.0, 0.5) var shockwave_travel_multiplier: float = 10.0
@export_range(1.0, 10.0, 0.25) var shockwave_travel_speed_multiplier: float = 1.0

@onready var zemer_sprite: AnimatedSprite2D = get_node_or_null("zemer") as AnimatedSprite2D
@onready var estocada_effect: AnimatedSprite2D = get_node_or_null("estocada/estocada") as AnimatedSprite2D
@onready var body_collision: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
@onready var damage_hurtbox: CollisionShape2D = get_node_or_null("Hurtbox/CollisionShape2D") as CollisionShape2D
@onready var zemer_camera: Camera2D = get_node_or_null("Camera2D") as Camera2D

const ANIM_IDLE: StringName = &"standidle1"
const ANIM_HEAL: StringName = &"heal_bow"
const ANIM_IDLE_ALT: StringName = &"standidle(herantennaschangethatsall)"
const ANIM_WALK: StringName = &"walk"
const ANIM_FALLING: StringName = &"falling"
const ANIM_CHILL: StringName = &"chill"
const ANIM_TURN: StringName = &"turn"
const ANIM_BASIC: StringName = &"attackcombo"
const PRIMARY_SLASHES: Array[StringName] = [&"mainattackvariation", &"mainattackvariation2", &"mainattackvariation3"]
const PRIMARY_HIT_FRAMES: Array[Vector2i] = [Vector2i(2, 4), Vector2i(3, 5), Vector2i(1, 5)]
const PLAYER_PRIMARY_WINDUP_WEIGHT := 0.55
const PLAYER_PRIMARY_RECOVERY_WEIGHT := 0.72
const ANIM_LONG_COMBO: StringName = &"attackcombolong"
const LONG_COMBO_DIVE_LAUNCH_FRAME := 8
const LONG_COMBO_DASH_VANISH_TIME := 0.085
const LONG_COMBO_DASH_VANISH_RATE := 1.55
const ANIM_DASH_ANTIC: StringName = &"dashattackantic"
const ANIM_DASH: StringName = &"dashingattacks"
const ANIM_MOVEMENT_DASH: StringName = &"dash"
const ANIM_AIR_KICK: StringName = &"airkick"
const ANIM_AERIAL: StringName = &"aerialattack"
const ANIM_JUMP_STRIKE: StringName = &"pogo"
const ANIM_COUNTER: StringName = &"counter"
const ANIM_SHOCKWAVE: StringName = &"airshockwave"
const ANIM_SHOCKWAVE_GROUND: StringName = &"shockwavevariation"
const ANIM_LARGE_SHOCKWAVE: StringName = &"shockwavebig"
const ANIM_AIR_DESCENT: StringName = &"airdashgoingdownforattack"
const ANIM_QUICK_AIRATTACK: StringName = &"airattack"
const ANIM_DISAPPEAR: StringName = &"dissapear"
const ANIM_DODGE: StringName = &"dodge"
const ANIM_SLAM: StringName = &"slam"
const ANIM_STAB: StringName = &"stabtheground"
const ANIM_ESTOCADA: StringName = &"estocada"
const ANIM_THRUST: StringName = &"attackthendissapear"
const ANIM_HYPERCUT: StringName = &"hypercut"
const ANIM_BOSS_HYPER_DASH: StringName = &"boss_hypercut_crossing"
const ANIM_BOSS_COMBO_DASH: StringName = &"boss_combo_dash_crossing"
const BOSS_COMBO_DASH_SOURCE: StringName = &"combodashattackfull"
const BOSS_COMBO_DASH_START := 13
const BOSS_COMBO_DASH_FLIP := 19 - BOSS_COMBO_DASH_START
const BOSS_COMBO_DASH_SPEED_MULTIPLIER := 1.35
const BOSS_SPIN_DASH_SPEED_MULTIPLIER := 1.30
const HYPER_DASH_LAUNCH_FRAME := 6
const HYPER_DASH_HOLD_FRAME := 7
const BOSS_HYPER_DASH_FRAME_COUNT := 12
const ANIM_THROW_NAIL: StringName = &"throwingnail"
const WAVE_FLOOR_CLIP_SHADER := preload("res://zemer_wave_floor_clip.gdshader")
# Local launch adjustment applied to both the blade and capsule.
const SMALL_WAVE_SPAWN_OFFSET := Vector2(-197.56522, 32.0)

enum MoveState {
	FREE,
	BASIC,
	PRIMARY_SLASH,
	LONG_COMBO,
	LONG_WAVE,
	AIR_REENTRY,
	POGO,
	SPIN,
	AERIAL_TURN,
	AERIAL_RETURN_TURN,
	DASH_ANTIC,
	DASH,
	AIR_KICK,
	AERIAL,
	JUMP_STRIKE,
	THRUST,
	ESTOCADA,
	SLAM,
	HYPERCUT,
	HYPER_DASH,
	SHOCKWAVE,
	LARGE_SHOCKWAVE,
	AIR_DESCENT,
	AIR_CUT_QUICK,
	DISAPPEAR,
	DISAPPEAR_SPRITE,
	PARRY_WAIT,
	PARRY_COUNTER,
	STANDING_COUNTER,
	DODGE,
	THROW_NAIL,
	MOVEMENT_DASH,
	NAIL_PREPARE,
	NAIL_AIRATTACK,
	AIR_WAVE_PREPARE,
	AIR_WAVE_DASH,
	HEAL,
	BOSS_CHILL,
	BOSS_COUNTER_KNOCKOUT,
	AIR_CUT_CHASE,
	AIR_CUT_ARRIVAL
}

const PLAYER_MOVEMENT_STATES := [MoveState.FREE, MoveState.PRIMARY_SLASH, MoveState.POGO]
const FRAME_FITTED_SLASH_STATES := [MoveState.PRIMARY_SLASH, MoveState.SPIN, MoveState.STANDING_COUNTER]

const COMBAT_CUES := {
	&"slash_alt": preload("res://zemer/sounds/AudBasicSlash2.wav"),
	&"dash_intro": preload("res://zemer/sounds/AudDashIntro.wav"),
	&"backdash": preload("res://zemer/sounds/Zem_Backdash.wav"),
	&"blade": preload("res://zemer/sounds/ZemBladeShine.wav"),
	&"land": preload("res://zemer/sounds/AudLand.wav"),
	&"slash": preload("res://zemer/sounds/AudBasicSlash1.wav"),
	&"heavy": preload("res://zemer/sounds/AudBigSlash2.wav"),
	&"thrust": preload("res://zemer/sounds/ZAudHoriz.wav"),
	&"kick": preload("res://zemer/sounds/AudBigSlash.wav"),
	&"dash": preload("res://zemer/sounds/AudDash.wav"),
	&"guard": preload("res://zemer/sounds/ZAudCounter.wav"),
	&"wave": preload("res://zemer/sounds/AudBigSlash.wav"),
	&"nail": preload("res://zemer/sounds/sword.wav"),
	&"fall": preload("res://zemer/sounds/ZAudP1Death2.wav"),
}
var combat_audio: AudioStreamPlaybackPolyphonic
var attack_voices: Array[AudioStream] = []
var alternate_slash := false
var attack_voice_attempted := false
var attack_voice_cooldown := 0.0
var attack_voice_rng := RandomNumberGenerator.new()
var state: MoveState = MoveState.FREE
var health: int = 0
var exploration_abilities_free := false:
	set(value):
		if value != exploration_abilities_free:
			nail_teleport_requested = false
		exploration_abilities_free = value
var heal_queued := false
var heal_from_buffer := false
var heal_elapsed := 0.0
var heal_committed := false
var heal_frame_offsets := PackedFloat32Array()
var heal_petals: HealPetals
var combat_hitbox_debug: CombatHitboxDebug
var attack_guard_time := 0.0
var pogo_guard_start := POGO_HIT_START
var clash_used := false
var clash_source: Node2D
var parry_damage_source: Node
var parry_guard_remaining := 0.0
var parried_attack_targets: Dictionary = {}
var focus := 1
var action_generation := 0
var dead: bool = false
var facing: float = 1.0
var turn_in_progress: bool = false
var turn_target_facing: float = 1.0
var turn_flip_completed: bool = false
var invulnerability_time: float = 0.0
# Three black hurt flashes; independent of parry/dash invulnerability.
var hurt_flash_remaining: float = 0.0
var hurt_flash_duration: float = 1.30
var hurt_flash_original_color: Color = Color.WHITE

var attack_recovery_time: float = 0.0
var dash_cooldown_time: float = 0.0
var movement_dash_remaining := 0.0
var movement_dash_active_speed := 0.0
var dash_jump_buffered := false
var dash_jump_carry := 0.0
var player_afterimage_remaining := 0.0
var air_dash_used := false
var double_jump_used := false
var base_jump_active := false
var base_jump_braking := false
var base_jump_time := 0.0
var counter_cooldown_time: float = 0.0
var current_action_time: float = 0.0
var boss_first_attack_after_chill := false
var boss_knockout_remaining := 0.0
var boss_knockout_provoked := false
var boss_cautious_after_knockout := false
var boss_windup_remaining := 0.0
var boss_windup_frame := -1
var boss_windup_seconds := 0.0
var current_action_limit: float = 1.0
var current_damage: int = 0
var current_attack_area: Area2D = null
var current_attack_windows: Array[Vector2] = []
var active_window: int = -1
var hit_this_window: Dictionary = {}
var queued_long_combo: bool = false
var counter_holding: bool = false
var counter_hold_left: float = 0.0
var shockwave_fired: bool = false
var scripted_hits: Array[Dictionary] = []
var percentage_slash_hitbox: String = ""
var slash_area: Area2D = null
var slash_hitboxes: Dictionary = {}
var slash_gap_shapes: Dictionary = {}
var last_slash_damage_frame := -1
var last_slash_damage_hits: Dictionary = {}
var last_slash_gap: CollisionShape2D
var enabled_slash_shape: CollisionShape2D
var slash_original_scale: Vector2 = Vector2.ONE
var aerial_waiting_for_landing: bool = false
var aerial_strike_landed: bool = false
var aerial_animation_length: float = 0.0
var kick_dash_started: bool = false
var kick_dash_remaining: float = 0.0
var dash_burst_index: int = -1
var dash_burst_remaining: float = 0.0
var dash_burst_speed: float = 0.0
var aerial_strike_gravity: float = 0.0
var aerial_strike_delay_remaining: float = 0.0
# Launch is triggered by the sprite frame, never by an elapsed-time timer.
var aerial_strike_launch_pending: bool = false
var original_sprite_speed_scale: float = 1.0
var hypercut_hit_started: bool = false
var estocada_finished_waiting: bool = false
var estocada_effect_started := false

var slam_wave_fired: bool = false
var camera_shake_remaining := 0.0
var camera_shake_duration := 0.0
var camera_shake_strength := 0.0
var camera_rest_offset: Vector2 = Vector2.ZERO
var airborne_appearance_grounded: bool = false
var descent_off_ground_seen: bool = false
var disappear_slide_active: bool = false
var disappear_particles_fired: bool = false
var idle_still_time: float = 0.0
var airkick_shockwave_pending: bool = false
# 0 normal U kick, 1 M: freeze kick frame 7 until landing -> airshockwave,
# 2 B: go straight from kick frame 7 into airattack with zero delay.
var kick_chain_mode: int = 0
var kick_last_frame_held: bool = false
# Teleported aerial attacks hover until the designated dash frame.
var airborne_hovering: bool = false
var airborne_diving: bool = false
var airborne_impact_frame_held: bool = false
var ground_slam_was_in_air: bool = false

var attack_areas: Dictionary = {}
var original_effect_scales: Dictionary = {}
var shockwave_template: Area2D = null
var small_shockwave_template: Area2D = null
var traveling_shockwaves: Array[Dictionary] = []
var shockwave_from_m: bool = false
var quick_ground_wave := false
var vanish_mode_enabled: bool = false
var vanish_phase: int = 0
var vanish_elapsed: float = 0.0
var vanish_playback_speed := 1.0
var vanish_windup_active: bool = false
var vanish_windup_start_seconds: float = 0.0
var vanish_saved_material: Material = null
var vanish_saved_modulate: Color = Color.WHITE
var vanish_white_material: ShaderMaterial = null
var vanish_radial_shader: Shader = null
var disappear_sprite_jump_fired: bool = false
var disappear_hidden_gravity_locked: bool = false
var r_air_wave_fired: bool = false

# nail is an editable template in zemer.tscn, not a permanently active
# off-screen hitbox. Its thrown duplicate moves independently of Ze'mer.
var nail_template: Area2D = null
var flying_nail: Area2D = null
var nail_throw_released: bool = false
var nail_returning: bool = false
var nail_flight_direction: float = 1.0
var nail_flight_velocity: Vector2 = Vector2.RIGHT
var nail_throw_aim_position: Vector2 = Vector2.ZERO
var nail_dash_aim_position: Vector2 = Vector2.ZERO
var boss_nail_followup_target := Vector2.ZERO
var nail_outbound_distance: float = 0.0
var nail_max_range_fall_elapsed: float = 0.0
var nail_post_range_active: bool = false
var nail_hit_ids: Dictionary = {}
var nail_embedded: bool = false
var nail_teleport_requested: bool = false
var nail_followup_held := false
var nail_followup_binding := 0
var attack_still_generation := -1
var nail_followup_elapsed := 0.0
var nail_outbound_time_scale := 1.0
var grounded_nail_time := 0.0
var manual_vanish_wait := false
var dash_vanish_buffered := false
@export var enemy_contact_damage := 1
var nail_embedded_normal: Vector2 = Vector2.ZERO
var nail_vertical_speed: float = 0.0
# Chain mode 3: nail retrieval -> hover in air -> locked-on airkick.
var nail_lock_target: Node2D = null
var nail_lock_direction: Vector2 = Vector2.RIGHT
var nail_mouse_dash_target: Vector2 = Vector2.ZERO
var nail_kick_hover_remaining: float = 0.0
var nail_kick_dash_started: bool = false
var nail_kick_dash_elapsed: float = 0.0
var nail_kick_target_hit: bool = false
# Q teleport branch: aim during the hover, then sweep to the locked destination.
var nail_ballistic_landed := false
var nail_ballistic_target := Vector2.ZERO
var nail_followup_travel_speed := 0.0
var nail_trail_remaining := 0.0
var nail_ballistic_animation_done := false
# Cached once from alpha bounds, never read texture pixels every frame.
var body_original_shape: Shape2D = null
var body_original_position: Vector2 = Vector2.ZERO
var sprite_original_offset: Vector2 = Vector2.ZERO
var sprite_original_x := 0.0
var sprite_original_material: Material
var shockwave_floor_clip: ShaderMaterial
var lookout_mist_material: ShaderMaterial
var lookout_mist_strength := 0.0
var body_frame_cache: Dictionary = {}
var body_frame_active_key: String = ""
var attack_buffer_remaining := 0.0
var buffered_attack_direction := 0.0
var combo_next_attack: StringName = &"":
	set(move):
		combo_next_attack = move
		attack_buffer_remaining = 0.0
		buffered_attack_direction = 0.0
var combat_feedback: CombatFeedback
var grounded_slash_recoil := 0.0
var recoil_action_generation := -1
var clash_timer: Timer
var clash_pause_active := false
var clash_resume_scale := 1.0
# -1: no left-click chain, otherwise index of the NEXT requested move.
var primary_combo_step := -1
var primary_follow_up := false
var hyper_dash_pass_index: int = 0
var hyper_dash_direction: float = 1.0
var hyper_dash_pause_left: float = 0.0
var hyper_dash_pass_start_x: float = 0.0
var boss_hyper_dash_end_x := 0.0
var boss_hyper_dash_braking_distance := 0.0
var boss_hyper_dash_started := false
var boss_hyper_dash_finishing := false
var boss_combo_dash_pending := false
var starting_reentry_followup := false
# Z's petal field: real Area2D hitboxes, not the old visual-only combo effect.
var active_slash_petals: Array[Dictionary] = []
var petal_guard_remaining: float = 0.0
var petal_guard_elapsed: float = 0.0
var petal_guard_enemy_next_hit: Dictionary = {}


func _ready() -> void:
	if register_as_player and FileAccess.file_exists(RestLoadout.SAVE_PATH):
		rest_loadout = RestLoadout.new()
		rest_loadout.load_saved()
	if zemer_sprite == null or zemer_sprite.sprite_frames == null:
		push_error("Ze'mer: missing child AnimatedSprite2D named 'zemer' with SpriteFrames.")
		set_physics_process(false)
		set_process_unhandled_key_input(false)
		return

	var audio := AudioStreamPlayer2D.new()
	audio.stream = AudioStreamPolyphonic.new()
	audio.volume_db = -5.0
	audio.max_distance = 2400.0
	audio.attenuation = 0.65
	for index in range(2, 14):
		attack_voices.append(load("res://zemer/sounds/ZAudAtt%d.wav" % index) as AudioStream)
	add_child(audio)
	audio.play()
	combat_audio = audio.get_stream_playback() as AudioStreamPlaybackPolyphonic

	# Preserve the scene's animation speed. Only I temporarily changes it.
	original_sprite_speed_scale = zemer_sprite.speed_scale
	vanish_mode_enabled = vanish_mode_default_on
	if zemer_camera != null:
		camera_rest_offset = zemer_camera.offset

	ai_phase_two = ai_enabled and start_in_phase_two
	if register_as_player:
		add_to_group(&"player")
		add_to_group(&"ally")
		combat_hitbox_debug = CombatHitboxDebug.new()
		add_child(combat_hitbox_debug)
		combat_hitbox_debug.global_transform = Transform2D.IDENTITY
	combat_feedback = CombatFeedback.new()
	combat_feedback.top_level = true
	combat_feedback.z_as_relative = false
	combat_feedback.z_index = 14
	add_child(combat_feedback)

	health = max_health
	health_changed.emit(health, max_health)
	if register_as_player:
		var hud_layer := CanvasLayer.new()
		hud_layer.name = "StatusHUD"
		hud_layer.layer = 2
		add_child(hud_layer)
		var hud := StatusHud.new()
		hud_layer.add_child(hud)
		health_changed.connect(hud.update_health)
		focus_changed.connect(hud.update_focus)
		focus_blocked.connect(hud.show_focus_needed)
		low_health_mode_changed.connect(hud.show_low_health_mode)
		flow_mode_changed.connect(hud.show_flow_mode)
		flow_echo_mode_changed.connect(hud.show_flow_echo_mode)
		health_changed.connect(_on_health_for_low_health_mode)
		hud.update_health(health, max_health)
		hud.update_focus(focus, MAX_FOCUS)

	# The SpriteFrames are copied so changing loop flags here doesn't modify
	# other characters using the same imported resource.
	var own_frames: SpriteFrames = zemer_sprite.sprite_frames.duplicate(true) as SpriteFrames
	if own_frames != null:
		if not own_frames.has_animation(ANIM_JUMP_STRIKE) and own_frames.has_animation(&"aerialattack1"):
			own_frames.rename_animation(&"aerialattack1", ANIM_JUMP_STRIKE)
		var has_playable_fall := register_as_player and own_frames.has_animation(ANIM_FALLING)
		if not has_playable_fall and own_frames.has_animation(&"jump") and not own_frames.has_animation(&"fall"):
			var count := own_frames.get_frame_count(&"jump")
			if count > 0:
				own_frames.add_animation(&"fall")
				own_frames.set_animation_speed(&"fall", 8.0)
				for index in range(maxi(0, count - 2), count):
					own_frames.add_frame(&"fall", own_frames.get_frame_texture(&"jump", index))
		for clip in [&"aerialattack", &"airattack", &"airdashgoingdownforattack", &"airkick", &"airshockwave", &"attackcombo", &"attackcombolong", &"attackthendissapear", &"counter", &"counterattack", &"dashattackantic", &"dashingattacks", &"dissapear", &"estocada", &"hypercut", &"shockwavebig", &"shockwavevariation", &"stabtheground", &"throwingnail", &"dodge"]:
			if own_frames.has_animation(clip):
				own_frames.set_animation_speed(clip, 12.0)
		_set_nail_throw_windup(own_frames)
		if not register_as_player:
			_set_boss_aerial_windup(own_frames)
			if own_frames.has_animation(ANIM_STAB):
				# ZSlamNew repeats the fourth drawing before the ground impact.
				own_frames.set_frame(ANIM_STAB, 3, own_frames.get_frame_texture(ANIM_STAB, 3), 3.0)
			if ai_phase_two:
				_add_boss_dash_clip(own_frames, BOSS_COMBO_DASH_SOURCE, ANIM_BOSS_COMBO_DASH, BOSS_COMBO_DASH_START, 25)
		if register_as_player or ai_phase_two:
			_add_boss_dash_clip(own_frames, ANIM_HYPERCUT, ANIM_BOSS_HYPER_DASH, 0, BOSS_HYPER_DASH_FRAME_COUNT)
		if register_as_player:
			_trim_primary_slash_timing(own_frames)
			if own_frames.has_animation(ANIM_HYPERCUT) and own_frames.get_frame_count(ANIM_HYPERCUT) > 1:
				var anticipation := clampi(hypercut_hit_frame - 1, 0, own_frames.get_frame_count(ANIM_HYPERCUT) - 2)
				var duration := own_frames.get_frame_duration(ANIM_HYPERCUT, anticipation)
				duration += own_frames.get_animation_speed(ANIM_HYPERCUT) * 0.26
				own_frames.set_frame(ANIM_HYPERCUT, anticipation, own_frames.get_frame_texture(ANIM_HYPERCUT, anticipation), duration)
			_build_heal_animation(own_frames)
			if own_frames.has_animation(ANIM_AERIAL):
				for index in mini(AERIAL_LAUNCH_FRAME, own_frames.get_frame_count(ANIM_AERIAL)):
					var weight := own_frames.get_frame_duration(ANIM_AERIAL, index) * PLAYER_AERIAL_WINDUP_FRAME_WEIGHT
					own_frames.set_frame(ANIM_AERIAL, index, own_frames.get_frame_texture(ANIM_AERIAL, index), weight)
			if own_frames.has_animation(ANIM_ESTOCADA):
				for index in own_frames.get_frame_count(ANIM_ESTOCADA):
					if index != estocada_hit_frame:
						var weight := own_frames.get_frame_duration(ANIM_ESTOCADA, index) * 0.80
						own_frames.set_frame(ANIM_ESTOCADA, index, own_frames.get_frame_texture(ANIM_ESTOCADA, index), weight)
		zemer_sprite.sprite_frames = own_frames
		for animation_name: StringName in own_frames.get_animation_names():
			if animation_name != ANIM_IDLE and animation_name != ANIM_IDLE_ALT and animation_name != ANIM_WALK:
				own_frames.set_animation_loop(animation_name, false)

	# Cache each frame's alpha silhouette once. Restrict collision to the body,
	# not sword slashes, and keep the collider's BOTTOM anchored at the feet.
	if body_collision != null and body_collision.shape != null:
		body_original_shape = body_collision.shape
		body_original_position = body_collision.position
		_setup_damage_hurtbox()
	sprite_original_offset = zemer_sprite.offset
	sprite_original_x = zemer_sprite.position.x
	sprite_original_material = zemer_sprite.material
	var wave_floor := get_tree().get_first_node_in_group(&"shockwave_floor")
	if wave_floor is CollisionPolygon2D and not wave_floor.polygon.is_empty():
		_setup_wave_floor_clip(wave_floor.to_global(wave_floor.polygon[0]).y)
	elif wave_floor is CollisionShape2D and wave_floor.shape is RectangleShape2D:
		_setup_wave_floor_clip(wave_floor.to_global(Vector2.UP * wave_floor.shape.size.y * 0.5).y)
	_build_frame_body_cache()
	if estocada_effect != null and estocada_effect.sprite_frames != null and estocada_effect.sprite_frames.has_animation(&"estocada"):
		var effect_frames := estocada_effect.sprite_frames.duplicate() as SpriteFrames
		effect_frames.set_animation_loop(&"estocada", false)
		estocada_effect.sprite_frames = effect_frames
	zemer_sprite.animation_finished.connect(_on_animation_finished)
	zemer_sprite.frame_changed.connect(_on_zemer_frame_changed)
	for area_name: String in ["estocada", "hypercut", "aerialcut", "bigcut", "aerial"]:
		var area: Area2D = _find_attack_area(area_name)
		if area != null:
			attack_areas[area_name] = area
			original_effect_scales[area_name] = area.scale
			_configure_attack_area(area)
			# Keep existing slashes behind the ground. Hypercut is the one
			# exception: its actual Area2D effect must be visible on impact.
			if area_name not in ["estocada", "aerial"]:
				area.z_as_relative = false
				area.z_index = 1 if area_name == "hypercut" else low_attack_draw_order
			_set_area_enabled(area, false)
			if area_name == "hypercut":
				for child: Node in area.get_children():
					if child is AnimatedSprite2D:
						var effect := child as AnimatedSprite2D
						effect.animation_finished.connect(effect.hide)

	slash_area = _find_attack_area("zemerslashes")
	if slash_area != null:
		slash_original_scale = slash_area.scale
		_configure_attack_area(slash_area)
		# Damage sensors should never detect the terrain layer. This does
		# NOT modify the CharacterBody2D floor/wall collision mask.
		slash_area.collision_mask = attack_collision_mask & ~slash_terrain_exclusion_mask
		slash_area.z_as_relative = false
		slash_area.z_index = low_attack_draw_order
		for child: Node in slash_area.get_children():
			if child is CollisionShape2D:
				var shape: CollisionShape2D = child as CollisionShape2D
				slash_hitboxes[String(shape.name).to_lower()] = shape
				if register_as_player and shape.has_meta(&"gap_frames"):
					var frames: Vector2i = shape.get_meta(&"gap_frames")
					var key := "%s:%d" % [shape.get_meta(&"gap_animation"), frames.y]
					slash_gap_shapes[key] = shape
				shape.set_deferred("disabled", true)
		for required_name: String in ["counter", "attackthendissapear", "aerialattack1", "airkick", "pogo"]:
			if required_name == "pogo" and not register_as_player:
				continue
			if not slash_hitboxes.has(required_name):
				push_warning("Ze'mer: missing zemerslashes hitbox: " + required_name)

	shockwave_template = _find_attack_area("shockwave2")
	if shockwave_template != null:
		shockwave_template.visible = false
		shockwave_template.monitoring = false
		_set_area_enabled(shockwave_template, false)
	small_shockwave_template = _find_attack_area("shockwavesmall")
	if small_shockwave_template != null:
		small_shockwave_template.monitoring = false
		small_shockwave_template.collision_layer = 0
		_set_area_enabled(small_shockwave_template, false)

	# The authored nail is positioned away from the character in the editor.
	# Hide it permanently and use its EXACT art/collision as a projectile source.
	# NEVER use the template's authored position as the throw spawn position.
	nail_template = get_node_or_null("nail") as Area2D
	if nail_template != null:
		_configure_attack_area(nail_template)
		_set_area_enabled(nail_template, false)
	else:
		push_warning("Ze'mer Q: missing Area2D named 'nail' in zemer.tscn")

	if ai_enabled and not register_as_player and _has_animation(ANIM_CHILL):
		_begin_action(MoveState.BOSS_CHILL, ANIM_CHILL)
		zemer_sprite.pause()
	else:
		_apply_facing()
		_play_locomotion()


func _setup_wave_floor_clip(floor_y: float) -> void:
	shockwave_floor_clip = ShaderMaterial.new()
	shockwave_floor_clip.shader = WAVE_FLOOR_CLIP_SHADER
	shockwave_floor_clip.set_shader_parameter("floor_y", floor_y)
	zemer_sprite.animation_changed.connect(_update_cast_floor_clip)
	_update_cast_floor_clip()


func _update_cast_floor_clip() -> void:
	# The paving has transparent pixels. Clip the cast to the walkable plane.
	var clip_cast := zemer_sprite.animation == ANIM_LARGE_SHOCKWAVE and shockwave_floor_clip != null
	if lookout_mist_strength > 0.0:
		lookout_mist_material.set_shader_parameter("clip_floor", clip_cast)
		zemer_sprite.material = lookout_mist_material
	else:
		zemer_sprite.material = shockwave_floor_clip if clip_cast else sprite_original_material


func set_lookout_mist(strength: float) -> void:
	if strength <= 0.0 and lookout_mist_strength <= 0.0 and (lookout_mist_material == null or zemer_sprite.material != lookout_mist_material):
		return
	lookout_mist_strength = strength
	if lookout_mist_material == null:
		lookout_mist_material = ShaderMaterial.new()
		lookout_mist_material.shader = WAVE_FLOOR_CLIP_SHADER
		if shockwave_floor_clip != null:
			lookout_mist_material.set_shader_parameter("floor_y", shockwave_floor_clip.get_shader_parameter("floor_y"))
	lookout_mist_material.set_shader_parameter("mist_amount", strength)
	if vanish_white_material == null or zemer_sprite.material != vanish_white_material:
		_update_cast_floor_clip()


func _setup_damage_hurtbox() -> void:
	if damage_hurtbox != null:
		return
	var body_rect := body_collision.shape.get_rect()
	var area := Area2D.new()
	area.name = "Hurtbox"
	area.transform = body_collision.transform
	area.collision_layer = 8
	area.collision_mask = 0
	area.monitoring = false
	var shape := RectangleShape2D.new()
	var feet_trim := HURTBOX_FEET_TRIM if register_as_player else 0.0
	shape.size = Vector2(body_rect.size.x, body_rect.size.y * (HURTBOX_HEIGHT_SCALE - feet_trim))
	damage_hurtbox = CollisionShape2D.new()
	damage_hurtbox.name = "CollisionShape2D"
	damage_hurtbox.shape = shape
	var damage_bottom := body_rect.end.y - body_rect.size.y * feet_trim
	damage_hurtbox.position = Vector2(body_rect.get_center().x, damage_bottom - shape.size.y * 0.5)
	area.add_child(damage_hurtbox)
	add_child(area)


func _build_frame_body_cache() -> void:
	body_frame_cache.clear()
	if not frame_fitted_body_enabled or body_original_shape == null:
		return
	var frames: SpriteFrames = zemer_sprite.sprite_frames
	var base_rect: Rect2 = body_original_shape.get_rect()
	var base_w: float = maxf(4.0, base_rect.size.x)
	var base_h: float = maxf(4.0, base_rect.size.y)
	var sprite_scale_y: float = maxf(0.001, absf(zemer_sprite.scale.y))
	var collision_scale_y: float = maxf(0.001, absf(body_collision.scale.y))
	var floor_line: float = body_original_position.y + base_rect.end.y * collision_scale_y
	var fitted_animations: PackedStringArray = frame_fitted_body_animations.duplicate()
	if not fitted_animations.has("counterattack"):
		fitted_animations.append("counterattack")
	if not fitted_animations.has(String(ANIM_STAB)):
		fitted_animations.append(String(ANIM_STAB))
	for name_str: String in fitted_animations:
		var anim: StringName = StringName(name_str)
		if not frames.has_animation(anim):
			continue
		var first_used: Rect2i = Rect2i()
		for frame_no: int in range(frames.get_frame_count(anim)):
			var tex: Texture2D = frames.get_frame_texture(anim, frame_no)
			if tex == null:
				continue
			var frame_image: Image = tex.get_image()
			if frame_image == null or frame_image.is_empty():
				continue
			var frame_bounds := frame_image.get_used_rect()
			if frame_bounds.size.x <= 1 or frame_bounds.size.y <= 1:
				continue
			if first_used.size.y <= 0:
				first_used = frame_bounds
			var relative_height: float = float(frame_bounds.size.y) / maxf(1.0, float(first_used.size.y))
			var relative_width: float = float(frame_bounds.size.x) / maxf(1.0, float(first_used.size.x))
			var new_h: float = clampf(base_h * relative_height, base_h * frame_body_min_height_ratio, base_h)
			var new_w: float = clampf(base_w * relative_width * frame_body_max_width_ratio, base_w * 0.40, base_w * frame_body_max_width_ratio)
			# A capsule is less likely than a rectangle to catch floor corners.
			var fitted_shape: Shape2D
			if body_original_shape is CapsuleShape2D:
				var fitted_capsule := CapsuleShape2D.new()
				fitted_capsule.radius = minf(new_w * 0.5, new_h * 0.48)
				fitted_capsule.height = maxf(new_h, fitted_capsule.radius * 2.0)
				fitted_shape = fitted_capsule
			else:
				var fitted_rect := RectangleShape2D.new()
				fitted_rect.size = Vector2(new_w, new_h)
				fitted_shape = fitted_rect
			# Every frame's collider touches the SAME floor plane as the
			# authored body shape. Reducing height never sinks Zemer.
			var frame_shape_bottom: float = fitted_shape.get_rect().end.y * collision_scale_y
			var new_pos: Vector2 = body_original_position + Vector2(0.0, base_rect.end.y * collision_scale_y - frame_shape_bottom)
			# A few counter poses draw below the grounded collision body.
			# Lift only the artwork, and cap the lift so swords cannot yank her.
			var center_shift: float = tex.get_size().y * 0.5 if zemer_sprite.centered else 0.0
			var visual_bottom: float = zemer_sprite.position.y + (sprite_original_offset.y + float(frame_bounds.end.y) - center_shift) * sprite_scale_y
			var visual_lift: float = clampf(visual_bottom - floor_line, 0.0, frame_visual_max_lift)
			# Slam's lowered stance contains sword/hair below the feet;
			# auto-lifting based on those pixels makes her hover.
			if anim == ANIM_SLAM or anim == ANIM_STAB:
				visual_lift = 0.0
			var frame_offset: Vector2 = sprite_original_offset - Vector2(0.0, visual_lift / sprite_scale_y)
			body_frame_cache[name_str + ":" + str(frame_no)] = {"shape": fitted_shape, "position": new_pos, "offset": frame_offset}


func _sync_frame_body_collision() -> void:
	if body_collision == null or body_original_shape == null or zemer_sprite == null:
		return
	if state == MoveState.HEAL and zemer_sprite.animation == ANIM_HEAL:
		zemer_sprite.offset = sprite_original_offset + Vector2(0.0, heal_frame_offsets[zemer_sprite.frame])
		return
	var key: String = ""
	if frame_fitted_body_enabled and state != MoveState.FREE:
		var anim_str: String = String(zemer_sprite.animation)
		if anim_str == "counterattack" or frame_fitted_body_animations.has(anim_str) or (state == MoveState.SLAM and zemer_sprite.animation == ANIM_STAB):
			key = anim_str + ":" + str(zemer_sprite.frame)
	if key == body_frame_active_key:
		return
	body_frame_active_key = key
	if key != "" and body_frame_cache.has(key):
		var entry: Dictionary = body_frame_cache[key]
		if not register_as_player:
			body_collision.set_deferred("shape", entry["shape"])
			body_collision.set_deferred("position", entry["position"])
		var animation_adjust: float = 0.0
		if zemer_sprite.animation == ANIM_SLAM:
			animation_adjust = slam_visual_y_correction
		# stabtheground has its own footprint. Don't add old slam's offset.
		elif zemer_sprite.animation in [ANIM_COUNTER, &"counterattack"]:
			animation_adjust = counter_visual_y_correction
		# Sprite.offset is local, while Inspector tuning is in world pixels.
		var world_per_offset: float = maxf(0.001, absf(zemer_sprite.global_scale.y))
		var cached_sprite_offset: Vector2 = entry["offset"]
		zemer_sprite.offset = cached_sprite_offset + Vector2(0.0, animation_adjust / world_per_offset)
	else:
		if not register_as_player:
			body_collision.set_deferred("shape", body_original_shape)
			body_collision.set_deferred("position", body_original_position)
		zemer_sprite.offset = sprite_original_offset


func _physics_process(delta: float) -> void:
	if zemer_sprite == null:
		return

	flow_combat_time += delta
	invulnerability_time = maxf(0.0, invulnerability_time - delta)
	attack_guard_time = maxf(0.0, attack_guard_time - delta)
	parry_guard_remaining = maxf(0.0, parry_guard_remaining - delta)
	_update_hurt_flash(delta)
	attack_recovery_time = maxf(0.0, attack_recovery_time - delta)
	attack_voice_cooldown = maxf(0.0, attack_voice_cooldown - delta)
	dash_cooldown_time = maxf(0.0, dash_cooldown_time - delta)
	dash_jump_carry = move_toward(dash_jump_carry, 0.0, DASH_JUMP_CARRY_DECEL * delta * (FLOW_RUN_MULTIPLIER if flow_mode_enabled else 1.0))
	counter_cooldown_time = maxf(0.0, counter_cooldown_time - delta)
	if attack_buffer_remaining > 0.0:
		attack_buffer_remaining = maxf(0.0, attack_buffer_remaining - delta)
		if attack_buffer_remaining == 0.0:
			combo_next_attack = &""
	_update_pogo_orb()
	_update_shockwaves(delta)
	_update_playable_ground_waves(delta)
	_update_slash_petals(delta)
	_update_camera_shake(delta)
	_update_flying_nail(delta)
	_update_flow_echoes(delta)
	_update_flow_echo_nails(delta)
	_update_rest_companion(delta)
	_process_nail_teleport_request()
	if dead:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * delta * 5.0)
		# Defeat knockback always falls, even if the interrupted move suspended gravity.
		var fall_gravity := gravity * maxf(1.0, falling_gravity_multiplier) if velocity.y >= 0.0 else gravity
		velocity.y = minf(fall_speed_limit * 1.6, velocity.y + fall_gravity * delta)
		move_and_slide()
		return

	if not controls_enabled or ai_enabled:
		heal_queued = false
	if _try_start_queued_heal():
		return
	if state == MoveState.HEAL:
		_update_heal(delta)
		return
	if manual_vanish_wait and state == MoveState.FREE and _is_vanished():
		velocity = Vector2.ZERO
		return
	if ai_enabled:
		_update_boss_ai(delta)
	if boss_windup_remaining > 0.0:
		boss_windup_remaining = maxf(0.0, boss_windup_remaining - delta)
		if boss_windup_remaining > 0.0:
			return
		zemer_sprite.play()
		if state == MoveState.ESTOCADA:
			zemer_sprite.set_frame_and_progress(zemer_sprite.frame, 1.0)
	if state == MoveState.MOVEMENT_DASH:
		var jump_after_dash := dash_jump_buffered and (is_on_floor() or not double_jump_used)
		var can_jump_out := register_as_player and not ai_enabled and jump_after_dash and movement_dash_remaining <= DASH_JUMP_CANCEL_WINDOW
		if movement_dash_remaining <= 0.00001 or can_jump_out:
			var carry_limit := DASH_JUMP_CARRY_LIMIT * (FLOW_RUN_MULTIPLIER if flow_mode_enabled else 1.0)
			var takeoff_carry := clampf(velocity.x * 0.45, -carry_limit, carry_limit)
			dash_jump_buffered = false
			if jump_after_dash:
				combo_next_attack = &""
			_end_action()
			if jump_after_dash and state == MoveState.FREE:
				_try_normal_jump()
				if register_as_player and not ai_enabled:
					dash_jump_carry = takeoff_carry
		else:
			movement_dash_remaining -= delta
	if state == MoveState.FREE:
		_update_free_movement(delta)
	else:
		if state not in PLAYER_MOVEMENT_STATES:
			base_jump_active = false
			base_jump_braking = false
		_update_action_movement(delta)

	# Animate the white flash and fog BEFORE the final attack frame ends.
	# Frame duration, animation FPS, per-frame delays and speed_scale all count.
	_update_vanish_windup()

	# A hidden Ze'mer stays at the vanish point, even above a moving floor.
	# Intentional re-entry makes her visible before resuming movement.
	if state == MoveState.FREE and _is_vanished():
		velocity = Vector2.ZERO
		return
	_apply_gravity(delta)
	_update_player_afterimages(delta)
	move_and_slide()
	_update_grounded_slash_recoil(delta)
	if is_on_floor():
		dash_jump_carry = 0.0
		if (state == MoveState.AERIAL or (register_as_player and state == MoveState.JUMP_STRIKE)) and not aerial_strike_launch_pending:
			aerial_strike_landed = true
			velocity.x = 0.0
		base_jump_active = false
		base_jump_braking = false
		double_jump_used = false
		if state != MoveState.MOVEMENT_DASH:
			air_dash_used = false
	if state == MoveState.POGO:
		_update_attack_frame()
		if _update_attack_hits():
			return
	if not ai_enabled or register_as_player:
		_update_enemy_contact()
	if state == MoveState.AIR_REENTRY and is_on_floor() and velocity.y >= 0.0 and (manual_air_diving or not zemer_sprite.is_playing()):
		_finish_air_reentry()
	if state == MoveState.HYPER_DASH and not _is_boss_hyper_dash() and hyper_dash_pause_left <= 0.0 and zemer_sprite.frame >= 5:
		if absf(global_position.x - hyper_dash_pass_start_x) >= hyper_dash_pass_distance - 0.5 or is_on_wall():
			_update_attack_frame()
			if _update_attack_hits():
				return
			velocity.x = 0.0
			_disable_all_attack_areas()
			current_attack_area = null
			active_window = -1
			if hyper_dash_pass_index == 2 or (ai_enabled and ai_single_pass):
				_end_action()
			else:
				if ai_enabled:
					_spawn_vanish_fog(false, 0.13)
					zemer_sprite.hide()
				hyper_dash_pause_left = hyper_dash_pause_seconds
				zemer_sprite.pause()
	# Floor contact cancels the physical downward impulse immediately;
	# the slash Area2D does not supply any collision force.
	if is_on_floor() and state in [MoveState.AIR_DESCENT, MoveState.AIR_CUT_QUICK,
			MoveState.AIR_WAVE_DASH, MoveState.AIR_KICK] and velocity.y > 0.0:
		velocity.y = 0.0
	if state == MoveState.NAIL_AIRATTACK and nail_ballistic_landed and nail_ballistic_animation_done:
		_end_action()

	if (state == MoveState.AIR_DESCENT or state == MoveState.AIR_CUT_QUICK) and airborne_impact_frame_held and is_on_floor():
		airborne_impact_frame_held = false
		airborne_diving = false
		zemer_sprite.play(zemer_sprite.animation)
		if state == MoveState.AIR_CUT_QUICK:
			velocity = Vector2.ZERO
			airborne_appearance_grounded = true
			current_action_limit = current_action_time + _remaining_sprite_animation_seconds() + 0.1
	if airborne_diving and is_on_floor():
		airborne_diving = false

	if state == MoveState.AIR_DESCENT or state == MoveState.AIR_CUT_QUICK:
		if not is_on_floor():
			descent_off_ground_seen = true
		elif descent_off_ground_seen:
			airborne_appearance_grounded = true

	# Exact frame-7 branching: M holds the pose until landing; B changes
	# straight to the four-frame airattack, even when still above the floor.
	if state == MoveState.AIR_KICK and kick_chain_mode != 0 and zemer_sprite.frame >= kick_hit_frame:
		_update_attack_frame()
		if _update_attack_hits():
			return
		if kick_chain_mode == 2:
			pass # animation_finished starts the follow-up after the full kick.
		elif kick_chain_mode == 3:
			_hold_nail_kick_impact_frame()
		else:
			_hold_kick_on_last_frame()

	if state == MoveState.AIR_KICK and kick_chain_mode == 3 and nail_kick_dash_started:
		var close_to_target: bool = false
		if is_instance_valid(nail_lock_target):
			close_to_target = global_position.distance_to(nail_lock_target.global_position) <= nail_lockon_contact_distance
		else:
			close_to_target = global_position.distance_to(nail_mouse_dash_target) <= nail_lockon_contact_distance
		# Never cancel the strike before frame 7 and its actual hitbox has
		# become active, even if the dash reaches the enemy/ground sooner.
		if kick_last_frame_held and (nail_kick_target_hit or is_on_floor() or close_to_target or nail_kick_dash_elapsed >= nail_lockon_max_dash_seconds):
			_finish_air_kick()
	elif state == MoveState.AIR_KICK and kick_chain_mode == 1 and kick_last_frame_held and is_on_floor():
		_finish_air_kick()
	elif aerial_waiting_for_landing and is_on_floor():
		if state == MoveState.AIR_KICK:
			_finish_air_kick()
		else:
			_end_action()
	if state != MoveState.FREE:
		if state != MoveState.POGO:
			_update_attack_frame()
			_update_attack_hits()
		if state == MoveState.LONG_COMBO:
			_finish_long_combo_crossing_if_ready()
		_try_buffered_dash_vanish()
		if state == MoveState.ESTOCADA and estocada_finished_waiting and not estocada_effect.is_playing():
			_end_action()
		if state == MoveState.BASIC and zemer_sprite.frame >= 17 and zemer_sprite.frame_progress >= 0.85 and (not vanish_mode_enabled or queued_long_combo):
			_end_action()
		if state != MoveState.FREE:
			_try_combo_transition()


func _attack_playback_scale() -> float:
	var move_scale := 1.0
	if state == MoveState.THROW_NAIL and not nail_throw_released:
		if register_as_player:
			var quickening := 1.25 if flow_mode_enabled else PLAYER_NAIL_THROW_SPEED
			move_scale = nail_windup_speed_multiplier * quickening
	elif state == MoveState.SHOCKWAVE and quick_ground_wave:
		move_scale = QUICK_WAVE_PLAYBACK
	var pogo_speed := maxf(1.0, attack_animation_speed_multiplier) * POGO_PLAYBACK_MULTIPLIER if state == MoveState.POGO else 1.0
	return original_sprite_speed_scale * pogo_speed * move_scale * action_speed_multiplier


func _low_health_bonus_percent() -> int:
	if not low_health_mode_enabled or not register_as_player or health <= 0:
		return 0
	var health_pips := ceili(float(health) / maxi(1, max_health) * 10.0)
	return int(LOW_HEALTH_SPEED_BONUS[health_pips]) if health_pips < LOW_HEALTH_SPEED_BONUS.size() else 0


func _on_health_for_low_health_mode(_current: int, _maximum: int) -> void:
	var bonus := _low_health_bonus_percent()
	if low_health_mode_enabled and bonus != shown_low_health_bonus:
		shown_low_health_bonus = bonus
		if not flow_mode_enabled:
			low_health_mode_changed.emit(true, bonus)


func _action_speed_for(move: MoveState) -> float:
	if not register_as_player or ai_enabled:
		return 1.0
	if flow_mode_enabled:
		return FLOW_ACTION_SPEED if move not in [MoveState.FREE, MoveState.HEAL, MoveState.MOVEMENT_DASH] else 1.0
	if move in [MoveState.FREE, MoveState.HEAL, MoveState.MOVEMENT_DASH, MoveState.DODGE, MoveState.PARRY_WAIT,
			MoveState.AERIAL_TURN, MoveState.AERIAL_RETURN_TURN, MoveState.DISAPPEAR, MoveState.DISAPPEAR_SPRITE]:
		return 1.0
	return 1.0 + _low_health_bonus_percent() / 100.0


func _set_flow_mode(enabled: bool) -> void:
	if flow_mode_enabled == enabled:
		return
	var previous_speed := action_speed_multiplier
	var alpha_ratio := FLOW_ALPHA if enabled else 1.0 / FLOW_ALPHA
	flow_mode_enabled = enabled
	if not enabled:
		phantom_ultra_enabled = false
	player_afterimage_remaining = 0.0
	zemer_sprite.modulate.a = clampf(zemer_sprite.modulate.a * alpha_ratio, 0.0, 1.0)
	vanish_saved_modulate.a = clampf(vanish_saved_modulate.a * alpha_ratio, 0.0, 1.0)
	action_speed_multiplier = _action_speed_for(state)
	if state == MoveState.FREE:
		_play_locomotion()
	else:
		zemer_sprite.speed_scale *= action_speed_multiplier / previous_speed
	flow_mode_changed.emit(enabled)


func _input(event: InputEvent) -> void:
	if controls_enabled and not dead and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_8:
		if (flow_mode_enabled or flow_echo_enabled) and register_as_player and not ai_enabled:
			var enable_echo := not flow_echo_enabled
			_set_flow_mode(not enable_echo)
			if rest_loadout == null:
				_set_flow_echo_mode(enable_echo)
			get_viewport().set_input_as_handled()
			return
		if not ai_phase_two:
			if state == MoveState.HEAL:
				_end_heal()
			_set_flow_mode(false)
			ai_enabled = true
			combo_next_attack = &""
			_enter_phase_two()
		get_viewport().set_input_as_handled()
		return
	if register_as_player and controls_enabled and not ai_enabled and not dead and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_9:
		if flow_echo_enabled:
			_set_flow_echo_mode(false)
		else:
			_set_flow_mode(not flow_mode_enabled)
		get_viewport().set_input_as_handled()
		return
	if controls_enabled and not dead and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_0:
		if flow_mode_enabled or flow_echo_enabled:
			if flow_mode_enabled:
				phantom_ultra_enabled = not phantom_ultra_enabled
			get_viewport().set_input_as_handled()
			return
		if manual_vanish_wait:
			_reveal_from_disappearance()
		dash_vanish_buffered = false
		_set_flow_mode(false)
		ai_enabled = not ai_enabled
		dash_jump_buffered = false
		ai_target = null
		ai_scan = 0.0
		combo_next_attack = &""
		if not ai_enabled and is_instance_valid(ai_dummy):
			ai_dummy.queue_free()
			ai_dummy = null
		get_viewport().set_input_as_handled()
		return
	if ai_enabled:
		return
	# Nail and combat chords are handled before GUI input.
	if not controls_enabled or dead or zemer_sprite == null:
		return
	var button := RestLoadout.event_button(event)
	if button == 0:
		return
	var key := int(rest_loadout.action_for(button)) if rest_loadout != null else button
	if key == nail_followup_binding and nail_followup_held and not event.is_pressed():
		nail_followup_held = false
		nail_followup_binding = 0
		if state == MoveState.NAIL_PREPARE:
			_finish_nail_teleport()
		get_viewport().set_input_as_handled()
		return
	if not event.is_pressed() or event.is_echo():
		return
	if state == MoveState.HEAL and key in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT, KEY_SPACE, KEY_SHIFT, KEY_Q, KEY_E, KEY_R, KEY_F, KEY_H, KEY_K, KEY_J, KEY_X, KEY_Y, KEY_N, KEY_Z, -MOUSE_BUTTON_LEFT, -MOUSE_BUTTON_RIGHT]:
		_end_heal()
	if key == KEY_SHIFT and register_as_player:
		_use_shift(_held_horizontal_direction())
		get_viewport().set_input_as_handled()
		return
	if key == KEY_SHIFT and _manual_dash_cancel():
		get_viewport().set_input_as_handled()
		return
	if manual_vanish_wait and key in [KEY_SPACE, KEY_X, KEY_N]:
		get_viewport().set_input_as_handled()
		return
	if key == KEY_Z:
		if not _petal_guard_active():
			_request_attack(&"petal_guard")
		get_viewport().set_input_as_handled()
		return
	match key:
		KEY_Q:
			_use_nail_binding(key)
			get_viewport().set_input_as_handled()
		KEY_C:
			if is_instance_valid(flying_nail):
				_recall_nail()
			else:
				_request_heal()
			get_viewport().set_input_as_handled()
		KEY_E, KEY_F, KEY_R:
			if rest_loadout != null:
				var up := _binding_held(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
				var down := _binding_held(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
				var move: StringName = rest_loadout.ability_for(key, up, down)
				if move == &"throw_nail":
					_use_nail_binding(key)
				else:
					_request_attack(move)
			else:
				_request_combat_chord(key)
			get_viewport().set_input_as_handled()


func _use_nail_binding(key: int) -> void:
	var throwing := state == MoveState.THROW_NAIL and not nail_throw_released
	if is_instance_valid(flying_nail) or throwing:
		combo_next_attack = &""
		nail_dash_aim_position = get_global_mouse_position()
		nail_teleport_requested = true
		nail_followup_held = register_as_player and not exploration_abilities_free
		nail_followup_binding = key if nail_followup_held else 0
		nail_followup_elapsed = 0.0
	else:
		nail_followup_held = false
		_request_attack(&"throw_nail")


func _request_combat_chord(key: int) -> void:
	var up := _binding_held(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var down := _binding_held(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var airborne := not is_on_floor() or velocity.y < -1.0
	var move: StringName
	match key:
		KEY_E:
			if down:
				move = &"slam"
			elif up:
				move = &"large_wave_dive" if airborne else &"large_wave"
			else:
				move = &"air_wave_dive" if airborne else &"small_wave_ground"
		KEY_F:
			move = &"hypercut" if down else &"estocada" if up else &"counter"
		KEY_R:
			if down:
				move = &"air_cut_chase" if airborne else &"air_cut_dive"
			else:
				move = &"hyper_dash" if up else &"aerial_combo"
	_request_attack(move)


func _unhandled_input(event: InputEvent) -> void:
	if ai_enabled:
		return
	if not controls_enabled or dead or zemer_sprite == null:
		return
	if not event.is_pressed() or event.is_echo():
		return
	var button := RestLoadout.event_button(event)
	var action := int(rest_loadout.action_for(button)) if rest_loadout != null else button
	if action == -MOUSE_BUTTON_LEFT:
		_trigger_primary_attack()
		get_viewport().set_input_as_handled()
	elif action == -MOUSE_BUTTON_RIGHT:
		_start_movement_dash()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and action > 0:
		_handle_secondary_binding(action)


func _use_shift(direction: float) -> void:
	if not is_zero_approx(direction):
		_start_movement_dash(direction)
	else:
		_request_attack(&"dodge")


func _manual_dash_cancel() -> bool:
	if manual_vanish_wait:
		return true
	if state in [MoveState.PRIMARY_SLASH, MoveState.POGO]:
		_start_movement_dash()
		return true
	if state == MoveState.SHOCKWAVE and quick_ground_wave:
		if shockwave_fired:
			_start_movement_dash()
		return true
	if state == MoveState.FREE:
		return false
	if state == MoveState.DISAPPEAR and not after_departure.is_valid():
		return true
	dash_vanish_buffered = true
	_try_buffered_dash_vanish()
	return true


func _try_buffered_dash_vanish() -> void:
	if not dash_vanish_buffered or ai_enabled or dead or not zemer_sprite.visible:
		return
	if _estocada_effect_pending() or rage_antic_pending or rage_landed:
		return
	if state in [MoveState.FREE, MoveState.DISAPPEAR, MoveState.DISAPPEAR_SPRITE, MoveState.AIR_REENTRY, MoveState.AERIAL_TURN, MoveState.AERIAL_RETURN_TURN, MoveState.LONG_WAVE, MoveState.DASH_ANTIC, MoveState.NAIL_PREPARE, MoveState.AIR_WAVE_PREPARE]:
		return
	if state == MoveState.HYPER_DASH and hyper_dash_pass_index < 2:
		return
	var last := zemer_sprite.sprite_frames.get_frame_count(zemer_sprite.animation) - 1
	if zemer_sprite.frame < maxi(0, last - 1):
		return
	dash_vanish_buffered = false
	combo_next_attack = &""
	queued_long_combo = false
	manual_air_diving = false
	after_departure = Callable()
	manual_vanish_wait = true
	velocity = Vector2.ZERO
	if not zemer_sprite.visible:
		state = MoveState.FREE
	else:
		_start_disappear()


func _trigger_primary_attack() -> void:
	if dead or not controls_enabled:
		return
	if manual_vanish_wait and state == MoveState.DISAPPEAR:
		combo_next_attack = &"primary_slash"
		return
	if state == MoveState.MOVEMENT_DASH:
		movement_dash_remaining = 0.0
		dash_jump_buffered = false
		velocity.x = 0.0
		_start_primary_attack()
	elif state == MoveState.FREE:
		_start_primary_attack()
	elif state == MoveState.PRIMARY_SLASH and primary_combo_step >= 0 and primary_combo_step < PRIMARY_SLASHES.size() - 1 and combo_next_attack == &"":
		primary_follow_up = true


func _start_primary_attack() -> void:
	var airborne := not is_on_floor() or velocity.y < 0.0
	if register_as_player and airborne and (_binding_held(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)):
		_begin_action(MoveState.POGO, ANIM_JUMP_STRIKE, aerial_damage, "", [Vector2(POGO_HIT_START, POGO_HIT_END)])
		pogo_guard_start = maxf(0.0, POGO_HIT_START - IMPACT_GUARD_SECONDS / _current_animation_duration())
		percentage_slash_hitbox = "pogo"
		pogo_bounced = false
		pogo_enemy_centers.clear()
		var pogo_shape := slash_hitboxes.get("pogo") as CollisionShape2D
		if pogo_shape:
			pogo_previous_center = pogo_shape.global_position
		return
	_play_primary_slash(-1 if airborne else 0)


func _play_primary_slash(step: int) -> void:
	var clip: StringName = ANIM_QUICK_AIRATTACK if step < 0 else PRIMARY_SLASHES[step]
	if not _has_animation(clip):
		return
	primary_combo_step = step
	primary_follow_up = false
	var direction := _held_horizontal_direction()
	if not is_zero_approx(direction):
		facing = signf(direction)
	_begin_action(MoveState.PRIMARY_SLASH, clip, aerial_damage if step < 0 else basic_damage)
	var hit_frames := Vector2i(1, 2) if step < 0 else PRIMARY_HIT_FRAMES[step]
	var hitbox := descent_hitbox_name.to_lower() if step < 0 else "attackcombo"
	_set_scripted_hits([{"first": hit_frames.x, "last": hit_frames.y, "shape": hitbox}])
	zemer_sprite.speed_scale *= 1.30


func _trim_primary_slash_timing(frames: SpriteFrames) -> void:
	for step in PRIMARY_SLASHES.size():
		var clip := PRIMARY_SLASHES[step]
		if not frames.has_animation(clip):
			continue
		var active_frames := PRIMARY_HIT_FRAMES[step]
		for frame in frames.get_frame_count(clip):
			if frame >= active_frames.x and frame <= active_frames.y:
				continue
			var weight := PLAYER_PRIMARY_WINDUP_WEIGHT if frame < active_frames.x else PLAYER_PRIMARY_RECOVERY_WEIGHT
			var duration := frames.get_frame_duration(clip, frame) * weight
			frames.set_frame(clip, frame, frames.get_frame_texture(clip, frame), duration)


func _unhandled_key_input(event: InputEvent) -> void:
	if ai_enabled:
		return
	if not controls_enabled or dead or zemer_sprite == null:
		return
	if event is not InputEventKey:
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var button := RestLoadout.event_button(key_event)
	var key := int(rest_loadout.action_for(button)) if rest_loadout != null else button
	_handle_secondary_binding(key)


func _handle_secondary_binding(key: int) -> void:
	match key:
		KEY_SPACE:
			_try_normal_jump()
			get_viewport().set_input_as_handled()
		KEY_J:
			_request_attack(&"spinattack")
			get_viewport().set_input_as_handled()
		KEY_H:
			_request_attack(&"long_combo")
			get_viewport().set_input_as_handled()
		KEY_K:
			_request_attack(&"long_combo")
			get_viewport().set_input_as_handled()
		KEY_Y:
			if not is_on_floor() or velocity.y < 0.0:
				_start_movement_dash()
			get_viewport().set_input_as_handled()
		KEY_N:
			_toggle_vanish_mode()
			get_viewport().set_input_as_handled()
		KEY_X:
			_request_attack(&"sprite_disappear")
			get_viewport().set_input_as_handled()
		KEY_SHIFT:
			_request_attack(&"dodge")
			get_viewport().set_input_as_handled()


func _try_normal_jump() -> void:
	if player_long_combo_active:
		long_combo_jump_queued = true
		return
	if state == MoveState.MOVEMENT_DASH:
		dash_jump_buffered = true
		return
	if state not in PLAYER_MOVEMENT_STATES:
		return
	var grounded := is_on_floor() and velocity.y >= 0.0
	if not grounded and double_jump_used:
		return
	if _is_vanished():
		_reveal_from_disappearance()
	double_jump_used = not grounded
	base_jump_active = grounded
	base_jump_braking = false
	base_jump_time = 0.0
	velocity.y = -KNIGHT_JUMP_SPEED if grounded else -double_jump_speed
	turn_in_progress = false
	if state == MoveState.FREE:
		_play_locomotion()
		if zemer_sprite.animation == &"jump":
			zemer_sprite.set_frame_and_progress(0, 0.0)


func _cancel_click_attack() -> void:
	if state not in [MoveState.PRIMARY_SLASH, MoveState.POGO]:
		return
	primary_follow_up = false
	combo_next_attack = &""
	queued_long_combo = false
	_end_action()


func _can_attack() -> bool:
	# Global attack recovery is intentionally disabled for fluid combos.
	return state == MoveState.FREE and not dead


func _build_heal_animation(frames: SpriteFrames) -> void:
	if not frames.has_animation(ANIM_IDLE) or not frames.has_animation(&"intro") or frames.get_frame_count(&"intro") <= 13:
		return
	var idle := frames.get_frame_texture(ANIM_IDLE, 0)
	var idle_bottom := _heal_pose_bottom(idle)
	frames.add_animation(ANIM_HEAL)
	frames.set_animation_speed(ANIM_HEAL, 20.0)
	frames.add_frame(ANIM_HEAL, idle)
	heal_frame_offsets.append(0.0)
	for index in [6, 7, 8, 9, 10, 11, 12, 13, 11, 9, 7]:
		var pose_texture := frames.get_frame_texture(&"intro", index)
		frames.add_frame(ANIM_HEAL, pose_texture, 1.8 if index == 13 else 1.0)
		heal_frame_offsets.append(idle_bottom - _heal_pose_bottom(pose_texture))
	frames.add_frame(ANIM_HEAL, idle)
	heal_frame_offsets.append(0.0)


func _heal_pose_bottom(texture: Texture2D) -> float:
	var bottom := float(texture.get_image().get_used_rect().end.y)
	if texture is AtlasTexture:
		bottom += texture.margin.position.y
	if zemer_sprite.centered:
		bottom -= texture.get_height() * 0.5
	return bottom


func _request_heal() -> void:
	if not register_as_player or health >= max_health:
		return
	if state != MoveState.FREE or not is_on_floor() or _is_vanished():
		heal_queued = true
		return
	heal_queued = false
	_start_heal(false)


func _try_start_queued_heal() -> bool:
	if not heal_queued or state != MoveState.FREE or not is_on_floor() or _is_vanished():
		return false
	heal_queued = false
	_start_heal(true)
	return state == MoveState.HEAL


func _start_heal(from_buffer: bool) -> void:
	if health >= max_health or not _has_animation(ANIM_HEAL) or not _flow_special_ready(&"heal"):
		return
	if not flow_mode_enabled and focus < HEAL_FOCUS_COST:
		focus_blocked.emit(HEAL_FOCUS_COST)
		return
	heal_elapsed = 0.0
	heal_committed = false
	heal_from_buffer = from_buffer
	velocity = Vector2.ZERO
	_begin_action(MoveState.HEAL, ANIM_HEAL)
	zemer_sprite.speed_scale = 1.0
	heal_petals = HealPetals.new()
	heal_petals.z_as_relative = false
	heal_petals.z_index = zemer_sprite.z_index + (z_index if zemer_sprite.z_as_relative else 0) - 1
	heal_petals.flash_center = Vector2(facing * 20.0, -17.0)
	add_child(heal_petals)
	heal_petals.top_level = true
	var floor_y := (body_collision.global_transform * body_collision.shape.get_rect()).end.y
	heal_petals.global_position = Vector2(global_position.x, floor_y - 66.0)


func _update_heal(delta: float) -> void:
	if ai_enabled or not controls_enabled or (not heal_committed and not heal_from_buffer and not _binding_held(KEY_C)):
		_end_heal()
		return
	velocity.x = 0.0
	_apply_gravity(delta)
	move_and_slide()
	if not is_on_floor():
		_end_heal()
		return
	if heal_committed:
		return
	heal_elapsed += delta
	heal_petals.charge = minf(1.0, heal_elapsed / HEAL_CAST_TIME)
	if heal_elapsed < HEAL_CAST_TIME:
		return
	if health >= max_health or (not flow_mode_enabled and focus < HEAL_FOCUS_COST):
		_end_heal()
		return
	heal_committed = true
	_commit_flow_special(&"heal")
	_change_focus(-HEAL_FOCUS_COST)
	heal(ceili(max_health * HEAL_MASK_FRACTION))
	heal_petals.release()
	heal_petals = null
	if combat_audio != null:
		combat_audio.play_stream(COMBAT_CUES[&"blade"], 0.0, -12.0, 1.12)


func _end_heal() -> void:
	if is_instance_valid(heal_petals):
		heal_petals.queue_free()
	heal_petals = null
	state = MoveState.FREE
	zemer_sprite.offset = sprite_original_offset
	_play_locomotion()


func _request_attack(move_name: StringName) -> void:
	if dead or not controls_enabled:
		return
	if not _flow_special_ready(_flow_special_family(move_name)) or not _can_afford_focus(move_name):
		return
	if flow_mode_enabled and move_name == &"counter" and state in [MoveState.PARRY_WAIT, MoveState.PARRY_COUNTER]:
		combo_next_attack = &""
		_start_counter_wait()
		return
	var direction := _held_horizontal_direction() if not ai_enabled else 0.0
	if state == MoveState.FREE:
		combo_next_attack = &""
		_perform_attack_request(move_name, direction)
		return
	combo_next_attack = move_name
	if not ai_enabled:
		attack_buffer_remaining = ATTACK_BUFFER_SECONDS
		buffered_attack_direction = direction
	_cancel_vanish_windup()
	_try_combo_transition()


func _focus_cost(move_name: StringName) -> int:
	if flow_mode_enabled:
		return 0
	if exploration_abilities_free and move_name in [&"throw_nail", &"sprite_disappear"]:
		return 0
	return int(FOCUS_COSTS.get(move_name, 0)) if register_as_player else 0


func set_wave_floor_height(floor_y: float) -> void:
	if shockwave_floor_clip != null:
		shockwave_floor_clip.set_shader_parameter("floor_y", floor_y)
	if lookout_mist_material != null:
		lookout_mist_material.set_shader_parameter("floor_y", floor_y)


func _can_afford_focus(move_name: StringName) -> bool:
	var cost := _focus_cost(move_name)
	if focus >= cost:
		return true
	if not ai_enabled:
		focus_blocked.emit(cost)
	return false


func _change_focus(amount: int) -> void:
	if flow_mode_enabled:
		return
	var next := clampi(focus + amount, 0, MAX_FOCUS)
	if next != focus:
		focus = next
		focus_changed.emit(focus, MAX_FOCUS)


func _flow_special_family(move_name: StringName) -> StringName:
	match move_name:
		&"small_wave", &"small_wave_ground", &"small_wave_air", &"large_wave", &"air_wave_dash", &"air_wave_dive", &"large_wave_dive":
			return &"wave"
		&"thrust", &"estocada": return &"thrust"
		&"aerial_strike", &"aerial_combo": return &"aerial"
		&"dashingattacks", &"hyper_dash", &"combo_dash": return &"dash"
		&"air_cut_chase", &"air_cut_dive": return &"air_cut"
		&"lock_kick", &"air_kick", &"kick_wave", &"kick_airattack": return &"kick"
		&"slam", &"hypercut", &"long_combo", &"spinattack": return &"heavy"
		&"petal_guard", &"sprite_disappear", &"counterattack": return move_name
	return &""


func _flow_special_ready(family: StringName) -> bool:
	if not flow_mode_enabled or family == &"":
		return true
	var ready_at := float(flow_family_ready_at.get(family, 0.0))
	return flow_combat_time >= (ready_at if family == &"heal" else maxf(ready_at, flow_special_ready_at))


func _commit_flow_special(family: StringName) -> void:
	if not flow_mode_enabled or family == &"":
		return
	flow_family_ready_at[family] = flow_combat_time + float(FLOW_SPECIAL_COOLDOWNS[family])
	if family != &"heal":
		flow_special_ready_at = flow_combat_time + FLOW_SPECIAL_GAP


func _perform_attack_request(move_name: StringName, direction := 0.0) -> bool:
	var family := _flow_special_family(move_name)
	if not _flow_special_ready(family) or not _can_afford_focus(move_name):
		return false
	var previous_generation := action_generation
	var previous_state := state
	var cost := _focus_cost(move_name)
	if not _execute_attack_request(move_name, direction):
		return false
	if cost > 0 and action_generation == previous_generation and state == previous_state and move_name != &"petal_guard":
		return false
	_commit_flow_special(family)
	_change_focus(-cost)
	return true


func _execute_attack_request(move_name: StringName, direction := 0.0) -> bool:
	match move_name:
		&"petal_guard": return _activate_slash_petal_guard()
		&"spinattack":
			if not is_on_floor() or not _has_animation(&"spinattack"):
				return false
			_begin_action(MoveState.SPIN, &"spinattack", dash_damage)
			_set_scripted_hits([
				{"first": 3, "last": 4, "shape": "counter"},
				{"first": 8, "last": 8, "shape": "counter"},
				{"first": 11, "last": 13, "shape": "counter"},
				{"first": 15, "last": 17, "shape": "counter"},
				{"first": 19, "last": 21, "shape": "counter"},
				{"first": 23, "last": 24, "shape": "counter"}])
		&"basic": _start_basic_combo()
		&"primary_slash": _start_primary_attack()
		&"long_combo": return _start_long_combo()
		&"dashingattacks":
			if not is_on_floor():
				return false
			_start_dash_attack()
		&"movement_dash":
			return _start_movement_dash()
		&"air_dash":
			return (not is_on_floor() or velocity.y < 0.0) and _start_movement_dash()
		&"lock_kick": _depart_for_air_attack(_start_enemy_locked_airkick)
		&"air_kick": _start_air_kick(false)
		&"kick_wave": _depart_for_air_attack(_arrive_for_kick.bind(true))
		&"kick_airattack": _depart_for_air_attack(_arrive_for_kick.bind(false))
		&"aerial_strike": _start_aerial_strike()
		&"aerial_combo": _start_aerial_combo()
		&"large_wave": _start_large_shockwave()
		&"small_wave": _start_shockwave_attack()
		&"small_wave_air", &"air_wave_dash": _start_air_wave_dash()
		&"small_wave_ground":
			if not is_zero_approx(direction):
				facing = signf(direction)
			_start_shockwave_attack(false, 0)
		&"thrust": _start_thrust()
		&"estocada": _start_estocada()
		&"sprite_disappear": return _start_manual_vanish()
		&"slam": _start_ground_slam()
		&"hypercut":
			if not ai_enabled and not is_zero_approx(direction):
				facing = signf(direction)
			_start_hypercut()
		&"hyper_dash":
			var uses_crossing := _has_animation(ANIM_BOSS_HYPER_DASH)
			if register_as_player and (not is_on_floor() or not uses_crossing or not _has_animation(ANIM_DASH_ANTIC)):
				return false
			if is_on_floor() and _has_animation(ANIM_DASH_ANTIC) and (uses_crossing or randf() < 0.10):
				_start_dash_anticipation()
			else:
				_start_hypercut_dash()
		&"combo_dash":
			if not is_on_floor() or not _has_animation(ANIM_BOSS_COMBO_DASH) or not _has_animation(ANIM_DASH_ANTIC):
				return false
			_start_dash_anticipation(true)
		&"counterattack":
			if not _has_animation(&"counterattack"):
				if not _has_animation(ANIM_COUNTER):
					return false
				_begin_action(MoveState.STANDING_COUNTER, ANIM_COUNTER, counter_damage)
				_set_scripted_hits([{"first": 11, "last": 13, "shape": "counter"}])
				zemer_sprite.set_frame_and_progress(9, 0.0)
				return true
			_begin_action(MoveState.STANDING_COUNTER, &"counterattack", counter_damage)
			_set_scripted_hits([{"first": 1, "last": 2, "shape": "counter"}])
		&"air_wave_landing": _start_shockwave_attack(false, 1)
		&"air_wave_dive", &"large_wave_dive":
			return _start_playable_wave_dive(move_name, direction)
		&"air_cut_chase": return _start_playable_air_cut_chase()
		&"air_cut_dive":
			_depart_for_air_attack(_manual_air_arrival.bind(&"air_cut_landing", facing, direction if direction != 0.0 else facing))
		&"air_cut_landing": _start_airattack_after_landing()
		&"counter": _start_counter_wait()
		&"dodge": _start_dodge()
		&"throw_nail":
			if is_instance_valid(flying_nail):
				return false
			_start_nail_throw()
		_: return false
	return true


func _last_required_hit_frame() -> int:
	# Do not cancel a move one frame BEFORE its last damaging sprite.
	match state:
		MoveState.BASIC: return 16
		MoveState.PRIMARY_SLASH: return 2 if primary_combo_step < 0 else PRIMARY_HIT_FRAMES[primary_combo_step].y
		MoveState.LONG_COMBO: return 11
		MoveState.DASH: return 12
		MoveState.HYPERCUT: return hypercut_hit_frame
		MoveState.HYPER_DASH:
			if zemer_sprite.animation == ANIM_BOSS_COMBO_DASH:
				return 9
			return HYPER_DASH_HOLD_FRAME if _is_boss_hyper_dash() else 5
		MoveState.ESTOCADA: return estocada_hit_frame
		MoveState.AIR_KICK: return kick_hit_frame
		MoveState.NAIL_AIRATTACK: return descent_hit_frame
		MoveState.AIR_WAVE_DASH: return r_air_wave_frame7_corrected
		MoveState.THROW_NAIL: return nail_throw_frame
		MoveState.SHOCKWAVE: return _active_small_wave_release_frame()
		MoveState.LARGE_SHOCKWAVE: return _active_large_wave_release_frame()
		MoveState.SLAM: return slam_impact_frame
		MoveState.STANDING_COUNTER:
			return 2 if zemer_sprite.animation == &"counterattack" else 13
		MoveState.PARRY_COUNTER: return 12
	return -1


func _try_combo_transition() -> void:
	if _estocada_effect_pending() or rage_antic_pending or rage_landed:
		return
	if state == MoveState.PRIMARY_SLASH and primary_follow_up and combo_next_attack == &"":
		if is_on_floor() and velocity.y >= 0.0 and zemer_sprite.frame > _last_required_hit_frame():
			_end_action()
		return
	if long_combo_dive or state in [MoveState.LONG_WAVE, MoveState.LONG_COMBO, MoveState.AIR_REENTRY,
			MoveState.AERIAL, MoveState.AERIAL_RETURN_TURN, MoveState.NAIL_AIRATTACK, MoveState.AIR_CUT_CHASE, MoveState.AIR_CUT_ARRIVAL]:
		return
	if combo_next_attack == &"" or not instant_attack_chaining or state == MoveState.FREE:
		return
	if state in [MoveState.NAIL_PREPARE, MoveState.AIR_WAVE_PREPARE, MoveState.DASH_ANTIC, MoveState.PARRY_WAIT,
			MoveState.DISAPPEAR, MoveState.DISAPPEAR_SPRITE]:
		return
	# Finish scripted multi-move sequences before chaining into user input.
	if state == MoveState.AIR_KICK and kick_chain_mode != 0:
		return
	if state == MoveState.SLAM and not slam_wave_fired:
		return
	if state == MoveState.HYPERCUT and not hypercut_hit_started:
		return
	if state == MoveState.HYPER_DASH:
		return
	# The final left-click follow-up is a GROUNDED shockwavevariation.
	# Do not prematurely launch airshockwave from the end of P's jump;
	# _on_animation_finished keeps P alive until her feet touch down.
	if combo_next_attack == &"small_wave_ground" and not is_on_floor():
		return
	# I -> P is the intended continuous forward/back aerial pair: no
	# intermediate landing is required before starting the backward windup.
	var paired_air_reverse: bool = state == MoveState.JUMP_STRIKE and combo_next_attack == &"aerial_combo"
	if (aerial_waiting_for_landing and not paired_air_reverse) or airborne_hovering or airborne_impact_frame_held:
		return
	if zemer_sprite == null or zemer_sprite.sprite_frames == null:
		return
	var current_animation: StringName = zemer_sprite.animation
	if not zemer_sprite.sprite_frames.has_animation(current_animation):
		return
	var final_frame: int = maxi(0, zemer_sprite.sprite_frames.get_frame_count(current_animation) - 1)
	if zemer_sprite.frame < maxi(0, final_frame - 1):
		return
	if zemer_sprite.frame < mini(final_frame, _last_required_hit_frame()):
		return
	# At the penultimate sprite (or after the final registered hit), begin
	# the next move immediately with NO intermediate idle and NO cooldown.
	_end_action()


func _held_horizontal_direction() -> float:
	if ai_enabled:
		if not is_instance_valid(ai_target):
			return 0.0
		var dx: float = ai_target.global_position.x - global_position.x
		if state == MoveState.FREE:
			if register_as_player and not ai_target is PracticeTarget:
				if ai_clock < ai_defense_recovery:
					return 0.0
				var enemy_shape := _combat_body(ai_target)
				var spacing := 110.0 if focus < 2 else 190.0
				if enemy_shape != null and enemy_shape.shape != null:
					var bounds := enemy_shape.global_transform * enemy_shape.shape.get_rect()
					spacing = maxf(spacing, bounds.size.x * 0.5 + 65.0)
				if absf(dx) < spacing:
					return -signf(dx)
				if absf(dx) < spacing + (25.0 if focus < 2 else 100.0):
					return 0.0
			if not ai_phase_two:
				return signf(dx) if absf(dx) > 110.0 else 0.0
			if absf(dx) < 300.0:
				return -signf(dx)
			if absf(dx) < 590.0:
				return 0.0
		return signf(dx)
	var direction: float = 0.0
	if controls_enabled:
		if _binding_held(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			direction -= 1.0
		if _binding_held(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			direction += 1.0
	return direction


func _update_free_movement(delta: float) -> void:
	if boss_walk_attack_remaining > 0.0:
		velocity.x = 0.0
		return
	var direction: float = _held_horizontal_direction()
	var run_speed := _player_run_speed() if register_as_player else KNIGHT_RUN_SPEED

	if direction != 0.0:
		if not zemer_sprite.visible:
			_reveal_from_disappearance()
		if turn_in_progress:
			# If input reverses again during the turn, finish facing the latest
			# desired direction without replaying the animation repeatedly.
			turn_target_facing = signf(direction)
		elif signf(direction) != facing and is_on_floor() and _has_animation(ANIM_TURN):
			_start_turn(signf(direction))
		else:
			facing = signf(direction)
			_apply_facing()

	if turn_in_progress:
		if not ai_enabled:
			velocity.x = _with_dash_jump_carry(direction * run_speed)
		else:
			velocity.x = move_toward(velocity.x, 0.0, walk_speed * 12.0 * delta)
		return

	if not ai_enabled:
		velocity.x = _with_dash_jump_carry(direction * run_speed)
	else:
		var desired: float = direction * (walk_speed if is_on_floor() else aerial_steering)
		var acceleration: float = 10.0 if is_on_floor() else 5.0
		velocity.x = move_toward(velocity.x, desired, walk_speed * acceleration * delta)
	_play_locomotion()


func _player_run_speed() -> float:
	return PLAYER_RUN_SPEED * (FLOW_RUN_MULTIPLIER if flow_mode_enabled else 1.0)


func _with_dash_jump_carry(desired: float) -> float:
	if desired * dash_jump_carry < 0.0:
		dash_jump_carry = 0.0
	if absf(dash_jump_carry) > absf(desired):
		return dash_jump_carry
	return desired


func _start_turn(new_direction: float) -> void:
	if not _has_animation(ANIM_TURN):
		facing = new_direction
		_apply_facing()
		return
	turn_in_progress = true
	turn_flip_completed = false
	turn_target_facing = new_direction
	zemer_sprite.speed_scale = original_sprite_speed_scale * maxf(0.1, turn_animation_speed) * (FLOW_RUN_MULTIPLIER if flow_mode_enabled else 1.0)
	zemer_sprite.play(ANIM_TURN)
	zemer_sprite.set_frame_and_progress(0, 0.0)
	# Initial frames are viewed in the previous facing direction.
	_apply_facing()


func _finish_turn() -> void:
	if not turn_in_progress:
		return
	turn_in_progress = false
	turn_flip_completed = false
	facing = turn_target_facing
	zemer_sprite.speed_scale = original_sprite_speed_scale
	_apply_facing()
	_play_locomotion()


func _apply_gravity(delta: float) -> void:
	if state in [MoveState.DISAPPEAR, MoveState.MOVEMENT_DASH, MoveState.AIR_CUT_CHASE]:
		return
	if state in [MoveState.LONG_WAVE, MoveState.AIR_REENTRY]:
		return
	# An invisible X teleport must not silently fall until Ze'mer visibly
	# reappears. Air R holds perfectly still through its whole prep animation;
	# the following airshockwave dive owns its velocity until the anim ends.
	if disappear_hidden_gravity_locked or state in [MoveState.AIR_WAVE_PREPARE, MoveState.AIR_WAVE_DASH]:
		return
	# During X, keep her existing diagonal-up momentum but stop gravity
	# as soon as sprite 4 is reached; invisible Zemer stays gravity-free.
	if (state == MoveState.DISAPPEAR_SPRITE
		and zemer_sprite != null
		and zemer_sprite.animation == ANIM_DISAPPEAR
		and zemer_sprite.frame >= disappear_gravity_off_frame):
		return
	if state == MoveState.NAIL_PREPARE or state == MoveState.NAIL_AIRATTACK:
		# Both the pre-dash hover and the swept attack own their movement.
		return
	if airborne_hovering:
		# Teleport happens instantly. No falling during the attack wind-up.
		velocity.y = 0.0
		return
	if state == MoveState.AIR_KICK and kick_chain_mode == 3 and nail_kick_dash_started:
		# The nail kick follows its target, NOT gravity or the ground.
		return
	if state in PLAYER_MOVEMENT_STATES and (not ai_enabled or register_as_player):
		if base_jump_active and velocity.y < 0.0:
			var held := ai_enabled or _binding_held(KEY_SPACE)
			if not held and base_jump_time >= KNIGHT_JUMP_MIN_TIME:
				base_jump_active = false
				base_jump_braking = true
			elif base_jump_time < KNIGHT_JUMP_DRIVE_TIME - 0.0001:
				base_jump_time += delta
				velocity.y = -KNIGHT_DRIVEN_SPEED
				return
		if base_jump_braking and velocity.y < 0.0:
			velocity.y = move_toward(velocity.y, 0.0, JUMP_RELEASE_GRAVITY * delta)
			return
		if velocity.y >= 0.0:
			base_jump_active = false
			base_jump_braking = false
		velocity.y = minf(PLAYER_FALL_LIMIT, velocity.y + KNIGHT_GRAVITY * delta)
		return
	if not is_on_floor():
		var effective_gravity := normal_jump_gravity if state == MoveState.FREE else gravity
		if (state == MoveState.JUMP_STRIKE or state == MoveState.AERIAL) and aerial_strike_gravity > 0.0:
			effective_gravity = aerial_strike_gravity * 1.40
		elif _is_aerial_attack_state():
			effective_gravity *= aerial_gravity_multiplier
		# Accelerate the fall, including the downward half of the I attack.
		# Its ascent uses the same calculated arc gravity as V10.
		if velocity.y >= 0.0:
			effective_gravity *= maxf(1.0, falling_gravity_multiplier)
		var fall_limit := fall_speed_limit * 1.6
		if state == MoveState.AIR_CUT_QUICK and (airborne_diving or aerial_waiting_for_landing):
			fall_limit *= _airattack_speed_multiplier()
		velocity.y = minf(fall_limit, velocity.y + effective_gravity * delta)
	elif velocity.y > 0.0:
		velocity.y = 0.0


func _play_locomotion() -> void:
	if state != MoveState.FREE or zemer_sprite == null or turn_in_progress:
		return
	if (not is_on_floor() or velocity.y < 0.0) and _has_animation(&"jump"):
		var pose := &"jump"
		if velocity.y >= 0.0:
			if register_as_player and _has_animation(ANIM_FALLING):
				pose = ANIM_FALLING
			elif _has_animation(&"fall"):
				pose = &"fall"
		if zemer_sprite.animation != pose:
			if pose == ANIM_FALLING:
				zemer_sprite.speed_scale = original_sprite_speed_scale
			zemer_sprite.play(pose)
			_apply_facing()
		return
	var animation_name: StringName = ANIM_IDLE
	if is_on_floor() and absf(velocity.x) > 15.0:
		animation_name = ANIM_WALK
	elif not _has_animation(ANIM_IDLE):
		animation_name = ANIM_IDLE_ALT
	var playback := 1.0
	if animation_name == ANIM_WALK:
		if ai_enabled:
			playback = 1.38
		elif register_as_player:
			playback = PLAYER_WALK_PLAYBACK * (FLOW_RUN_MULTIPLIER if flow_mode_enabled else 1.0)
	zemer_sprite.speed_scale = original_sprite_speed_scale * playback
	_play_if_changed(animation_name)


func _play_if_changed(animation_name: StringName) -> void:
	if not _has_animation(animation_name):
		return
	if zemer_sprite.animation != animation_name or not zemer_sprite.is_playing():
		zemer_sprite.play(animation_name)
		_apply_facing()


func _has_animation(animation_name: StringName) -> bool:
	return zemer_sprite != null and zemer_sprite.sprite_frames != null and zemer_sprite.sprite_frames.has_animation(animation_name)


func _combat_cue(cue: StringName, pitch := 1.0) -> void:
	if combat_audio != null:
		combat_audio.play_stream(COMBAT_CUES[cue], 0.0, 0.0, pitch, AudioServer.PLAYBACK_TYPE_STREAM)


func _attack_voice(heavy := false) -> void:
	if attack_voice_attempted or combat_audio == null:
		return
	attack_voice_attempted = true
	var chance := 0.45 if heavy else 0.25
	if attack_voice_cooldown > 0.0 or attack_voice_rng.randf() >= chance:
		return
	var index := attack_voice_rng.randi_range(7, 11) if heavy else attack_voice_rng.randi_range(0, 6)
	combat_audio.play_stream(attack_voices[index], 0.0, -3.0, 1.0, AudioServer.PLAYBACK_TYPE_STREAM)
	attack_voice_cooldown = attack_voice_rng.randf_range(4.5, 6.5)


func _strike_cue() -> void:
	_attack_voice(state in [MoveState.SLAM, MoveState.HYPERCUT, MoveState.STANDING_COUNTER, MoveState.PARRY_COUNTER])
	match state:
		MoveState.ESTOCADA, MoveState.THRUST:
			_combat_cue(&"thrust")
		MoveState.AIR_KICK:
			_combat_cue(&"kick")
		MoveState.HYPERCUT, MoveState.PARRY_COUNTER, MoveState.STANDING_COUNTER:
			_combat_cue(&"heavy")
		MoveState.SLAM:
			pass # The wave release plays the ground impact.
		_:
			_combat_cue(&"slash_alt" if alternate_slash else &"slash")
			alternate_slash = not alternate_slash


func _begin_action(new_state: MoveState, animation_name: StringName, damage: int = 0, area_name: String = "", windows: Array[Vector2] = []) -> void:
	boss_walk_attack_remaining = 0.0
	boss_walk_attack = &""
	boss_windup_remaining = 0.0
	boss_windup_frame = -1
	boss_combo_dash_pending = false
	action_generation += 1
	parried_attack_targets.clear()
	parry_damage_source = null
	rage_finisher = false
	air_cut_target = null
	last_slash_damage_frame = -1
	last_slash_damage_hits = {}
	last_slash_gap = null
	action_speed_multiplier = _action_speed_for(new_state)
	if new_state not in PLAYER_MOVEMENT_STATES:
		dash_jump_carry = 0.0
	attack_guard_time = 0.0
	clash_used = false
	long_combo_dive = false
	# Attacks can interrupt turning immediately, so the turn never locks combat.
	_clear_pogo_orb()
	turn_in_progress = false
	turn_flip_completed = false
	_cancel_vanish_windup()
	# A previous 360-degree nail kick must not leave the next animation tilted.
	zemer_sprite.rotation = 0.0
	if slash_area != null:
		slash_area.rotation = 0.0
	manual_air_diving = false
	state = new_state
	if state != MoveState.PRIMARY_SLASH:
		primary_combo_step = -1
		primary_follow_up = false
	attack_voice_attempted = false
	match state:
		MoveState.MOVEMENT_DASH, MoveState.DASH:
			_combat_cue(&"dash")
		MoveState.HYPER_DASH:
			if animation_name not in [ANIM_BOSS_HYPER_DASH, ANIM_BOSS_COMBO_DASH]:
				_combat_cue(&"dash")
		MoveState.DODGE:
			_combat_cue(&"backdash")
		MoveState.DASH_ANTIC:
			if register_as_player:
				_combat_cue(&"dash_intro")
		MoveState.HYPERCUT:
			if register_as_player or starting_reentry_followup or not ai_phase_two:
				_combat_cue(&"blade")
		MoveState.LARGE_SHOCKWAVE:
			_combat_cue(&"blade")
		MoveState.PARRY_WAIT:
			_combat_cue(&"guard")
	# Restore adaptive collider if the next move is not frame-fitted.
	_sync_frame_body_collision()
	nail_ballistic_landed = false
	nail_ballistic_animation_done = false
	current_action_time = 0.0
	idle_still_time = 0.0
	_reveal_from_disappearance()
	current_damage = damage
	current_attack_windows = windows.duplicate()
	active_window = -1
	hit_this_window.clear()
	current_attack_area = attack_areas.get(area_name) as Area2D
	counter_holding = false
	counter_hold_left = 0.0
	shockwave_fired = false
	r_air_wave_fired = false
	shockwave_from_m = false
	scripted_hits.clear()
	percentage_slash_hitbox = ""
	aerial_waiting_for_landing = false
	aerial_strike_landed = false
	aerial_animation_length = 0.0
	kick_dash_started = false
	kick_dash_remaining = 0.0
	kick_chain_mode = 0
	kick_last_frame_held = false
	nail_lock_target = null
	nail_kick_hover_remaining = 0.0
	nail_kick_dash_started = false
	nail_kick_dash_elapsed = 0.0
	nail_kick_target_hit = false
	airborne_hovering = false
	airborne_diving = false
	airborne_impact_frame_held = false
	dash_burst_index = -1
	dash_burst_remaining = 0.0
	dash_burst_speed = 0.0
	aerial_strike_gravity = 0.0
	aerial_strike_delay_remaining = 0.0
	aerial_strike_launch_pending = false
	slam_wave_fired = false
	ground_slam_was_in_air = false
	airborne_appearance_grounded = false
	descent_off_ground_seen = false
	disappear_slide_active = false
	disappear_particles_fired = false
	disappear_sprite_jump_fired = false
	nail_throw_released = false
	hypercut_hit_started = false
	estocada_finished_waiting = false
	estocada_effect_started = false
	_disable_all_attack_areas()
	# Reset per-move playback so a fast airborne kick cannot speed up its
	# immediate airattack / airshockwave follow-up by accident.
	zemer_sprite.speed_scale = _attack_playback_scale()
	if _has_animation(animation_name):
		zemer_sprite.play(animation_name)
		zemer_sprite.set_frame_and_progress(0, 0.0)
		_apply_facing()
		_sync_frame_body_collision()
		var fps := maxf(1.0, zemer_sprite.sprite_frames.get_animation_speed(animation_name))
		var count := maxi(1, zemer_sprite.sprite_frames.get_frame_count(animation_name))
		current_action_limit = maxf(0.2, float(count) / fps * 1.7)
		_configure_boss_windup(animation_name)
	else:
		push_warning("Ze'mer animation not found: " + str(animation_name))
		current_action_limit = 0.24


func _start_basic_combo() -> void:
	queued_long_combo = false
	if not _has_animation(ANIM_BASIC):
		if ai_phase_two and _has_animation(PRIMARY_SLASHES[0]):
			_play_primary_slash(0)
			return
		_perform_attack_request(&"counterattack")
		return
	_begin_action(MoveState.BASIC, ANIM_BASIC, basic_damage, "bigcut")
	_set_scripted_hits([
		{"first": 2, "last": 2, "shape": "counter"},
		{"first": 7, "last": 7, "shape": "counter"},
		{"first": 16, "last": 17, "shape": "attackthendissapear"}
	])


var long_combo_dive := false
var rage_antic_pending := false
var rage_landed := false
var rage_finisher := false
var air_cut_target: Node2D
var air_cut_destination := Vector2.ZERO
var nail_outbound_focus_earned := false

var long_combo_passes_left := 0
var long_combo_crossing_start := Vector2.ZERO
var long_combo_crossing_distance := 0.0
var long_combo_vanish_distance := 0.0
var long_combo_vanish_velocity := 0.0
var long_combo_crossing_direction := 1.0
var long_combo_crossing_finished := false
var long_combo_direction_locked := false
var player_long_combo_active := false
var long_combo_jump_queued := false


func _start_long_combo() -> bool:
	if not _has_animation(ANIM_AIR_DESCENT) or not _has_animation(ANIM_SHOCKWAVE) or not _has_animation(ANIM_QUICK_AIRATTACK) or not _has_animation(ANIM_LONG_COMBO):
		return false
	if zemer_sprite.sprite_frames.get_frame_count(ANIM_LONG_COMBO) < 12 or not slash_hitboxes.has("attackcombo"):
		return false
	long_combo_crossing_direction = facing
	long_combo_passes_left = long_combo_crossings if long_combo_dash_enabled else 1
	if register_as_player:
		if not _has_animation(ANIM_DASH_ANTIC):
			return false
		_start_dash_anticipation()
		player_long_combo_active = true
		long_combo_jump_queued = false
		rage_antic_pending = true
		rage_landed = false
	else:
		_depart_for_air_attack(_arrive_for_long_combo_wave)
	return true


func _arrive_for_playable_rage_dive() -> void:
	_lift_for_long_combo(long_combo_dive_height)
	var target := _find_long_combo_air_target()
	var offset_x := facing * 140.0
	if is_instance_valid(target):
		offset_x = clampf(target.global_position.x - global_position.x - facing * 68.0, -360.0, 360.0)
	var travel := signf(offset_x)
	_arrive_for_reentry(&"rage_landing", ANIM_AIR_DESCENT, global_position, global_position.x + offset_x, travel if travel != 0 else facing)
	zemer_sprite.speed_scale *= 1.35
	manual_air_diving = true


func _arrive_for_long_combo_wave() -> void:
	_lift_for_long_combo(long_combo_opening_height)
	_begin_action(MoveState.LONG_WAVE, ANIM_AIR_DESCENT)
	velocity = Vector2.ZERO


func _start_long_combo_wave() -> void:
	if register_as_player and rage_landed:
		var target := _find_long_combo_air_target()
		if is_instance_valid(target):
			var toward := signf(target.global_position.x - global_position.x)
			if not is_zero_approx(toward):
				facing = toward
	_begin_action(MoveState.LONG_WAVE, ANIM_SHOCKWAVE, long_combo_damage)
	var hit_frame := mini(r_air_wave_frame7_corrected, zemer_sprite.sprite_frames.get_frame_count(ANIM_SHOCKWAVE) - 1)
	_set_scripted_hits([{"first": hit_frame, "last": hit_frame, "shape": "attackcombo"}])
	velocity = Vector2.ZERO


func _lift_for_long_combo(height: float) -> void:
	var takeoff := Vector2.UP * maxf(0.0, height)
	var obstruction := move_and_collide(takeoff, true)
	if obstruction != null:
		takeoff = obstruction.get_travel()
	global_position += takeoff


func _find_long_combo_air_target() -> Node2D:
	if ai_enabled and is_instance_valid(ai_target) and not (ai_target is PracticeTarget) and ai_target.get("dead") != true:
		return ai_target
	var nearest: Node2D = null
	var distance_sq: float = INF
	var seen: Dictionary = {}
	for group_name: StringName in [&"enemy", &"boss", &"knight"]:
		for candidate: Node in get_tree().get_nodes_in_group(group_name):
			var actor: Node2D = _resolve_enemy(candidate)
			if actor == null or actor == self or actor is PracticeTarget or actor.get("dead") == true:
				continue
			if seen.has(actor.get_instance_id()):
				continue
			seen[actor.get_instance_id()] = true
			var distance: float = global_position.distance_squared_to(actor.global_position)
			if distance < distance_sq:
				nearest = actor
				distance_sq = distance
	return nearest


func _arrive_for_long_combo_dive() -> void:
	_lift_for_long_combo(long_combo_dive_height)
	var target := _find_long_combo_air_target()
	var offset_x := facing * 140.0
	if is_instance_valid(target):
		offset_x = clampf(target.global_position.x - global_position.x, -360.0, 360.0)
	var approach := signf(offset_x) if not is_zero_approx(offset_x) else facing
	_arrive_for_reentry(&"long_combo_landing", ANIM_AIR_DESCENT, global_position, global_position.x + offset_x, approach)


func _arrive_for_long_combo_crossing(first_pass: bool) -> void:
	if first_pass and long_combo_dash_enabled:
		var retreat := Vector2(-long_combo_crossing_direction * hyper_dash_pass_distance * 0.5, 0.0)
		var obstruction := move_and_collide(retreat, true)
		if obstruction != null:
			retreat = obstruction.get_travel()
		var landing_transform := global_transform
		landing_transform.origin += retreat
		if test_move(landing_transform, Vector2.DOWN * 12.0):
			global_position = landing_transform.origin
		_lift_for_long_combo(long_combo_crossing_entry_height)
	elif not first_pass:
		var direction := _held_horizontal_direction()
		if register_as_player:
			var next_direction := direction if direction != 0.0 else -long_combo_crossing_direction
			if _long_combo_clear_distance(next_direction) < 210.0:
				next_direction = -next_direction
			long_combo_crossing_direction = next_direction
		elif direction != 0.0:
			long_combo_crossing_direction = direction
		facing = long_combo_crossing_direction
		_apply_facing()
		if register_as_player:
			var travel := Vector2(facing * 58.0, 0.0)
			var obstruction := move_and_collide(travel, true)
			if obstruction != null:
				travel = obstruction.get_travel()
			global_position += travel
		_reveal_from_disappearance(0.08)

	long_combo_crossing_start = global_position
	long_combo_crossing_distance = hyper_dash_pass_distance
	long_combo_vanish_distance = 0.0
	long_combo_crossing_finished = not long_combo_dash_enabled
	long_combo_direction_locked = false
	facing = long_combo_crossing_direction
	var damage := 55 if register_as_player else long_combo_damage
	_begin_action(MoveState.LONG_COMBO, ANIM_LONG_COMBO, damage)
	var hits: Array[Dictionary] = []
	for frame_index in [5, 7, 8, 10, 11]:
		var hitbox := "combolongdmg%d" % frame_index
		if not slash_hitboxes.has(hitbox):
			hitbox = "attackcombo"
		hits.append({"first": frame_index, "last": frame_index, "shape": hitbox})
	_set_scripted_hits(hits)
	if register_as_player and not first_pass:
		zemer_sprite.set_frame_and_progress(5, 0.0)
		velocity.x = long_combo_crossing_direction * _long_combo_crossing_speed()
	else:
		velocity = Vector2.ZERO


func _long_combo_crossing_speed() -> float:
	if not register_as_player:
		return long_combo_dash_speed
	return long_combo_dash_speed * 2.0 * (1.18 if rage_landed else 1.0)


func _long_combo_clear_distance(direction: float) -> float:
	var travel := Vector2(direction * hyper_dash_pass_distance, 0.0)
	var obstruction := move_and_collide(travel, true)
	return absf(obstruction.get_travel().x) if obstruction != null else absf(travel.x)


func _update_long_combo_crossing(delta: float) -> void:
	velocity.x = 0.0
	if long_combo_crossing_finished:
		return
	var speed := _long_combo_crossing_speed()
	if not long_combo_direction_locked:
		if register_as_player:
			var held := _held_horizontal_direction()
			if not is_zero_approx(held) and held != long_combo_crossing_direction and (long_combo_passes_left == long_combo_crossings or _long_combo_clear_distance(held) >= 210.0):
				long_combo_crossing_direction = held
				facing = held
				_apply_facing()
		if zemer_sprite.frame < 5:
			return
		long_combo_direction_locked = true
		if register_as_player:
			long_combo_crossing_distance = _long_combo_clear_distance(long_combo_crossing_direction)
			if long_combo_passes_left > 1:
				long_combo_vanish_distance = minf(speed * LONG_COMBO_DASH_VANISH_TIME / LONG_COMBO_DASH_VANISH_RATE, long_combo_crossing_distance * 0.40)
			var frames := zemer_sprite.sprite_frames
			var strike_units := 0.0
			for frame_index in range(5, 11):
				strike_units += frames.get_frame_duration(ANIM_LONG_COMBO, frame_index)
			var visible_distance := long_combo_crossing_distance - long_combo_vanish_distance
			var travel_time := maxf(0.035, visible_distance / maxf(speed, 1.0))
			var base_fps := frames.get_animation_speed(ANIM_LONG_COMBO)
			zemer_sprite.speed_scale = maxf(zemer_sprite.speed_scale, strike_units / (base_fps * travel_time))
	if zemer_sprite.frame >= 11:
		if zemer_sprite.frame > 11:
			zemer_sprite.set_frame_and_progress(11, 1.0)
		zemer_sprite.pause()
	var distance_left := maxf(0.0, long_combo_crossing_distance - absf(global_position.x - long_combo_crossing_start.x))
	velocity.x = long_combo_crossing_direction * minf(speed, distance_left / maxf(delta, 0.0001))


func _finish_long_combo_crossing_if_ready() -> void:
	if long_combo_crossing_finished or zemer_sprite.frame < 5:
		return
	var repeating := long_combo_passes_left > 1
	var vanish_lead_distance := maxf(0.5, long_combo_vanish_distance)
	if repeating and not register_as_player:
		vanish_lead_distance = minf(hyper_dash_pass_distance * 0.1, long_combo_dash_speed * 0.045)
	var traveled := absf(global_position.x - long_combo_crossing_start.x)
	var reached_end := traveled >= long_combo_crossing_distance - vanish_lead_distance
	if not reached_end and not is_on_wall():
		return
	if zemer_sprite.frame < 11:
		velocity.x = 0.0
		return
	long_combo_crossing_finished = true
	if repeating:
		long_combo_passes_left -= 1
		if register_as_player:
			var fade_seconds := LONG_COMBO_DASH_VANISH_TIME / LONG_COMBO_DASH_VANISH_RATE
			var remaining := maxf(0.0, long_combo_crossing_distance - traveled)
			var speed := minf(_long_combo_crossing_speed(), remaining / fade_seconds)
			_spawn_vanish_fog(false, fade_seconds)
			_start_disappear(true, LONG_COMBO_DASH_VANISH_RATE)
			after_departure = _arrive_for_long_combo_crossing.bind(false)
			long_combo_vanish_velocity = long_combo_crossing_direction * speed
			velocity = Vector2(long_combo_vanish_velocity, 0.0)
		else:
			_depart_for_air_attack(_arrive_for_long_combo_crossing.bind(false), 1.8)
	else:
		velocity.x = 0.0
		zemer_sprite.play(ANIM_LONG_COMBO)


func _start_dash_anticipation(combo_crossing := false) -> void:
	_begin_action(MoveState.DASH_ANTIC, ANIM_DASH_ANTIC)
	boss_combo_dash_pending = combo_crossing
	velocity.x = 0.0


func _start_dash_attack() -> void:
	# The newly edited dashingattacks has only TWO damaging sprites.
	# Estocada is a separate O move; shockwavebig is the next combo stage.
	_begin_action(MoveState.DASH, ANIM_DASH, dash_damage, "bigcut")
	var hitbox := "attackthendissapear" if not register_as_player and slash_hitboxes.has("attackthendissapear") else "counter"
	_set_scripted_hits([
		{"first": 4, "last": 4, "shape": hitbox},
		{"first": 12, "last": 12, "shape": hitbox}
	])
	dash_burst_index = -1
	dash_burst_remaining = 0.0

func _start_hypercut_dash(combo_crossing := false) -> void:
	combo_crossing = combo_crossing and _has_animation(ANIM_BOSS_COMBO_DASH)
	var boss_crossing := _has_animation(ANIM_BOSS_HYPER_DASH)
	var animation := ANIM_BOSS_HYPER_DASH if boss_crossing else ANIM_THRUST
	if combo_crossing:
		animation = ANIM_BOSS_COMBO_DASH
	if not _has_animation(animation):
		return
	_begin_action(MoveState.HYPER_DASH, animation, 80 if register_as_player else hyper_dash_damage)
	var first_hit := HYPER_DASH_HOLD_FRAME if boss_crossing else 5
	var last_hit := first_hit if boss_crossing else zemer_sprite.sprite_frames.get_frame_count(animation) - 1
	if combo_crossing:
		var hitbox := "attackthendissapear" if not register_as_player and slash_hitboxes.has("attackthendissapear") else "attackcombo"
		_set_scripted_hits([
			{"first": 4, "last": 5, "shape": hitbox},
			{"first": 7, "last": 8, "shape": hitbox},
			{"first": 9, "last": 9, "shape": hitbox},
		])
	else:
		_set_scripted_hits([{"first": first_hit, "last": last_hit, "shape": "attackthendissapear"}])
	hyper_dash_pass_index = 0
	hyper_dash_pause_left = 0.0
	hyper_dash_direction = facing
	hyper_dash_pass_start_x = global_position.x
	boss_hyper_dash_started = false
	boss_hyper_dash_finishing = combo_crossing
	if boss_crossing and not combo_crossing:
		zemer_sprite.set_frame_and_progress(HYPER_DASH_LAUNCH_FRAME, 0.0)
	_apply_facing()


func _is_boss_hyper_dash() -> bool:
	return state == MoveState.HYPER_DASH and zemer_sprite.animation in [ANIM_BOSS_HYPER_DASH, ANIM_BOSS_COMBO_DASH]


func _update_boss_hyper_dash(delta: float) -> void:
	velocity.x = 0.0
	var top_speed := hyper_dash_speed * maxf(1.0, hyper_dash_speed_multiplier_corrected)
	if register_as_player:
		top_speed *= PLAYER_CROSSING_SPEED_MULTIPLIER
	if not boss_hyper_dash_started:
		var distance := hyper_dash_pass_distance
		var search_distance := distance if register_as_player else maxf(distance, 2000.0)
		var edge := move_and_collide(Vector2(hyper_dash_direction * search_distance, 0.0), true)
		if edge != null and absf(edge.get_normal().x) > 0.5:
			distance = maxf(0.0, edge.get_travel().x * hyper_dash_direction)
		boss_hyper_dash_end_x = global_position.x + hyper_dash_direction * distance
		boss_hyper_dash_braking_distance = minf(distance * 0.46, top_speed * 0.17)
		boss_hyper_dash_started = true
		_combat_cue(&"dash")
	elif is_on_wall() and get_wall_normal().x * hyper_dash_direction < -0.5:
		boss_hyper_dash_end_x = global_position.x

	var remaining := maxf(0.0, (boss_hyper_dash_end_x - global_position.x) * hyper_dash_direction)
	if not boss_hyper_dash_finishing and remaining <= boss_hyper_dash_braking_distance + 0.5:
		boss_hyper_dash_finishing = true
		if not zemer_sprite.is_playing():
			zemer_sprite.play()
			zemer_sprite.set_frame_and_progress(HYPER_DASH_HOLD_FRAME, 1.0)
	if remaining <= 0.5:
		if boss_hyper_dash_finishing and not zemer_sprite.is_playing():
			_end_action()
		return
	var speed := top_speed
	if zemer_sprite.animation == ANIM_BOSS_COMBO_DASH:
		var distance := absf(boss_hyper_dash_end_x - hyper_dash_pass_start_x)
		speed = minf(speed, distance / 0.62) * BOSS_COMBO_DASH_SPEED_MULTIPLIER
		zemer_sprite.speed_scale = _attack_playback_scale() * BOSS_COMBO_DASH_SPEED_MULTIPLIER
	if boss_hyper_dash_finishing:
		speed *= sqrt(clampf(remaining / maxf(1.0, boss_hyper_dash_braking_distance), 0.01, 1.0))
	velocity.x = hyper_dash_direction * minf(speed, remaining / maxf(delta, 0.0001))


func _start_movement_dash(direction_override := 0.0) -> bool:
	if dead or not controls_enabled or manual_vanish_wait:
		return false
	var from_released_wave := state == MoveState.SHOCKWAVE and quick_ground_wave and shockwave_fired
	if state not in PLAYER_MOVEMENT_STATES and not from_released_wave:
		return false
	var airborne := not is_on_floor() or velocity.y < 0.0
	if dash_cooldown_time > 0.0 or (airborne and air_dash_used):
		return false
	if not _has_animation(ANIM_MOVEMENT_DASH):
		return false

	_cancel_click_attack()
	combo_next_attack = &""
	queued_long_combo = false
	dash_vanish_buffered = false
	dash_jump_buffered = false
	var direction := direction_override if not is_zero_approx(direction_override) else _held_horizontal_direction()
	if not is_zero_approx(direction):
		facing = signf(direction)
	_begin_action(MoveState.MOVEMENT_DASH, ANIM_MOVEMENT_DASH)
	var clip_seconds := _current_animation_duration()
	var playing := register_as_player and not ai_enabled
	var intensity := _low_health_bonus_percent() / 55.0 if playing else 0.0
	movement_dash_active_speed = movement_dash_speed * movement_dash_speed_multiplier
	if playing:
		var speed_bonus := FLOW_DASH_MULTIPLIER if flow_mode_enabled else 1.0 + MAX_LOW_HEALTH_DASH_SPEED_BONUS * intensity
		movement_dash_active_speed *= PLAYER_DASH_SPEED_MULTIPLIER * speed_bonus
	movement_dash_remaining = maxf(0.01, movement_dash_duration * (1.0 + MAX_LOW_HEALTH_DASH_DURATION_BONUS * intensity))
	zemer_sprite.speed_scale *= clip_seconds / movement_dash_remaining
	dash_cooldown_time = movement_dash_cooldown * (0.65 if flow_mode_enabled else 1.0)
	air_dash_used = true
	velocity = Vector2(facing * movement_dash_active_speed, 0.0)
	return true


func _arrive_for_kick(wave: bool) -> void:
	if wave:
		_arrive_for_wave_above_self(&"kick_wave", chained_kick_appearance_height)
		return
	global_position.y -= maxf(0.0, chained_kick_appearance_height)
	_start_air_kick(false, true)


func _start_air_kick(guaranteed_followup: bool = false, chain_into_airattack: bool = false, from_nail: bool = false) -> void:
	# U remains the ordinary aerial kick. M and B are chained variants that
	# appear instantly up high, play their kick art, then branch at frame 7.
	_begin_action(MoveState.AIR_KICK, ANIM_AIR_KICK, aerial_damage, "aerialcut")
	_set_scripted_hits([{"first": kick_hit_frame, "last": kick_hit_frame, "shape": "airkick"}])
	if from_nail:
		kick_chain_mode = 3
	elif chain_into_airattack:
		kick_chain_mode = 2
	elif guaranteed_followup:
		kick_chain_mode = 1
	airkick_shockwave_pending = kick_chain_mode == 1 or (kick_chain_mode == 0 and randf() < clampf(airkick_auto_shockwave_chance, 0.0, 1.0))
	if kick_chain_mode != 0:
		# M/B teleport high above the ground. Nail retrieval already teleported
		# her to the nail, so do not teleport an extra 250 pixels for mode 3.
		zemer_sprite.speed_scale = _attack_playback_scale()
		airborne_hovering = true
		airborne_diving = false
		velocity = Vector2.ZERO
		current_action_limit = maxf(current_action_limit, _current_animation_duration() + 1.5)
	else:
		velocity.y = jump_velocity if is_on_floor() else minf(velocity.y, jump_velocity * 0.65)
		velocity.x = facing * walk_speed * 0.25

func _start_aerial_strike() -> void:
	var animation_name: StringName = ANIM_JUMP_STRIKE if _has_animation(ANIM_JUMP_STRIKE) else ANIM_AERIAL
	_begin_action(MoveState.JUMP_STRIKE, animation_name, aerial_damage, "", [Vector2(0.44, 0.77)])
	_start_timed_aerial_attack()


func _start_aerial_combo() -> void:
	if not ai_enabled:
		var opposite := -facing
		if _has_animation(ANIM_TURN):
			_begin_action(MoveState.AERIAL_TURN, ANIM_TURN)
			_start_turn(opposite)
			velocity.x = 0.0
			return
		facing = opposite
	elif not register_as_player and is_instance_valid(ai_target):
		var toward_target := signf(ai_target.global_position.x - global_position.x)
		if not is_zero_approx(toward_target):
			facing = toward_target
	_launch_aerial_combo_animation()


func _launch_aerial_combo_animation() -> void:
	# The two-hit aerial winds up in place before launching.
	var damage := playable_retreating_aerial_damage if register_as_player else aerial_damage
	_begin_action(MoveState.AERIAL, ANIM_AERIAL, damage, "", [Vector2(0.34, 0.76)])
	_start_timed_aerial_attack()


func _start_timed_aerial_attack() -> void:
	# The launch frame starts the leap after the windup plays in place.
	zemer_sprite.speed_scale = _attack_playback_scale()
	percentage_slash_hitbox = aerial_slash_hitbox_name.to_lower()
	if not slash_hitboxes.has(percentage_slash_hitbox):
		push_warning("Ze'mer: missing dedicated aerial slash hitbox zemerslashes/" + aerial_slash_hitbox_name)
	aerial_strike_delay_remaining = 0.0
	aerial_strike_launch_pending = true
	velocity.x = 0.0
	if is_on_floor():
		velocity.y = 0.0


func _try_launch_aerial_on_sprite_frame() -> void:
	if not aerial_strike_launch_pending or state not in [MoveState.JUMP_STRIKE, MoveState.AERIAL]:
		return
	if zemer_sprite == null or zemer_sprite.sprite_frames == null:
		return
	var anim: StringName = zemer_sprite.animation
	if anim != ANIM_JUMP_STRIKE and anim != ANIM_AERIAL:
		return
	var frame_count: int = zemer_sprite.sprite_frames.get_frame_count(anim)
	var launch_frame: int = mini(AERIAL_LAUNCH_FRAME if state == MoveState.AERIAL else 3, maxi(0, frame_count - 1))
	if zemer_sprite.frame < launch_frame:
		return
	aerial_strike_launch_pending = false
	_launch_diagonal_aerial_attack()


func _aerial_reference_flight_time() -> float:
	# Use the source clip to set the arc independently of playback changes.
	var reference_animation: StringName = ANIM_JUMP_STRIKE if _has_animation(ANIM_JUMP_STRIKE) else ANIM_AERIAL
	if not _has_animation(reference_animation):
		return maxf(aerial_strike_min_flight_time, 0.3)
	var frames: SpriteFrames = zemer_sprite.sprite_frames
	var frame_count: int = maxi(1, frames.get_frame_count(reference_animation))
	var total_duration: float = 0.0
	for frame_index: int in range(frame_count):
		total_duration += frames.get_frame_duration(reference_animation, frame_index)
	var fps: float = maxf(1.0, frames.get_animation_speed(reference_animation) * original_sprite_speed_scale)
	return maxf(aerial_strike_min_flight_time, maxf(0.15, total_duration / fps))


func _launch_diagonal_aerial_attack() -> void:
	var flight_time: float = _aerial_reference_flight_time()
	aerial_animation_length = flight_time
	var height: float = maxf(1.0, aerial_strike_arc_height)
	aerial_strike_gravity = 8.0 * height / (flight_time * flight_time)
	velocity.y = -4.0 * height / flight_time
	velocity.x = _aerial_travel_direction() * aerial_strike_forward_speed


func _aerial_travel_direction() -> float:
	# Only the playable two-hit aerial is a retreating move.
	return -facing if register_as_player and state == MoveState.AERIAL else facing


func _add_boss_dash_clip(frames: SpriteFrames, source: StringName, clip: StringName, start: int, end: int) -> void:
	if not frames.has_animation(source) or frames.get_frame_count(source) < end:
		return
	frames.add_animation(clip)
	frames.set_animation_speed(clip, frames.get_animation_speed(source))
	for index in range(start, end):
		frames.add_frame(clip, frames.get_frame_texture(source, index), frames.get_frame_duration(source, index))


func _set_nail_throw_windup(frames: SpriteFrames) -> void:
	if not frames.has_animation(ANIM_THROW_NAIL):
		return
	var release := mini(nail_throw_frame, frames.get_frame_count(ANIM_THROW_NAIL) - 1)
	if release <= 0:
		return
	var anticipation := release - 1
	# ZThrow1 holds the picture before release for the initial wait and five flashes.
	var extra_seconds := 0.12 if register_as_player else 0.36
	var duration := frames.get_frame_duration(ANIM_THROW_NAIL, anticipation) + extra_seconds * frames.get_animation_speed(ANIM_THROW_NAIL)
	frames.set_frame(ANIM_THROW_NAIL, anticipation, frames.get_frame_texture(ANIM_THROW_NAIL, anticipation), duration)


func _set_boss_aerial_windup(frames: SpriteFrames) -> void:
	if not frames.has_animation(ANIM_AERIAL):
		return
	# The source leaps at frame 8 at 12 FPS. Our cut uses an earlier launch drawing.
	var startup_frames := mini(AERIAL_LAUNCH_FRAME, frames.get_frame_count(ANIM_AERIAL) - 1)
	if startup_frames <= 0:
		return
	var weight := (8.0 / 12.0) * frames.get_animation_speed(ANIM_AERIAL) / float(startup_frames)
	for index in startup_frames:
		frames.set_frame(ANIM_AERIAL, index, frames.get_frame_texture(ANIM_AERIAL, index), weight)


func _configure_boss_windup(clip: StringName) -> void:
	if register_as_player or not ai_enabled:
		return
	if clip == ANIM_ESTOCADA:
		boss_windup_frame = 1
		boss_windup_seconds = 0.40
	elif starting_reentry_followup:
		return
	# ZAtt1Intro holds its second picture. The basic slash uses a shorter edit.
	elif clip == ANIM_DASH or clip == ANIM_BASIC or clip == PRIMARY_SLASHES[0]:
		boss_windup_frame = 0 if clip == PRIMARY_SLASHES[0] else 1
		boss_windup_seconds = 0.40
	elif clip == ANIM_HYPERCUT and ai_phase_two:
		boss_windup_frame = 4
		boss_windup_seconds = 0.30
	elif clip == ANIM_SHOCKWAVE_GROUND:
		boss_windup_frame = 0
		boss_windup_seconds = 0.40
	elif clip == ANIM_AERIAL and not ai_phase_two:
		boss_windup_frame = 3
		boss_windup_seconds = 0.25
	elif clip == ANIM_AIR_DESCENT and state == MoveState.NAIL_PREPARE and ai_phase_two:
		boss_windup_frame = 4
		boss_windup_seconds = 0.20
	_try_hold_boss_windup()


func _try_hold_boss_windup() -> bool:
	if boss_windup_frame < 0 or zemer_sprite.frame < boss_windup_frame:
		return false
	boss_windup_frame = -1
	boss_windup_remaining = boss_windup_seconds
	zemer_sprite.pause()
	if state == MoveState.HYPERCUT:
		_combat_cue(&"blade")
		_flash_hypercut_windup()
	return true


func _flash_hypercut_windup() -> void:
	var generation := action_generation
	var flash := func() -> void:
		if not dead and action_generation == generation and boss_windup_remaining > 0.0:
			_spawn_vanish_ghost(self, 0.09, 0.78)
	flash.call()
	var pulses := create_tween()
	pulses.tween_interval(0.10)
	pulses.tween_callback(flash)
	pulses.tween_interval(0.10)
	pulses.tween_callback(flash)


func _current_animation_duration() -> float:
	if zemer_sprite == null or zemer_sprite.sprite_frames == null:
		return 0.75
	var frames: SpriteFrames = zemer_sprite.sprite_frames
	var animation_name: StringName = zemer_sprite.animation
	if not frames.has_animation(animation_name):
		return 0.75
	var count: int = maxi(1, frames.get_frame_count(animation_name))
	var duration_sum: float = 0.0
	for frame_index: int in range(count):
		duration_sum += frames.get_frame_duration(animation_name, frame_index)
	var fps: float = maxf(1.0, frames.get_animation_speed(animation_name) * zemer_sprite.speed_scale)
	return maxf(0.15, duration_sum / fps)


func _is_aerial_attack_state() -> bool:
	return state == MoveState.AIR_KICK or state == MoveState.AERIAL or state == MoveState.JUMP_STRIKE


func _start_thrust() -> void:
	var animation_name: StringName = ANIM_THRUST if _has_animation(ANIM_THRUST) else ANIM_BASIC
	_begin_action(MoveState.THRUST, animation_name, dash_damage, "estocada", [Vector2(0.35, 0.77)])
	# T is stationary: no preparatory drift and no attack slide.
	velocity.x = 0.0


func _start_estocada() -> void:
	if not _has_animation(ANIM_ESTOCADA):
		push_warning("Ze'mer O: missing 'estocada' SpriteFrames animation")
		return
	if not attack_areas.has("estocada"):
		push_warning("Ze'mer O: missing estocada Area2D and its hitbox")
		return
	var last_frame: int = maxi(0, zemer_sprite.sprite_frames.get_frame_count(ANIM_ESTOCADA) - 1)
	var impact: int = mini(maxi(0, estocada_hit_frame), last_frame)
	var damage := playable_estocada_damage if register_as_player else estocada_damage
	_begin_action(MoveState.ESTOCADA, ANIM_ESTOCADA, damage, "estocada")
	_set_scripted_hits([{"first": impact, "last": impact, "shape": "estocada"}])
	velocity.x = 0.0


func _begin_slam_camera_shake() -> void:
	if slam_camera_shake_enabled:
		shake_camera(slam_camera_shake_strength, slam_camera_shake_duration)


func shake_camera(strength: float, duration: float) -> void:
	if zemer_camera == null or strength <= 0.0 or duration <= 0.0:
		return
	if camera_shake_remaining <= 0.0:
		camera_rest_offset = zemer_camera.offset
	var current_strength := 0.0
	if camera_shake_duration > 0.0:
		current_strength = camera_shake_strength * camera_shake_remaining / camera_shake_duration
	camera_shake_strength = maxf(strength, current_strength)
	camera_shake_remaining = maxf(duration, camera_shake_remaining)
	camera_shake_duration = camera_shake_remaining


func _update_camera_shake(delta: float) -> void:
	if zemer_camera == null or camera_shake_remaining <= 0.0:
		return
	var radius := camera_shake_strength * camera_shake_remaining / camera_shake_duration
	zemer_camera.offset = camera_rest_offset + Vector2(
		randf_range(-radius, radius), randf_range(-radius * 0.65, radius * 0.65)
	)
	camera_shake_remaining = maxf(0.0, camera_shake_remaining - delta)
	if camera_shake_remaining <= 0.0:
		zemer_camera.offset = camera_rest_offset


func _arrive_for_rage_finisher() -> void:
	_lift_for_long_combo(reentry_height)
	var clip := ANIM_STAB if _has_animation(ANIM_STAB) else ANIM_SLAM
	_begin_action(MoveState.SLAM, clip)
	rage_finisher = true
	ground_slam_was_in_air = true
	airborne_hovering = true
	velocity = Vector2.ZERO


func _update_rage_finisher_movement() -> void:
	if zemer_sprite.frame < 4:
		velocity = Vector2.ZERO
		return
	if airborne_hovering:
		airborne_hovering = false
		zemer_sprite.set_frame_and_progress(4, 0.0)
		zemer_sprite.pause()
	velocity = Vector2.ZERO if slam_wave_fired else Vector2.DOWN * 2850.0


func _start_ground_slam() -> void:
	# Ground stab is the primary E animation; old slam is only a fallback.
	var animation_name: StringName = ANIM_STAB if _has_animation(ANIM_STAB) else ANIM_SLAM
	_begin_action(MoveState.SLAM, animation_name)
	ground_slam_was_in_air = not is_on_floor()
	if ground_slam_was_in_air:
		velocity.y = maxf(velocity.y, 1450.0)


func _start_hypercut() -> void:
	if not _has_animation(ANIM_HYPERCUT):
		push_warning("Ze'mer: missing 'hypercut' SpriteFrames animation")
		return
	var area: Area2D = attack_areas.get("hypercut") as Area2D
	if area == null:
		push_warning("Ze'mer: missing hypercut Area2D, check its node name")
		return
	var count: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_HYPERCUT)
	if count <= 0:
		push_warning("Ze'mer: 'hypercut' has no frames")
		return
	var hit_frame: int = mini(maxi(0, hypercut_hit_frame), count - 1)
	if hit_frame != hypercut_hit_frame:
		push_warning("Ze'mer: hypercut has %d frames, so sprite %d is not available; using final frame %d" % [count, hypercut_hit_frame, hit_frame])
	var damage := playable_hypercut_damage if register_as_player else hypercut_damage
	_begin_action(MoveState.HYPERCUT, ANIM_HYPERCUT, damage, "hypercut")
	# Only the real hypercut Area2D. No bigcut, parry, or other slash shapes.
	_set_scripted_hits([{"first": hit_frame, "last": hit_frame, "shape": "hypercut"}])
	hypercut_hit_started = false
	velocity.x = 0.0


class NailAimCue extends Node2D:
	var source: AnimatedSprite2D
	var release_frame: int
	var angles: Array[float] = []
	var frame_durations: PackedFloat32Array
	var total_duration := 0.0

	func _ready() -> void:
		for frame in release_frame:
			var duration := source.sprite_frames.get_frame_duration(&"throwingnail", frame)
			frame_durations.append(duration)
			total_duration += duration
		var tilt := deg_to_rad(randf_range(-12.0, 12.0))
		var slope := deg_to_rad(randf_range(30.0, 75.0))
		var third_axis := tilt + deg_to_rad(randf_range(-14.0, 14.0))
		if randf() < 0.5:
			third_axis += PI * 0.5
		if randf() < 0.5:
			slope = -slope
		angles.assign([tilt - slope, tilt + slope, third_axis])

	func _process(_delta: float) -> void:
		if not is_instance_valid(source) or source.animation != &"throwingnail" or source.frame >= release_frame:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(source) or source.animation != &"throwingnail" or source.frame >= release_frame:
			return
		var elapsed := source.frame_progress * frame_durations[source.frame]
		for frame in source.frame:
			elapsed += frame_durations[frame]
		var progress := elapsed / total_duration
		var sequence := clampf(progress, 0.0, 0.99999) * angles.size()
		var index := int(sequence)
		var age := sequence - index
		# Give each slash its own time slot, with a clear gap before the next.
		if age < 0.86:
			var screen_transform := get_global_transform_with_canvas()
			var axis := Vector2.from_angle(angles[index])
			var normal := axis.orthogonal()
			var extension := lerpf(0.35, 1.0, smoothstep(0.0, 0.24, age))
			var opacity := 1.0 - smoothstep(0.44, 0.86, age)
			var tip := axis * (get_viewport_rect().size.x * 0.43 * extension / screen_transform.basis_xform(axis).length())
			var half_width := normal * (1.25 / screen_transform.basis_xform(normal).length())
			draw_colored_polygon(
				PackedVector2Array([-tip, half_width, tip, -half_width]),
				Color(0.86, 0.94, 1.0, opacity)
			)
		draw_arc(Vector2.ZERO, lerpf(13.0, 5.0, progress), 0.0, TAU, 32, Color(1, 1, 1, 0.8), 1.6, true)


func _start_nail_throw() -> void:
	if not is_instance_valid(nail_template):
		push_warning("Ze'mer Q: add the 'nail' Area2D with Sprite2D and CollisionShape2D")
		return
	if not _has_animation(ANIM_THROW_NAIL):
		push_warning("Ze'mer Q: missing 'throwingnail' animation in Zemer SpriteFrames")
		return
	if is_instance_valid(flying_nail):
		_recall_nail()
		return
	# Capture the target when Q is pressed, not 3 frames later.
	nail_throw_aim_position = ai_target.global_position if ai_enabled and is_instance_valid(ai_target) else get_global_mouse_position()
	if ai_enabled and ai_nail_plan == 0:
		nail_throw_aim_position.y = maxf(global_position.y, nail_throw_aim_position.y) + 160.0
	var mouse_delta: Vector2 = nail_throw_aim_position - global_position
	if absf(mouse_delta.x) > 12.0:
		facing = signf(mouse_delta.x)
	_begin_action(MoveState.THROW_NAIL, ANIM_THROW_NAIL)
	current_action_limit = maxf(current_action_limit, _current_animation_duration())
	velocity.x = 0.0
	nail_throw_released = false
	var count: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_THROW_NAIL)
	if count > 1 and nail_throw_frame > 0:
		var cue := NailAimCue.new()
		cue.source = zemer_sprite
		cue.release_frame = mini(count - 1, nail_throw_frame)
		add_child(cue)
		cue.top_level = true
		cue.global_transform = Transform2D(0.0, nail_throw_aim_position)
		cue.z_as_relative = false
		cue.z_index = 26
	if count <= nail_throw_frame:
		push_warning("Ze'mer Q: throwingnail has %d frames, frame %d is unavailable; throwing on last frame." % [count, nail_throw_frame])


func _release_nail() -> void:
	if nail_throw_released or not is_instance_valid(nail_template):
		return
	nail_throw_released = true
	zemer_sprite.speed_scale = _attack_playback_scale()
	if is_instance_valid(flying_nail):
		return
	var projectile: Area2D = nail_template.duplicate() as Area2D
	if projectile == null:
		push_warning("Ze'mer Q: failed to duplicate the nail Area2D")
		return
	var parent_node: Node = get_tree().current_scene
	if parent_node == self or parent_node == null:
		parent_node = get_parent()
	if parent_node == null:
		parent_node = get_tree().root
	parent_node.add_child(projectile)
	projectile.name = "ZemerFlyingNail"
	nail_flight_direction = 1.0 if facing >= 0.0 else -1.0
	projectile.global_position = global_position + Vector2(
		nail_flight_direction * absf(global_scale.x) * nail_throw_spawn_offset.x,
		absf(global_scale.y) * nail_throw_spawn_offset.y
	)
	projectile.scale = Vector2(absf(nail_template.global_scale.x), absf(nail_template.global_scale.y))
	# The nail is physically aimed at the cursor. Unlike Zemer's fixed
	# downward-diagonal kick artwork, this projectile CAN rotate freely.
	var aimed: Vector2 = nail_throw_aim_position - projectile.global_position
	if aimed.length_squared() < 100.0:
		aimed = Vector2(nail_flight_direction, -0.10)
	nail_outbound_time_scale = 1.0
	if register_as_player and not ai_enabled:
		nail_outbound_time_scale = FLOW_NAIL_THROW_SPEED if flow_mode_enabled else PLAYER_NAIL_THROW_SPEED
	nail_flight_velocity = aimed.normalized() * maxf(1.0, nail_throw_speed) * nail_outbound_time_scale
	_configure_attack_area(projectile)
	projectile.z_as_relative = false
	projectile.z_index = 1
	flying_nail = projectile
	_queue_flow_echo_followup(&"small", nail_throw_aim_position)
	_orient_flying_nail(nail_flight_velocity)
	nail_returning = false
	nail_embedded = false
	nail_embedded_normal = Vector2.ZERO
	nail_vertical_speed = nail_flight_velocity.y
	nail_outbound_distance = 0.0
	nail_max_range_fall_elapsed = 0.0
	nail_post_range_active = false
	nail_hit_ids.clear()
	_set_area_enabled(projectile, true)


func _orient_flying_nail(direction: Vector2) -> void:
	if not is_instance_valid(flying_nail):
		return
	if direction.length_squared() <= 0.01:
		return
	# The authored nail sprite is horizontal. Rotate the WHOLE Area2D,
	# including its CollisionShape2D, to match mouse aiming.
	var art_offset: float = 0.0 if nail_sprite_faces_right else PI
	flying_nail.global_rotation = direction.angle() + art_offset
	if is_instance_valid(nail_template):
		flying_nail.scale.x = absf(nail_template.global_scale.x)
		flying_nail.scale.y = absf(nail_template.global_scale.y)


func _nail_forward_shape_extent(direction: Vector2) -> float:
	# Project the authored nail CollisionShape2D onto the travel direction
	# to find its forward-most point, including the scene's transform/scale.
	if not is_instance_valid(flying_nail) or direction.length_squared() <= 0.0001:
		return 0.0
	var largest: float = 0.0
	for item: Node in flying_nail.get_children():
		if not item is CollisionShape2D:
			continue
		var node: CollisionShape2D = item as CollisionShape2D
		if node.shape == null:
			continue
		var rect: Rect2 = node.shape.get_rect()
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			var world_point: Vector2 = node.to_global(corner)
			largest = maxf(largest, (world_point - flying_nail.global_position).dot(direction))
	return largest


func _recall_nail() -> void:
	if not is_instance_valid(flying_nail) or nail_returning:
		return
	nail_returning = true
	nail_teleport_requested = false
	_combat_cue(&"nail", 0.8)
	nail_embedded = false
	# Each target may be hit once on the outbound leg and once on return.
	nail_hit_ids.clear()


func _exit_tree() -> void:
	_restore_clash_speed()
	if is_instance_valid(ai_dummy):
		ai_dummy.queue_free()
	_end_slash_petal_guard()
	if zemer_camera != null and is_instance_valid(zemer_camera):
		zemer_camera.offset = camera_rest_offset
	# Detached nail instances must not persist after changing scenes.
	_clear_flying_nail()


func _clear_flying_nail() -> void:
	nail_outbound_focus_earned = false
	if is_instance_valid(flying_nail):
		flying_nail.queue_free()
	flying_nail = null
	nail_teleport_requested = false
	nail_returning = false
	nail_embedded = false
	nail_embedded_normal = Vector2.ZERO
	nail_vertical_speed = 0.0
	nail_flight_velocity = Vector2.ZERO
	nail_outbound_distance = 0.0
	nail_max_range_fall_elapsed = 0.0
	nail_post_range_active = false
	nail_hit_ids.clear()


func _update_flying_nail(delta: float) -> void:
	if not is_instance_valid(flying_nail):
		flying_nail = null
		return
	if dead:
		_clear_flying_nail()
		return
	if nail_embedded and not nail_returning:
		if not register_as_player and not exploration_abilities_free and not ai_enabled and not nail_teleport_requested and nail_embedded_normal.y < -0.4:
			grounded_nail_time += delta
			if grounded_nail_time >= 1.5:
				grounded_nail_time = -INF
				combo_next_attack = &""
				_depart_for_air_attack(_collect_grounded_nail)
		return
	var start: Vector2 = flying_nail.global_position
	var destination: Vector2 = start
	var damage_amount: int = nail_outbound_damage
	var surface_hit: Dictionary = {}
	var max_range: float = maxf(1.0, nail_throw_range * nail_range_multiplier)
	if nail_returning:
		var catch_position: Vector2 = global_position + Vector2(0.0, -14.0 * absf(global_scale.y))
		var to_owner: Vector2 = catch_position - start
		if to_owner.length() <= maxf(1.0, nail_catch_radius):
			_clear_flying_nail()
			return
		var step: float = minf(maxf(0.0, nail_return_speed) * delta, to_owner.length())
		destination = start + to_owner.normalized() * step
		damage_amount = nail_return_damage
		_orient_flying_nail(to_owner)
	else:
		# Mouse-directed ballistic flight: no artificial zero-horizontal-speed
		# segment, no waiting motionless in empty air.
		# Range limits the powered throw, NOT the time during which Q can
		# retrieve the nail. Once spent, it continues downward until it
		# sticks in terrain (or C recalls it); no stopping in empty air.
		if nail_outbound_distance >= max_range:
			nail_post_range_active = true
		var trajectory_scale := nail_outbound_time_scale * nail_outbound_time_scale
		var gravity_value: float = maxf(0.0, nail_post_range_gravity if nail_post_range_active else nail_mouse_throw_gravity) * trajectory_scale
		if nail_post_range_active:
			nail_max_range_fall_elapsed += delta
			nail_flight_velocity.x = move_toward(nail_flight_velocity.x, 0.0, maxf(0.0, nail_post_range_horizontal_deceleration) * trajectory_scale * delta)
			# This is an empty-void failsafe, not an early range recall.
			if nail_max_range_fall_elapsed > maxf(2.0, nail_post_range_auto_recall_seconds):
				_recall_nail()
				return
		var displacement: Vector2 = nail_flight_velocity * delta + Vector2(0.0, 0.5 * gravity_value * delta * delta)
		destination = start + displacement
		nail_flight_velocity.y += gravity_value * delta
		nail_outbound_distance += displacement.length()
		_orient_flying_nail(nail_flight_velocity)
		# A ray swept along the entire path detects collision with walls,
		# floors and TileMapLayer even at high throw velocities.
		if start.distance_squared_to(destination) > 0.01:
			var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(start, destination)
			ray.collision_mask = nail_terrain_mask | NAIL_ANCHOR_LAYER
			ray.collide_with_areas = false
			ray.exclude = [get_rid()]
			var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				var surface: Object = hit.get("collider") as Object
				if surface is StaticBody2D or surface is TileMapLayer or (surface is Node and (surface as Node).is_in_group(&"terrain")):
					surface_hit = hit
					var hit_point: Vector2 = hit["position"]
					var hit_normal: Vector2 = hit["normal"]
					var nail_tip_offset: float = _nail_forward_shape_extent(displacement.normalized())
					# The tip touches the surface. The nail's center stays outside
					# terrain instead of burying half its sprite in the TileMap.
					destination = hit_point - displacement.normalized() * nail_tip_offset + hit_normal * nail_embed_offset
	var nail_travel := destination - start
	if nail_travel.length_squared() > 0.01:
		stir_attack_mist(start.lerp(destination, 0.5), nail_travel.normalized() * 520.0, 92.0)
	if exploration_abilities_free:
		flying_nail.global_position = destination
	else:
		var sample_count := clampi(ceili(start.distance_to(destination) / 12.0), 1, 64)
		for step_index in range(1, sample_count + 1):
			if not is_instance_valid(flying_nail):
				return
			flying_nail.global_position = start.lerp(destination, float(step_index) / float(sample_count))
			_check_nail_hitboxes(damage_amount)
			if not is_instance_valid(flying_nail):
				return
	if not surface_hit.is_empty():
		grounded_nail_time = 0.0
		nail_embedded = true
		nail_embedded_normal = surface_hit["normal"]
		nail_flight_velocity = Vector2.ZERO
	elif nail_returning:
		var catch_point: Vector2 = global_position + Vector2(0.0, -14.0 * absf(global_scale.y))
		if flying_nail.global_position.distance_to(catch_point) <= maxf(1.0, nail_catch_radius):
			_clear_flying_nail()
	# At maximum throw range, the nail remains in falling flight,
	# allowing Q to teleport long after the initial launch.


func _find_nail_lock_target(companion_only := false) -> Node2D:
	var closest: Node2D = null
	var best_distance: float = maxf(0.0, nail_target_search_range)
	var visited: Dictionary = {}
	for group_name: String in ["enemy", "boss", "knight"]:
		for candidate: Node in get_tree().get_nodes_in_group(StringName(group_name)):
			if not is_instance_valid(candidate) or not candidate is Node2D:
				continue
			var enemy: Node2D = _resolve_enemy(candidate)
			if enemy == null or not is_instance_valid(enemy):
				continue
			if visited.has(enemy.get_instance_id()):
				continue
			visited[enemy.get_instance_id()] = true
			if enemy.get("dead") == true or (companion_only and not _can_companion_target(enemy)):
				continue
			var distance_value: float = enemy.global_position.distance_to(global_position)
			if distance_value < best_distance:
				closest = enemy
				best_distance = distance_value
	return closest


func _process_nail_teleport_request() -> void:
	if not nail_teleport_requested or rage_landed or rage_antic_pending:
		return
	if dead or (exploration_abilities_free and nail_returning):
		nail_teleport_requested = false
	elif not is_instance_valid(flying_nail):
		nail_teleport_requested = state == MoveState.THROW_NAIL and not nail_throw_released
	elif exploration_abilities_free:
		if nail_embedded:
			nail_teleport_requested = false
			_teleport_to_embedded_nail()
	else:
		nail_teleport_requested = false
		_teleport_to_combat_nail(not register_as_player or ai_enabled or nail_followup_held)


func _teleport_to_embedded_nail() -> void:
	var normal := nail_embedded_normal
	var bounds := body_collision.global_transform * body_collision.shape.get_rect()
	var offset := bounds.get_center() - global_position
	var body_clearance := maxf(0.0, normal.abs().dot(bounds.size * 0.5) - normal.dot(offset))
	var target_pose := global_transform
	for margin in [14.0, 32.0, 60.0, 92.0]:
		target_pose.origin = flying_nail.global_position + normal * (body_clearance + float(margin))
		if normal.y < 0.5:
			var foot := target_pose.origin + Vector2.DOWN * _nail_body_bottom_extent()
			var deck := _nail_followup_surface(foot + Vector2.UP * 92.0, foot + Vector2.DOWN * 18.0, true)
			if not deck.is_empty():
				var surface: Vector2 = deck["position"]
				target_pose.origin.y -= maxf(0.0, foot.y - surface.y + 12.0)
		if test_move(target_pose, Vector2.ZERO, null, 0.08, true):
			continue
		if state == MoveState.DISAPPEAR:
			_finish_disappear()
		_spawn_vanish_fog(false, nail_teleport_fog_time)
		_clear_flying_nail()
		_begin_action(MoveState.FREE, ANIM_IDLE)
		global_position = target_pose.origin
		velocity = Vector2.ZERO
		_spawn_vanish_fog(true, nail_teleport_fog_time)
		return


func _teleport_to_combat_nail(aim_follow_up: bool) -> void:
	if not is_instance_valid(flying_nail):
		return
	if state == MoveState.DISAPPEAR:
		_finish_disappear()
	# Q retrieval uses the same white circular fog/particles as N mode,
	# NOT Zemer's sprite animation 'dissapear'. This works mid-flight too.
	_spawn_vanish_fog(false, nail_teleport_fog_time)
	var nail_position: Vector2 = flying_nail.global_position
	var was_embedded: bool = nail_embedded
	var normal: Vector2 = nail_embedded_normal
	_clear_flying_nail()
	var destination: Vector2 = nail_position
	var air_clearance := nail_min_air_clearance if aim_follow_up else _nail_body_bottom_extent() + 12.0
	if was_embedded and absf(normal.x) > 0.5:
		destination += normal * nail_wall_side_offset
		destination.y -= 24.0
	elif was_embedded and normal.y < -0.4:
		destination.y -= nail_floor_teleport_height if aim_follow_up else air_clearance
	else:
		destination.y -= 26.0

	# Give the air-dash a safe amount of height when the nail was near
	# a platform. Keep the same terrain clearance logic from V31.
	var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		destination, destination + Vector2(0.0, maxf(260.0, air_clearance + 60.0))
	)
	ray.collision_mask = nail_terrain_mask
	ray.exclude = [get_rid()]
	ray.collide_with_areas = false
	var floor_hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
	if not floor_hit.is_empty():
		var floor_normal: Vector2 = floor_hit["normal"]
		if floor_normal.y < -0.5:
			var floor_point: Vector2 = floor_hit["position"]
			if floor_point.y - destination.y < air_clearance:
				destination.y = floor_point.y - air_clearance

	global_position = destination
	velocity = Vector2.ZERO
	_spawn_vanish_fog(true, nail_teleport_fog_time)
	if aim_follow_up:
		_start_nail_preparation()
	else:
		_finish_nail_teleport()


func _finish_nail_teleport() -> void:
	nail_followup_elapsed = 0.0
	_begin_action(MoveState.FREE, ANIM_IDLE)
	_play_locomotion()


func _collect_grounded_nail() -> void:
	if not is_instance_valid(flying_nail) or not nail_embedded or nail_returning:
		_reveal_from_disappearance()
		return
	global_position = flying_nail.global_position + nail_embedded_normal * (_nail_body_bottom_extent() + 4.0)
	_cover_nail_pickup()
	_clear_flying_nail()
	velocity = Vector2.ZERO
	_reveal_from_disappearance()
	_play_locomotion()


func _ai_collect_nail() -> void:
	if not is_instance_valid(flying_nail):
		return
	var pickup := flying_nail.global_position
	if nail_embedded:
		pickup += nail_embedded_normal * (_nail_body_bottom_extent() + 4.0)
		# Terrain contact can change during the disappearance. Use the arrival pose.
		if not register_as_player and _boss_nail_pickup_is_too_low(pickup):
			ai_nail_plan = 0
	global_position = pickup
	_cover_nail_pickup()
	_clear_flying_nail()
	velocity = Vector2.ZERO
	_reveal_from_disappearance()
	if ai_nail_plan == 1:
		_start_nail_preparation()
	elif ai_nail_plan == 2:
		_begin_action(MoveState.NAIL_PREPARE, ANIM_AIR_DESCENT)
	else:
		_play_locomotion()
	ai_recovery = 0.45


func _boss_nail_pickup_is_too_low(pickup: Vector2) -> bool:
	if nail_embedded_normal.y < -0.4:
		return true
	if absf(nail_embedded_normal.x) <= 0.5:
		return false
	# Probe from inside the arena at the teleport point beside the wall.
	var floor_hit := _nail_followup_surface(pickup + Vector2.UP * 4.0,
		pickup + Vector2.DOWN * nail_min_air_clearance, true)
	return not floor_hit.is_empty()


func _start_nail_preparation() -> void:
	# Player Q holds this pose while aiming. Bosses release on the last frame.
	if not _has_animation(ANIM_AIR_DESCENT):
		push_warning("Ze'mer Q: missing animation airdashgoingdownforattack")
		return
	_begin_action(MoveState.NAIL_PREPARE, ANIM_AIR_DESCENT)
	velocity = Vector2.ZERO
	if not register_as_player:
		boss_nail_followup_target = _boss_nail_dive_destination()
	_update_nail_preparation_facing()


func _update_nail_preparation_facing() -> void:
	if state != MoveState.NAIL_PREPARE:
		return
	_apply_nail_followup_aim(_aimed_nail_followup_destination() - global_position)


func _apply_nail_followup_aim(aim: Vector2) -> void:
	if aim.length_squared() < 0.0001:
		aim = Vector2(facing, 0.25)
	if absf(aim.x) > 0.001:
		facing = signf(aim.x)
	_apply_facing()

	# Both animations are drawn diagonally downward. Mirror first, then turn
	# the diagonal pose toward the actual aim in Godot's Y-down coordinates.
	var down_angle: float = deg_to_rad(nail_airattack_native_down_angle)
	var pose_angle: float = down_angle if facing > 0.0 else PI - down_angle
	var rotation_offset: float = wrapf(aim.angle() - pose_angle, -PI, PI)
	zemer_sprite.rotation = rotation_offset
	if state == MoveState.NAIL_AIRATTACK and slash_area != null:
		slash_area.rotation = rotation_offset


func _nail_body_bottom_extent() -> float:
	# Return feet Y relative to the CharacterBody2D origin in WORLD pixels.
	var body_collider: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body_collider == null or body_collider.shape == null:
		return 18.0 * absf(global_scale.y)
	var bounds: Rect2 = body_collider.shape.get_rect()
	var furthest_y: float = 0.0
	for point: Vector2 in [bounds.position, Vector2(bounds.end.x, bounds.position.y), bounds.end, Vector2(bounds.position.x, bounds.end.y)]:
		furthest_y = maxf(furthest_y, body_collider.to_global(point).y - global_position.y)
	return furthest_y


func _nail_find_landing_target(cursor: Vector2) -> Dictionary:
	# Search for a landing floor for the disappearance re-entry.
	var mask: int = nail_terrain_mask | collision_mask
	if mask == 0:
		mask = 1
	var depth: float = maxf(50000.0, nail_ground_probe_total_depth)
	var x_offsets: Array[float] = [0.0, -8.0, 8.0, -22.0, 22.0, -48.0, 48.0]
	var best: Dictionary = {}
	var best_distance: float = INF
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for x_offset: float in x_offsets:
		var x: float = cursor.x + x_offset
		# First find a floor UNDER the mouse. The second cast handles a
		# cursor slightly inside a platform, or a platform above the player.
		var start_levels: Array[float] = [
			cursor.y - 120.0,
			minf(cursor.y, global_position.y) - 1500.0
		]
		for attempt: int in range(start_levels.size()):
			var start_y: float = start_levels[attempt]
			var finish_y: float = maxf(cursor.y, global_position.y) + depth
			var excluded_rids: Array[RID] = [get_rid()]
			# Do not mistake enemies or other dynamic bodies for a landing
			# platform. Keep raycasting until a real terrain surface is found.
			for retry: int in range(6):
				var ray: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
					Vector2(x, start_y), Vector2(x, finish_y))
				ray.collision_mask = mask
				ray.collide_with_areas = false
				ray.collide_with_bodies = true
				ray.exclude = excluded_rids
				var hit: Dictionary = space.intersect_ray(ray)
				if hit.is_empty():
					break
				var hit_object: Object = hit.get("collider") as Object
				var solid_ground: bool = (hit_object is StaticBody2D or
					hit_object is TileMapLayer or hit_object is AnimatableBody2D)
				if hit_object is Node and (hit_object as Node).is_in_group(&"terrain"):
					solid_ground = true
				var normal: Vector2 = hit.get("normal", Vector2.ZERO)
				if solid_ground and normal.y < -0.5:
					var surface: Vector2 = hit.get("position", cursor)
					var priority: float = absf(surface.y - cursor.y) + absf(x_offset) * 20.0
					if attempt == 1:
						priority += 10000.0
					if priority < best_distance:
						best_distance = priority
						best = {"surface": surface, "collider": hit_object}
					break
				if hit_object is CollisionObject2D:
					excluded_rids.append((hit_object as CollisionObject2D).get_rid())
				else:
					break
	if best.is_empty():
		return {}
	var found_surface: Vector2 = best["surface"]
	var feet: float = _nail_body_bottom_extent()
	var safety: float = maxf(1.0, nail_dash_ground_contact_margin)
	best["position"] = Vector2(found_surface.x, found_surface.y - feet - safety)
	best["feet_distance"] = feet
	return best


func _nail_followup_surface(from: Vector2, to: Vector2, floor_only := false) -> Dictionary:
	var ray := PhysicsRayQueryParameters2D.create(from, to, nail_terrain_mask | collision_mask, [get_rid()])
	var space := get_world_2d().direct_space_state
	for attempt in range(8):
		var hit := space.intersect_ray(ray)
		if hit.is_empty():
			break
		var collider: Object = hit["collider"]
		var normal: Vector2 = hit["normal"]
		var terrain := collider is StaticBody2D or collider is AnimatableBody2D or collider is TileMapLayer
		if collider is CollisionObject2D:
			var body := collider as CollisionObject2D
			var owner_id := body.shape_find_owner(int(hit["shape"]))
			var shape_node := body.shape_owner_get_owner(owner_id)
			if (shape_node is CollisionShape2D or shape_node is CollisionPolygon2D) and shape_node.one_way_collision and normal.y >= -0.5:
				terrain = false
		if terrain and (not floor_only or normal.y < -0.5):
			return hit
		var excluded := ray.exclude
		excluded.append(hit["rid"])
		ray.exclude = excluded
	return {}


func _nail_followup_destination(cursor: Vector2) -> Vector2:
	var aim := cursor - global_position
	var direction := Vector2(facing, 0.25).normalized() if aim.length_squared() < 4.0 else aim.normalized()
	# A direct hit takes priority, including a wall or platform between Ze'mer and the cursor.
	var contact := _nail_followup_surface(global_position, cursor + direction * 32.0)
	if contact.is_empty():
		# The cursor can sit above a platform. Keep this search local to the cursor
		# so aiming into open sky never picks a floor far below it.
		contact = _nail_followup_surface(cursor - Vector2(0.0, 18.0),
			cursor + Vector2(0.0, nail_followup_ground_search_depth), true)
	if not contact.is_empty():
		var surface: Vector2 = contact["position"]
		var normal: Vector2 = contact["normal"]
		if normal.y < -0.5:
			# Bring her feet to the surface, including on shallow approaches to one-way decks.
			surface.y -= _nail_body_bottom_extent()
		return surface
	return global_position + direction * nail_followup_void_distance


func _boss_nail_dive_destination() -> Vector2:
	var aim := Vector2(facing, 1.0)
	if is_instance_valid(ai_target):
		aim = ai_target.global_position - global_position
	var side := facing if is_zero_approx(aim.x) else signf(aim.x)
	var angle := clampf(atan2(maxf(0.0, aim.y), absf(aim.x)), deg_to_rad(35.0), deg_to_rad(70.0))
	var direction := Vector2(cos(angle) * side, sin(angle))
	var end := global_position + direction * nail_followup_void_distance
	var feet_offset := Vector2.DOWN * _nail_body_bottom_extent()
	var floor_hit := _nail_followup_surface(global_position + feet_offset, end + feet_offset, true)
	if not floor_hit.is_empty():
		var surface: Vector2 = floor_hit["position"]
		return surface - feet_offset
	return end


func _aimed_nail_followup_destination() -> Vector2:
	if not register_as_player:
		return boss_nail_followup_target
	var cursor: Vector2 = ai_target.global_position if ai_enabled and is_instance_valid(ai_target) else get_global_mouse_position()
	return _nail_followup_destination(cursor)


func _start_nail_airattack_dash() -> void:
	if state != MoveState.NAIL_PREPARE:
		return
	if not _has_animation(ANIM_QUICK_AIRATTACK):
		push_warning("Ze'mer Q: missing animation airattack")
		_end_action()
		return

	var destination := _aimed_nail_followup_destination()
	var displacement := destination - global_position

	var damage := playable_nail_followup_damage if register_as_player else aerial_damage
	_begin_action(MoveState.NAIL_AIRATTACK, ANIM_QUICK_AIRATTACK, damage)
	var frame_count: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_QUICK_AIRATTACK)
	var hit_frame: int = clampi(descent_hit_frame, 0, maxi(0, frame_count - 1))
	var first_hit_frame := 0 if register_as_player else hit_frame
	_set_scripted_hits([{"first": first_hit_frame, "last": hit_frame, "shape": descent_hitbox_name.to_lower()}])
	_apply_nail_followup_aim(displacement)

	nail_ballistic_target = destination
	nail_trail_remaining = 0.0
	var speed_multiplier := _airattack_speed_multiplier()
	var travel_time := maxf(0.01, nail_followup_max_travel_time) / speed_multiplier
	nail_followup_travel_speed = maxf(nail_airattack_dash_speed * speed_multiplier, displacement.length() / travel_time)
	velocity = Vector2.ZERO
	current_action_limit = maxf(current_action_limit, travel_time + 0.25)


class PracticeTarget extends Area2D:
	var flash := 0.0

	func _ready() -> void:
		add_to_group(&"combat_debug_target")
		var hitbox := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 34.0
		hitbox.shape = circle
		add_child(hitbox)

	func take_damage(_amount: int, _source: Vector2, _attack: String) -> void:
		flash = 0.2
		queue_redraw()

	func _process(delta: float) -> void:
		if flash > 0.0:
			flash = maxf(0.0, flash - delta)
			queue_redraw()

	func _draw() -> void:
		var tint := Color.WHITE if flash > 0.0 else Color.SKY_BLUE
		draw_circle(Vector2.ZERO, 34.0, Color(tint, 0.28))
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 48, tint, 3.0, true)
		draw_circle(Vector2.ZERO, 6.0, tint)


@export var ai_enabled := false
@export var start_in_phase_two := false
@export var boss_chill_turn_offset: float = 0.0
@export_range(0.0, 1.0, 0.01) var boss_walk_attack_warning := 0.25
@export var use_shared_ground_wave := false
var ai_opponent: Node2D
var ai_target: Node2D
var ai_dummy: PracticeTarget
var ai_scan := 0.0
var ai_clock := 0.0
var ai_recovery := 0.0
var boss_walk_attack_remaining := 0.0
var boss_walk_attack: StringName = &""
var boss_walk_attack_uses_reentry := false
var ai_ready_at := {}
@export_range(0.0, 1.0) var ai_chain_blink_chance := 0.65
var ai_phase_two := false
var ai_nail_plan := 0 # 0: grounded pickup, 1: targeted strike, 2: rethrow.
var ai_next: StringName = &""
var ai_single_pass := false
var ai_defense_recovery := 0.0
const AI_REPEAT_DELAY := {&"spinattack": 6.0, &"counterattack": 4.0, &"air_wave_landing": 4.0, &"air_cut_landing": 4.0, &"small_wave_ground": 4.0, &"hypercut": 5.5, &"estocada": 4.0, &"throw_nail": 2.7, &"aerial_strike": 3.5, &"aerial_combo": 4.0, &"counter": 9.0, &"basic": 4.0, &"thrust": 4.5, &"long_combo": 7.0, &"slam": 7.0, &"hyper_dash": 8.0, &"combo_dash": 10.0, &"large_wave": 8.0, &"dashingattacks": 5.0, &"dodge": 5.0}

func telegraph_threat(fighter: Node2D) -> StringName:
	if dead or not _is_attacking() or _is_vanished():
		return &""
	var offset := fighter.global_position - global_position
	var reach := 355.0 if state in [MoveState.DASH, MoveState.DASH_ANTIC, MoveState.HYPERCUT, MoveState.HYPER_DASH, MoveState.AIR_DESCENT] else 235.0
	if absf(offset.x) < reach and absf(offset.y) < 155.0 and offset.x * facing >= -85.0:
		return &"strike"
	return &""


func _ai_try_defense() -> bool:
	if ai_clock < ai_defense_recovery or invulnerability_time > 0.0 or _petal_guard_active():
		return false
	var shape := _damage_shape(self)
	if shape == null or shape.shape == null or shape.disabled:
		return false
	var bounds := shape.global_transform * shape.shape.get_rect()
	var threat := &""
	var threat_x := ai_target.global_position.x
	for node in get_tree().get_nodes_in_group(GroundWave.THREAT_GROUP):
		if GroundWave.approaches(node, self, bounds, 0.36):
			threat = &"wave"
			threat_x = node.global_position.x
			break
	if threat == &"" and ai_target.has_method(&"telegraph_threat"):
		threat = ai_target.call(&"telegraph_threat", self)
	if threat == &"":
		return false
	var toward := signf(threat_x - global_position.x)
	if is_zero_approx(toward):
		toward = facing
	var distance := absf(threat_x - global_position.x)
	if threat == &"wave" and is_on_floor() and distance > 95.0:
		_try_normal_jump()
	elif threat == &"strike" and is_on_floor() and ai_clock >= float(ai_ready_at.get(&"counter", 0.0)):
		facing = toward
		_start_counter_wait()
		ai_ready_at[&"counter"] = ai_clock + 2.4
	elif threat != &"charge_windup" and (threat != &"strike" or not is_on_floor()) and _ai_dash_through(toward, distance):
		pass
	elif threat == &"strike" and is_on_floor() and not test_move(global_transform, Vector2(-toward * 135.0, 0.0)):
		facing = toward
		_start_dodge()
		invulnerability_time = maxf(invulnerability_time, 0.16)
	elif not _ai_blink_away(toward):
		return false
	ai_defense_recovery = ai_clock + 0.55
	return true


func _ai_dash_through(toward: float, distance: float) -> bool:
	if distance >= 255.0:
		return false
	var travel := toward * movement_dash_speed * movement_dash_speed_multiplier * movement_dash_duration
	return not test_move(global_transform, Vector2(travel, 0.0)) and _start_movement_dash(toward)


func _ai_blink_away(toward: float) -> bool:
	if ai_clock < float(ai_ready_at.get(&"defense_blink", 0.0)):
		return false
	var offset := Vector2(-toward * 210.0, 0.0)
	if test_move(global_transform, offset):
		offset = Vector2.UP * 180.0
		if test_move(global_transform, offset):
			return false
	_spawn_vanish_fog(false, 0.13)
	global_position += offset
	reset_physics_interpolation()
	_spawn_reappear_orb(0.15)
	velocity = Vector2.ZERO
	invulnerability_time = maxf(invulnerability_time, 0.18)
	ai_ready_at[&"defense_blink"] = ai_clock + 2.2
	return true


func _update_boss_ai(delta: float) -> void:
	ai_clock += delta
	ai_scan -= delta
	if is_instance_valid(ai_opponent):
		if ai_opponent.get("dead") == true:
			ai_target = null
			boss_walk_attack_remaining = 0.0
			boss_walk_attack = &""
			return
		ai_target = ai_opponent
	elif ai_scan <= 0.0 or not is_instance_valid(ai_target):
		ai_scan = 0.30
		ai_target = null
		var closest := INF
		for group in [&"enemy", &"boss", &"knight"]:
			for node in get_tree().get_nodes_in_group(group):
				var enemy := _resolve_enemy(node)
				if enemy == null or enemy == ai_dummy or enemy.is_queued_for_deletion() or enemy.get("dead") == true:
					continue
				var dist := global_position.distance_squared_to(enemy.global_position)
				if dist < closest:
					closest = dist
					ai_target = enemy
		if ai_target == null:
			if not is_instance_valid(ai_dummy):
				ai_dummy = PracticeTarget.new()
				ai_dummy.collision_layer = attack_collision_mask & ~slash_terrain_exclusion_mask
				ai_dummy.collision_mask = 0
				get_parent().add_child(ai_dummy)
				ai_dummy.global_position = global_position + Vector2(facing * 320.0, -20.0)
			ai_target = ai_dummy
		elif is_instance_valid(ai_dummy):
			ai_dummy.queue_free()
			ai_dummy = null
	if is_waiting_to_engage():
		if not zemer_sprite.is_playing() and ai_target != ai_dummy:
			var horizontal_gap := absf(ai_target.global_position.x - global_position.x)
			var feet_gap := absf(_nail_body_bottom_extent() + global_position.y - ai_target.global_position.y)
			if horizontal_gap <= 115.0 and feet_gap <= 110.0:
				zemer_sprite.play(ANIM_CHILL)
		return
	if state != MoveState.FREE:
		return
	if boss_walk_attack != &"":
		boss_walk_attack_remaining = maxf(0.0, boss_walk_attack_remaining - delta)
		if boss_walk_attack_remaining > 0.0:
			return
		var pending_move := boss_walk_attack
		boss_walk_attack = &""
		if is_on_floor() and absf(ai_target.global_position.x - global_position.x) <= 1350.0:
			_try_start_ai_attack(pending_move, boss_walk_attack_uses_reentry)
		return
	if register_as_player and not ai_target is PracticeTarget:
		if _ai_try_defense() or ai_clock < ai_defense_recovery:
			return
	if is_instance_valid(flying_nail) and not nail_returning:
		var grounded_nail := nail_embedded and nail_embedded_normal.y < -0.4
		if exploration_abilities_free and nail_embedded:
			_teleport_to_embedded_nail()
			return
		if not exploration_abilities_free and (grounded_nail or (ai_phase_two and ai_nail_plan != 0 and nail_outbound_distance > 160.0)):
			_depart_for_air_attack(_ai_collect_nail)
			return
		if ai_clock > float(ai_ready_at.get(&"throw_nail", ai_clock)) + 1.0:
			_recall_nail()
	ai_recovery = maxf(0.0, ai_recovery - delta)
	if ai_recovery > 0.0 or not is_on_floor():
		return
	var dx := ai_target.global_position.x - global_position.x
	if absf(dx) > 1350.0:
		return
	var pool := [&"throw_nail", &"throw_nail", &"throw_nail", &"hyper_dash", &"hyper_dash", &"aerial_strike", &"aerial_strike", &"aerial_combo", &"dashingattacks"]
	if absf(dx) < 310.0:
		pool.append_array([&"long_combo", &"slam", &"basic", &"thrust"])
		if ai_target != ai_dummy:
			pool.append(&"counter")
	else:
		pool.append(&"large_wave")
	if _has_animation(ANIM_BOSS_COMBO_DASH):
		pool.append(&"combo_dash")
	var use_reentry := ai_phase_two and randf() < ai_chain_blink_chance
	if use_reentry:
		pool = [&"large_wave", &"small_wave_ground", &"basic", &"hypercut", &"estocada", &"slam", &"dashingattacks", &"dodge", &"throw_nail"]
		if absf(dx) < 350.0 and ai_target != ai_dummy:
			pool.append(&"counter")
	if not ai_phase_two:
		pool = [&"throw_nail", &"dashingattacks", &"dodge"]
		if absf(dx) < 350.0:
			pool.append_array([&"counterattack", &"counter", &"slam"])
	elif use_reentry:
		pool.append_array([&"air_wave_landing", &"air_cut_landing", &"aerial_combo", &"counterattack"])
	if absf(dx) < 400.0 and _has_animation(&"spinattack"):
		pool.append(&"spinattack")
	pool.shuffle()
	if register_as_player and absf(dx) < 260.0:
		if focus < 2:
			pool.push_front(&"primary_slash")
		else:
			pool.append(&"primary_slash")
	if not boss_first_attack_after_chill and ai_ready_at.is_empty() and absf(dx) < 310.0:
		pool.push_front(&"counterattack")
		use_reentry = false
	if ai_next != &"":
		pool.push_front(ai_next)
		use_reentry = false
		ai_next = &""
	for move: StringName in pool:
		if boss_first_attack_after_chill and move in [&"counter", &"counterattack"]:
			continue
		if focus < _focus_cost(move):
			continue
		if ai_clock < float(ai_ready_at.get(move, 0.0)):
			continue
		if not register_as_player and move != &"dodge" and boss_walk_attack_warning > 0.0 and zemer_sprite.animation == ANIM_WALK:
			boss_walk_attack = move
			boss_walk_attack_uses_reentry = use_reentry
			boss_walk_attack_remaining = boss_walk_attack_warning
			velocity.x = 0.0
			turn_in_progress = false
			if dx != 0.0:
				facing = signf(dx)
			_play_locomotion()
			_combat_cue(&"blade")
			return
		if _try_start_ai_attack(move, use_reentry):
			return


func _try_start_ai_attack(move: StringName, use_reentry: bool) -> bool:
	var dx := ai_target.global_position.x - global_position.x
	if dx != 0.0:
		facing = signf(dx)
	if move == &"throw_nail":
		ai_nail_plan = randi_range(0, 2) if ai_phase_two else 0
	if move == &"hyper_dash":
		ai_single_pass = randf() < 0.45
	var started := use_reentry and move != &"throw_nail" and _start_air_reentry(move, ai_target.global_position)
	if not started and not _perform_attack_request(move):
		return false
	boss_first_attack_after_chill = false
	ai_ready_at[move] = ai_clock + float(AI_REPEAT_DELAY.get(move, 0.5))
	ai_recovery = randf_range(0.14, 0.28) if started else randf_range(0.45, 0.90)
	if ai_phase_two and is_instance_valid(ai_opponent):
		# Leave a punish window after heavy attacks and a short beat between lighter moves.
		if move in [&"slam", &"large_wave", &"long_combo"]:
			ai_recovery = randf_range(0.36, 0.52)
		else:
			ai_recovery = randf_range(0.12, 0.24)
	if boss_cautious_after_knockout:
		ai_recovery = maxf(ai_recovery, randf_range(0.55, 0.75))
	return true


func _select_lockon_enemy() -> void:
	# Aim at an enemy if the cursor is near it; otherwise, aim at the mouse
	# directly. Never teleport above the cursor to force a downward attack.
	var cursor: Vector2 = nail_dash_aim_position
	var best_distance: float = maxf(1.0, nail_mouse_lock_radius)
	nail_lock_target = null
	var visited: Dictionary = {}
	for group_name: String in ["enemy", "boss", "knight"]:
		for candidate: Node in get_tree().get_nodes_in_group(StringName(group_name)):
			var enemy: Node2D = _resolve_enemy(candidate)
			if enemy == null or not is_instance_valid(enemy):
				continue
			if visited.has(enemy.get_instance_id()) or enemy.get("dead") == true:
				continue
			visited[enemy.get_instance_id()] = true
			var distance_to_cursor: float = enemy.global_position.distance_to(cursor)
			if distance_to_cursor < best_distance:
				best_distance = distance_to_cursor
				nail_lock_target = enemy
	nail_mouse_dash_target = nail_lock_target.global_position if is_instance_valid(nail_lock_target) else cursor
	_update_nail_kick_mouse_aim()


func _update_nail_kick_mouse_aim() -> void:
	if state != MoveState.AIR_KICK or kick_chain_mode != 3:
		return

	var target_position: Vector2 = nail_mouse_dash_target
	if is_instance_valid(nail_lock_target):
		# Enemy lock updates with enemy movement.
		target_position = nail_lock_target.global_position
	else:
		# With no enemy lock, follow the cursor itself, even if the user
		# moves it after teleporting to the nail.
		target_position = get_global_mouse_position()
	nail_mouse_dash_target = target_position

	var aim: Vector2 = target_position - global_position
	if aim.length_squared() < 1.0:
		return
	nail_lock_direction = aim.normalized()

	# Face the correct side first, then rotate BOTH the character art and
	# the actual airkick hitbox from their natural downward diagonal.
	if absf(aim.x) > 0.5:
		var new_facing: float = signf(aim.x)
		if new_facing != facing:
			facing = new_facing
			_apply_facing()

	var native_diagonal: float = deg_to_rad(nail_kick_native_downward_angle_degrees)
	var source_angle: float = native_diagonal if facing > 0.0 else PI - native_diagonal
	var target_angle: float = nail_lock_direction.angle()
	var adjustment: float = wrapf(target_angle - source_angle, -PI, PI)
	zemer_sprite.rotation = adjustment
	if slash_area != null:
		slash_area.rotation = adjustment


func _start_airattack_after_landing(long_combo := false) -> void:
	var damage := (100 if rage_landed else playable_landing_cut_damage) if register_as_player else aerial_damage
	_begin_action(MoveState.AIR_CUT_QUICK, ANIM_QUICK_AIRATTACK, long_combo_damage if long_combo else damage)
	if long_combo:
		long_combo_dive = true
		var hit_frame := mini(descent_hit_frame, zemer_sprite.sprite_frames.get_frame_count(ANIM_QUICK_AIRATTACK) - 1)
		_set_scripted_hits([{"first": hit_frame, "last": hit_frame, "shape": "attackcombo"}])
	else:
		_set_scripted_hits([{"first": 1, "last": 2, "shape": descent_hitbox_name.to_lower()}])
	airborne_appearance_grounded = is_on_floor()
	velocity = Vector2.ZERO


func _start_enemy_locked_airkick() -> void:
	# V: direct cursor-aimed air appearance. An enemy near the cursor is
	# automatically locked, otherwise Zemer dives at that exact point.
	nail_dash_aim_position = get_global_mouse_position()
	global_position.y -= maxf(0.0, chained_kick_appearance_height)
	_start_air_kick(false, false, true)
	_select_lockon_enemy()


func _set_nail_homing_velocity() -> void:
	# No vertical clamp: the mouse may be ABOVE, beside, or below Zemer.
	# Re-evaluate every physics frame so the actual dash and the sprite
	# point to the very same target.
	_update_nail_kick_mouse_aim()
	var target_position: Vector2 = nail_mouse_dash_target
	var remaining: Vector2 = target_position - global_position
	if remaining.length() <= nail_lockon_contact_distance:
		# Hold the impact until animation frame 7 can register the hit.
		velocity = Vector2.ZERO
		return
	nail_lock_direction = remaining.normalized()
	velocity = nail_lock_direction * maxf(1.0, nail_lockon_dash_speed)


func _hold_nail_kick_impact_frame() -> void:
	if state != MoveState.AIR_KICK or kick_chain_mode != 3:
		return
	if not kick_last_frame_held:
		kick_last_frame_held = true
		var last_frame: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_AIR_KICK) - 1
		zemer_sprite.set_frame_and_progress(mini(kick_hit_frame, maxi(0, last_frame)), 0.0)
		zemer_sprite.pause()
	current_action_limit = maxf(current_action_limit, current_action_time + 0.4)


func _check_nail_hitboxes(damage_amount: int) -> void:
	if not is_instance_valid(flying_nail):
		return
	for child: Node in flying_nail.get_children():
		if not child is CollisionShape2D:
			continue
		var shape_node: CollisionShape2D = child as CollisionShape2D
		if shape_node.shape == null:
			continue
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		query.shape = shape_node.shape
		query.transform = shape_node.global_transform
		query.collision_mask = attack_collision_mask
		query.collide_with_bodies = true
		query.collide_with_areas = true
		query.exclude = [get_rid()]
		for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 64):
			var other: Object = hit.get("collider") as Object
			if other is Node:
				var earns_focus := register_as_player and not nail_returning and not nail_outbound_focus_earned
				_try_damage(other as Node, damage_amount, nail_hit_ids, true, earns_focus, flying_nail)
				if not is_instance_valid(flying_nail):
					return


func _is_airborne_for_shockwave() -> bool:
	# Godot only refreshes is_on_floor() during move_and_slide(). Immediately
	# after Space has assigned jump_velocity, her feet may still count as
	# grounded until the next physics step. Upward velocity wins here.
	return (not is_on_floor() or velocity.y < -1.0 or
		state in [MoveState.MOVEMENT_DASH, MoveState.AERIAL, MoveState.JUMP_STRIKE,
		MoveState.AIR_KICK, MoveState.NAIL_PREPARE, MoveState.NAIL_AIRATTACK,
		MoveState.AIR_DESCENT, MoveState.AIR_CUT_QUICK, MoveState.AIR_WAVE_PREPARE,
		MoveState.AIR_WAVE_DASH])


func _start_shockwave_attack(from_m_kick: bool = false, forced_air_mode: int = -1) -> void:
	# R captures her jump state AT KEY PRESS, including the first jump tick.
	# -1 = automatic, 0 = explicitly grounded, 1 = explicitly airborne.
	# M's chained kick always uses the original airshockwave art.
	var use_air: bool = from_m_kick or _is_airborne_for_shockwave()
	if forced_air_mode >= 0 and not from_m_kick:
		use_air = forced_air_mode == 1
	var animation_name: StringName = ANIM_SHOCKWAVE if use_air else ANIM_SHOCKWAVE_GROUND
	if not _has_animation(animation_name):
		animation_name = ANIM_SHOCKWAVE if _has_animation(ANIM_SHOCKWAVE) else ANIM_COUNTER
	quick_ground_wave = register_as_player and animation_name == ANIM_SHOCKWAVE_GROUND
	_begin_action(MoveState.SHOCKWAVE, animation_name)
	shockwave_from_m = from_m_kick
	current_action_limit = maxf(shockwave_animation_hold_time, _current_animation_duration())
	if not quick_ground_wave:
		velocity.x = 0.0


func _start_air_wave_dash() -> void:
	# Airborne R starts in the air, not with an immediate dive.
	# Hover through the ENTIRE frame-0-to-9 airdashgoingdownforattack
	# animation. Its animation_finished signal is the only launch trigger.
	if not _has_animation(ANIM_AIR_DESCENT) or not _has_animation(ANIM_SHOCKWAVE):
		push_warning("Ze'mer R: airdashgoingdownforattack and airshockwave animations are required")
		return
	# Space then R in the SAME physics tick: is_on_floor() can still be
	# true even though the jump impulse is negative. Put her safely just
	# off the floor before freezing the hover, rather than canceling takeoff.
	if is_on_floor() and velocity.y < -1.0:
		move_and_collide(Vector2(0.0, -maxf(28.0, absf(jump_velocity) * 0.07)))
	_begin_action(MoveState.AIR_WAVE_PREPARE, ANIM_AIR_DESCENT)
	velocity = Vector2.ZERO
	r_air_wave_fired = false


func _start_air_wave_strike() -> void:
	if state != MoveState.AIR_WAVE_PREPARE:
		return
	# The entire preparation has finished. Now play AIRSHOCKWAVE, not
	# airattack. Release both the hitbox and projectile at sprite 7.
	_begin_action(MoveState.AIR_WAVE_DASH, ANIM_SHOCKWAVE, aerial_damage)
	var frame_count: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_SHOCKWAVE)
	var hit_frame: int = mini(maxi(0, r_air_wave_frame7_corrected), maxi(0, frame_count - 1))
	_set_scripted_hits([{"first": hit_frame, "last": hit_frame, "shape": descent_hitbox_name.to_lower()}])
	r_air_wave_fired = false
	shockwave_from_m = false
	velocity = Vector2(facing * descent_forward_speed, descent_minimum_down_speed) * maxf(0.1, r_air_dash_speed_multiplier)


func _active_small_wave_release_frame() -> int:
	if zemer_sprite == null or zemer_sprite.sprite_frames == null:
		return shockwave_release_frame
	var animation_name: StringName = zemer_sprite.animation
	if not zemer_sprite.sprite_frames.has_animation(animation_name):
		return shockwave_release_frame
	var requested: int = ground_wave_frame3_corrected if animation_name == ANIM_SHOCKWAVE_GROUND else shockwave_release_frame
	return mini(maxi(0, requested), maxi(0, zemer_sprite.sprite_frames.get_frame_count(animation_name) - 1))


func _active_large_wave_release_frame() -> int:
	if zemer_sprite == null or zemer_sprite.sprite_frames == null or not zemer_sprite.sprite_frames.has_animation(ANIM_LARGE_SHOCKWAVE):
		return large_shockwave_spawn_frame
	return mini(maxi(0, large_shockwave_spawn_frame), maxi(0, zemer_sprite.sprite_frames.get_frame_count(ANIM_LARGE_SHOCKWAVE) - 1))

func _start_large_shockwave() -> void:
	# T uses the same shockwave2 art as R, uniformly 3x larger.
	var animation_name: StringName = ANIM_LARGE_SHOCKWAVE if _has_animation(ANIM_LARGE_SHOCKWAVE) else ANIM_SHOCKWAVE
	_begin_action(MoveState.LARGE_SHOCKWAVE, animation_name)
	if _has_animation(animation_name):
		var count: int = zemer_sprite.sprite_frames.get_frame_count(animation_name)
		if count <= large_shockwave_spawn_frame:
			push_warning("Ze'mer T: 'shockwavebig' has %d frames; large wave launches on its final sprite %d." % [count, maxi(0, count - 1)])
	current_action_limit = maxf(large_shockwave_animation_hold_time, _current_animation_duration())
	velocity.x = 0.0


func _aim_large_shockwave() -> void:
	if shockwave_fired:
		return
	var direction := 0.0
	if ai_enabled:
		if is_instance_valid(ai_target):
			direction = signf(ai_target.global_position.x - global_position.x)
	else:
		direction = _held_horizontal_direction()
	if direction != 0.0 and direction != facing:
		facing = direction
		_apply_facing()


func _start_air_descent(quick_version: bool, lift_on_start: bool = true) -> void:
	# N: air-dash-going-down. B: separate short airattack animation.
	var animation_name: StringName = ANIM_QUICK_AIRATTACK if quick_version else ANIM_AIR_DESCENT
	if not _has_animation(animation_name):
		animation_name = ANIM_AIR_DESCENT if _has_animation(ANIM_AIR_DESCENT) else ANIM_AIR_KICK
	var move_state: MoveState = MoveState.AIR_CUT_QUICK if quick_version else MoveState.AIR_DESCENT
	_begin_action(move_state, animation_name, aerial_damage)
	var actual_hit_frame: int = mini(maxi(0, descent_hit_frame), maxi(0, zemer_sprite.sprite_frames.get_frame_count(animation_name) - 1)) if _has_animation(animation_name) else descent_hit_frame
	_set_scripted_hits([{"first": actual_hit_frame, "last": actual_hit_frame, "shape": descent_hitbox_name.to_lower()}])
	# Appearing in the air is part of these attacks, not a teleport after landing.
	var appearance_height: float = quick_airattack_spawn_height if quick_version else descent_appear_height
	if lift_on_start:
		global_position.y -= appearance_height
	# Remain perfectly motionless in mid-air during the appearance wind-up.
	# Start the diagonal dive on the sprite before the hit.
	airborne_hovering = true
	airborne_diving = false
	velocity = Vector2.ZERO
	# Frame 3 still uses the reused parry hitbox.


func _airattack_speed_multiplier() -> float:
	if not register_as_player:
		return 1.0
	return PLAYER_AIRATTACK_SPEED_MULTIPLIER * (1.40 if flow_mode_enabled else 1.0)


func _hold_airattack_dive_pose() -> void:
	airborne_impact_frame_held = true
	zemer_sprite.set_frame_and_progress(0, 0.0)
	zemer_sprite.pause()


func _wait_for_descent_landing() -> void:
	# The attack animation ended midair, so keep falling until touching down.
	aerial_waiting_for_landing = true
	current_action_limit = maxf(current_action_limit, current_action_time + 0.25)
	_disable_all_attack_areas()
	current_attack_area = null
	active_window = -1


func _hold_kick_on_last_frame() -> void:
	if state != MoveState.AIR_KICK or kick_chain_mode != 1:
		return
	if not kick_last_frame_held:
		kick_last_frame_held = true
		zemer_sprite.set_frame_and_progress(kick_hit_frame, 0.0)
		zemer_sprite.pause()
		kick_dash_remaining = 0.0
		# The held sprite must NOT cancel the continuing diagonal dive.
	current_action_limit = maxf(current_action_limit, current_action_time + 0.5)


func _start_airattack_after_kick() -> void:
	if state != MoveState.AIR_KICK or kick_chain_mode != 2:
		return
	# No recovery, no waiting for ground contact, no new teleport.
	# airattack begins in the SAME position, on reaching kick frame 7.
	if not _has_animation(ANIM_QUICK_AIRATTACK):
		push_warning("Ze'mer: missing airattack animation for the B follow-up")
		_end_action()
		return
	_begin_action(MoveState.AIR_CUT_QUICK, ANIM_QUICK_AIRATTACK, aerial_damage)
	var hit_frame: int = mini(maxi(0, descent_hit_frame), maxi(0, zemer_sprite.sprite_frames.get_frame_count(zemer_sprite.animation) - 1))
	_set_scripted_hits([{"first": hit_frame, "last": hit_frame, "shape": descent_hitbox_name.to_lower()}])
	descent_off_ground_seen = not is_on_floor()
	# B continues the SAME dive begun during airkick; it does not
	# teleport again or float during the switch to airattack.
	airborne_hovering = false
	airborne_diving = not is_on_floor()
	var speed_multiplier := _airattack_speed_multiplier()
	velocity.x = facing * descent_forward_speed * speed_multiplier
	velocity.y = maxf(velocity.y, descent_minimum_down_speed * speed_multiplier)
	if airborne_diving:
		_hold_airattack_dive_pose()


func _finish_air_kick() -> void:
	if kick_chain_mode == 2:
		_start_airattack_after_kick()
		return
	if kick_chain_mode == 3:
		# Nail lock-on ends after contact, landing, or dash range, without
		# automatically triggering M's unrelated airshockwave follow-up.
		airkick_shockwave_pending = false
		velocity = Vector2.ZERO
		_end_action()
		return
	if airkick_shockwave_pending:
		airkick_shockwave_pending = false
		_start_shockwave_attack(kick_chain_mode == 1)
	else:
		_end_action()

func _toggle_vanish_mode() -> void:
	vanish_mode_enabled = not vanish_mode_enabled
	if not vanish_mode_enabled:
		# Cancel any advance visual buildup if the user disables N mid-attack.
		_cancel_vanish_windup()
		if state == MoveState.DISAPPEAR and not after_departure.is_valid():
			_finish_disappear()
		return
	# Press N once to activate the mode AND demonstrate the vanish immediately.
	# During another attack, the effect waits for that entire attack to finish.
	if state == MoveState.FREE:
		_start_manual_vanish()


func _update_idle_disappear(_delta: float) -> void:
	# Obsolete three-second auto-disappearance: N now owns this behavior.
	pass


func _get_white_material() -> ShaderMaterial:
	if vanish_white_material != null:
		return vanish_white_material
	var white_shader: Shader = Shader.new()
	white_shader.code = "shader_type canvas_item;\nuniform float flash_amount : hint_range(0.0, 1.0) = 0.0;\nuniform float blur_amount = 0.0;\nvarying vec4 tint;\nvoid vertex() { tint = COLOR; }\nvoid fragment() {\n    vec4 px = texture(TEXTURE, UV);\n    vec2 d = TEXTURE_PIXEL_SIZE * blur_amount * 8.0;\n    float soft = px.a * 0.24 + 0.19 * (texture(TEXTURE, UV + vec2(d.x, 0)).a + texture(TEXTURE, UV - vec2(d.x, 0)).a + texture(TEXTURE, UV + vec2(0, d.y)).a + texture(TEXTURE, UV - vec2(0, d.y)).a);\n    COLOR = vec4(mix(px.rgb, vec3(1.0), flash_amount), mix(px.a, soft, blur_amount) * tint.a);\n}"
	vanish_white_material = ShaderMaterial.new()
	vanish_white_material.shader = white_shader
	return vanish_white_material


func _vanish_can_prepare_during_attack() -> bool:
	if not vanish_mode_enabled or not vanish_sync_with_attack_end or dead:
		return false
	if combo_next_attack != &"":
		return false
	if zemer_sprite == null or not zemer_sprite.visible or not zemer_sprite.is_playing():
		return false
	# Never interrupt windups, dodges or a chained attack's intermediate sprite.
	if state in [MoveState.FREE, MoveState.DASH_ANTIC, MoveState.PARRY_WAIT, MoveState.DISAPPEAR, MoveState.DISAPPEAR_SPRITE, MoveState.DODGE, MoveState.MOVEMENT_DASH, MoveState.NAIL_PREPARE]:
		return false
	if state in [MoveState.THROW_NAIL, MoveState.PRIMARY_SLASH, MoveState.POGO] or (state == MoveState.BASIC and queued_long_combo):
		return false
	if state == MoveState.HYPER_DASH and hyper_dash_pass_index < 2:
		return false
	if state == MoveState.AIR_KICK and (kick_chain_mode != 0 or airkick_shockwave_pending):
		return false
	# Some actions must physically land before completing. Do not turn
	# Zemer fully white while she's still stuck waiting above the ground.
	if not is_on_floor() and (state in [MoveState.AIR_CUT_QUICK, MoveState.AIR_DESCENT, MoveState.AIR_KICK, MoveState.JUMP_STRIKE, MoveState.AERIAL] or (state == MoveState.SLAM and ground_slam_was_in_air)):
		return false
	if aerial_strike_delay_remaining > 0.0 or airborne_hovering or airborne_impact_frame_held:
		return false
	return true


func _remaining_sprite_animation_seconds() -> float:
	if zemer_sprite == null or zemer_sprite.sprite_frames == null:
		return INF
	var sprite_frames: SpriteFrames = zemer_sprite.sprite_frames
	var anim: StringName = zemer_sprite.animation
	if not sprite_frames.has_animation(anim) or not zemer_sprite.is_playing():
		return INF
	var frame_count: int = sprite_frames.get_frame_count(anim)
	if frame_count <= 0:
		return INF
	var frame_index: int = clampi(zemer_sprite.frame, 0, frame_count - 1)
	var units_remaining: float = sprite_frames.get_frame_duration(anim, frame_index) * (1.0 - clampf(zemer_sprite.frame_progress, 0.0, 1.0))
	for i in range(frame_index + 1, frame_count):
		units_remaining += sprite_frames.get_frame_duration(anim, i)
	var effective_fps: float = absf(sprite_frames.get_animation_speed(anim) * zemer_sprite.speed_scale)
	if effective_fps < 0.001:
		return INF
	return maxf(0.0, units_remaining / effective_fps)


func _cancel_vanish_windup() -> void:
	if not vanish_windup_active:
		return
	vanish_windup_active = false
	vanish_windup_start_seconds = 0.0
	if zemer_sprite != null:
		zemer_sprite.material = vanish_saved_material
		zemer_sprite.modulate = vanish_saved_modulate


func _update_vanish_windup() -> void:
	if state in [MoveState.LONG_WAVE, MoveState.AIR_REENTRY]:
		return
	if not _vanish_can_prepare_during_attack():
		if vanish_windup_active:
			_cancel_vanish_windup()
		return
	var seconds_left: float = _remaining_sprite_animation_seconds()
	var lead: float = maxf(0.01, vanish_flash_duration)
	if seconds_left > lead:
		return
	if not vanish_windup_active:
		vanish_windup_active = true
		vanish_windup_start_seconds = maxf(0.001, seconds_left)
		vanish_saved_material = zemer_sprite.material
		vanish_saved_modulate = zemer_sprite.modulate
		zemer_sprite.material = _get_white_material()
		vanish_white_material.set_shader_parameter("flash_amount", 0.0)
		# Fog expansion and flying particles are timed to end on the same
		# tick as the last animation sprite, not after it.
		# The ring begins when the attack hands off to the vanish effect.
	var progress: float = clampf(1.0 - seconds_left / maxf(0.001, vanish_windup_start_seconds), 0.0, 1.0)
	vanish_white_material.set_shader_parameter("flash_amount", progress)


var vanish_orb: Polygon2D
var vanish_orb_radius := 1.0

func _start_disappear(keep_pose_playing: bool = false, playback_speed: float = 1.0) -> void:
	if dead or state == MoveState.DISAPPEAR or not zemer_sprite.visible:
		return
	_clear_pogo_orb()
	var prepared := vanish_windup_active
	_cancel_vanish_windup()
	vanish_saved_material = zemer_sprite.material
	vanish_saved_modulate = zemer_sprite.modulate
	state = MoveState.DISAPPEAR
	vanish_elapsed = 0.018 if prepared else 0.0
	vanish_playback_speed = playback_speed
	velocity = Vector2.ZERO
	if not keep_pose_playing:
		zemer_sprite.pause()
	zemer_sprite.material = _get_white_material()
	vanish_white_material.set_shader_parameter("flash_amount", 1.0 if prepared else 0.0)
	_disable_all_attack_areas()
	current_attack_area = null
	active_window = -1
	vanish_orb = _make_vanish_orb()
	vanish_orb_radius = vanish_orb.scale.x
	vanish_orb.modulate.a = 0.0


func _make_vanish_orb() -> Polygon2D:
	var orb := Polygon2D.new()
	orb.name = "VanishOrb"
	orb.polygon = PackedVector2Array([Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)])
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode unshaded;
uniform float fill = 0.0;
varying vec2 point;
void vertex() { point = VERTEX; }
void fragment() {
	float r = length(point);
	float rim = exp(-pow(abs(r - 0.76) / 0.095, 2.0));
	float ball = 1.0 - smoothstep(0.48, 0.70, r);
	COLOR = vec4(vec3(1.0), COLOR.a * mix(rim, ball, fill));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	orb.material = mat
	add_child(orb)
	orb.top_level = true
	orb.global_position = global_position + Vector2.UP * 24.0
	orb.z_as_relative = false
	orb.z_index = 26
	var radius := maxf(25.0, vanish_glow_radius * 1.65)
	if body_collision != null and body_collision.shape != null:
		var bounds: Rect2 = body_collision.global_transform * body_collision.shape.get_rect()
		orb.global_position = bounds.get_center()
		radius = maxf(25.0, bounds.size.length() * 0.85)
	orb.scale = Vector2.ONE * radius * 1.35
	return orb


var pogo_orb: Polygon2D
var pogo_orb_size := Vector2.ONE
var pogo_sprite_alpha := 1.0

func _update_pogo_orb() -> void:
	if state != MoveState.POGO or zemer_sprite.frame < 8:
		return
	if not is_instance_valid(pogo_orb):
		pogo_orb = _make_vanish_orb()
		pogo_orb_size = pogo_orb.scale
		pogo_sprite_alpha = zemer_sprite.self_modulate.a
	if body_collision != null and body_collision.shape != null:
		var bounds := body_collision.global_transform * body_collision.shape.get_rect()
		pogo_orb.global_position = bounds.get_center()
	var pose := float(zemer_sprite.frame) + zemer_sprite.frame_progress
	var phase := clampf(pose - 8.0, 0.0, 1.0)
	if pose >= 11.0:
		phase = 1.0 - clampf(pose - 11.0, 0.0, 1.0)
	pogo_orb.scale = pogo_orb_size * lerpf(1.0, 0.015, smoothstep(0.45, 1.0, phase))
	pogo_orb.modulate.a = 1.0 - smoothstep(0.85, 1.0, phase)
	if pose >= 11.0:
		pogo_orb.modulate.a *= smoothstep(0.0, 0.3, phase)
	(pogo_orb.material as ShaderMaterial).set_shader_parameter("fill", smoothstep(0.0, 0.45, phase))
	zemer_sprite.self_modulate.a = pogo_sprite_alpha * (1.0 - smoothstep(0.1, 0.5, phase))


func _clear_pogo_orb() -> void:
	if is_instance_valid(pogo_orb):
		pogo_orb.hide()
		pogo_orb.queue_free()
		pogo_orb = null
		zemer_sprite.self_modulate.a = pogo_sprite_alpha


func _cover_nail_pickup() -> void:
	var orb := _make_vanish_orb()
	orb.global_position = (orb.global_position + flying_nail.global_position) * 0.5
	var radius := maxf(orb.scale.x, orb.global_position.distance_to(flying_nail.global_position) * 2.4)
	orb.scale = Vector2.ONE * radius
	var orb_material := orb.material as ShaderMaterial
	orb_material.set_shader_parameter("fill", 1.0)
	var reveal := orb.create_tween()
	reveal.tween_interval(0.035)
	reveal.tween_property(orb_material, "shader_parameter/fill", 0.0, 0.07)
	reveal.tween_property(orb, "modulate:a", 0.0, 0.08)
	reveal.tween_callback(orb.queue_free)


func _update_disappear_effect(delta: float) -> void:
	var crossing := player_long_combo_active and long_combo_crossing_finished and zemer_sprite.animation == ANIM_LONG_COMBO
	velocity = Vector2(long_combo_vanish_velocity if crossing else 0.0, 0.0)
	vanish_elapsed += delta * vanish_playback_speed
	var t := vanish_elapsed
	vanish_white_material.set_shader_parameter("flash_amount", smoothstep(0.0, 0.028, t))
	vanish_white_material.set_shader_parameter("blur_amount", smoothstep(0.014, 0.048, t))
	zemer_sprite.modulate.a = vanish_saved_modulate.a * (1.0 - smoothstep(0.065, 0.085, t))
	if is_instance_valid(vanish_orb):
		var collapse := smoothstep(0.085, 0.155, t)
		var shrink := lerpf(1.0, 0.008, collapse)
		vanish_orb.modulate.a = smoothstep(0.0, 0.024, t) * (1.0 - smoothstep(0.10, 0.155, t))
		vanish_orb.scale = Vector2.ONE * vanish_orb_radius * shrink
		(vanish_orb.material as ShaderMaterial).set_shader_parameter("fill", smoothstep(0.048, 0.068, t))
	if t >= (LONG_COMBO_DASH_VANISH_TIME if crossing else 0.155):
		var arrival := after_departure
		_finish_disappear()
		zemer_sprite.hide()
		disappear_hidden_gravity_locked = true
		if arrival.is_valid():
			arrival.call()
			return
		if combo_next_attack != &"":
			var next := combo_next_attack
			combo_next_attack = &""
			_perform_attack_request(next)


func _finish_disappear() -> void:
	long_combo_vanish_velocity = 0.0
	after_departure = Callable()
	if is_instance_valid(vanish_orb):
		vanish_orb.queue_free()
		vanish_orb = null
	vanish_white_material.set_shader_parameter("blur_amount", 0.0)
	vanish_windup_active = false
	vanish_windup_start_seconds = 0.0
	zemer_sprite.visible = true
	zemer_sprite.material = vanish_saved_material
	zemer_sprite.modulate = vanish_saved_modulate
	vanish_phase = 0
	vanish_elapsed = 0.0
	state = MoveState.FREE
	velocity.x = 0.0
	idle_still_time = 0.0



func _is_vanished() -> bool:
	return zemer_sprite != null and not zemer_sprite.visible


func _reveal_from_disappearance(duration: float = 0.14) -> void:
	manual_vanish_wait = false
	if zemer_sprite == null:
		return
	# Only the visible return unlocks gravity after X, never teleporting.
	disappear_hidden_gravity_locked = false
	if vanish_windup_active:
		_cancel_vanish_windup()
	if state == MoveState.DISAPPEAR:
		_finish_disappear()
	elif not zemer_sprite.visible:
		_spawn_vanish_fog(true, duration)
		zemer_sprite.visible = true
		zemer_sprite.modulate = Color(1.0, 1.0, 1.0, FLOW_ALPHA if flow_mode_enabled else 1.0)


const REENTRY_MOVES := [&"air_wave_landing", &"air_cut_landing", &"aerial_combo", &"counterattack", &"large_wave", &"small_wave_ground", &"basic", &"hypercut", &"estocada", &"slam", &"dashingattacks", &"dodge", &"counter", &"hyper_dash", &"thrust"]
var after_departure := Callable()

func _depart_for_air_attack(arrive: Callable, playback_speed: float = 1.0) -> void:
	if not zemer_sprite.visible:
		arrive.call()
		return
	_start_disappear(false, playback_speed)
	after_departure = arrive


const WAVE_REENTRIES := [&"small_wave_ground", &"air_wave_landing", &"large_wave", &"kick_wave"]
const WAVE_SPAWN_DISTANCE := 450.0
const WAVE_RETREAT_DISTANCE := 180.0
var pogo_bounced := false
var pogo_enemy_centers: Dictionary[int, Vector2] = {}
var pogo_previous_center := Vector2.ZERO
var manual_air_diving := false
var manual_wave_facing := 1.0

func _manual_air_arrival(move: StringName, original_facing: float, travel: float) -> void:
	_lift_for_long_combo(reentry_height)
	var spawn := global_position
	var approach := -travel if move in WAVE_REENTRIES else travel
	_arrive_for_reentry(move, ANIM_AIR_DESCENT, spawn, spawn.x + travel * reentry_height * 0.65, approach, true)
	manual_wave_facing = original_facing
	manual_air_diving = true

func _start_playable_wave_dive(move: StringName, direction: float) -> bool:
	if not _has_animation(ANIM_AIR_DESCENT):
		return false
	var aim := facing if is_zero_approx(direction) else direction
	var next := &"large_wave" if move == &"large_wave_dive" else &"air_wave_landing"
	var feet := global_position + Vector2.DOWN * (_nail_body_bottom_extent() - 8.0)
	var floor_hit := _nail_followup_surface(feet, feet + Vector2.DOWN * 6000.0, true)
	if floor_hit.is_empty():
		return false
	var floor_point: Vector2 = floor_hit["position"]
	var lift := maxf(0.0, reentry_height - (floor_point.y - feet.y))
	if lift > 1.0:
		_depart_for_air_attack(_arrive_for_playable_wave_dive.bind(next, aim, lift), 1.6)
	else:
		_arrive_for_playable_wave_dive(next, aim, 0.0)
	return true


func _arrive_for_playable_wave_dive(next: StringName, aim: float, lift: float) -> void:
	if lift > 0.0:
		_lift_for_long_combo(lift)
	var spawn := global_position
	_arrive_for_reentry(next, ANIM_AIR_DESCENT, spawn, spawn.x - aim * reentry_height * 0.65, -aim, true)
	manual_wave_facing = aim
	manual_air_diving = true


func _start_playable_air_cut_chase() -> bool:
	if not _has_animation(ANIM_AIR_DESCENT) or not _has_animation(ANIM_QUICK_AIRATTACK):
		return false
	_begin_action(MoveState.AIR_CUT_CHASE, ANIM_AIR_DESCENT)
	var nearest := _find_long_combo_air_target()
	air_cut_target = nearest
	air_cut_destination = get_global_mouse_position()
	if is_instance_valid(nearest):
		air_cut_destination = nearest.global_position
	velocity = Vector2.ZERO
	zemer_sprite.set_frame_and_progress(zemer_sprite.sprite_frames.get_frame_count(ANIM_AIR_DESCENT) - 1, 0.0)
	zemer_sprite.pause()
	return true


func _update_playable_air_cut_chase(delta: float) -> void:
	current_action_time += delta
	if is_instance_valid(air_cut_target) and air_cut_target.get("dead") != true:
		var hurtbox := _damage_shape(air_cut_target)
		air_cut_destination = air_cut_target.global_position
		if hurtbox != null and hurtbox.shape != null:
			air_cut_destination = (hurtbox.global_transform * hurtbox.shape.get_rect()).get_center()
	var offset := air_cut_destination - global_position
	var direction := offset.normalized()
	if not is_zero_approx(direction.x):
		facing = signf(direction.x)
		_apply_facing()
	var distance := maxf(0.0, offset.length() - (62.0 if is_instance_valid(air_cut_target) else 4.0))
	var travel := minf(nail_followup_travel_speed * delta, distance)
	var collision := move_and_collide(direction * travel) if travel > 0.0 else null
	if collision == null and travel < distance and current_action_time < 0.8:
		return
	_spawn_vanish_fog(false, nail_teleport_fog_time)
	if is_instance_valid(air_cut_target) and offset.length() <= 180.0 and collision == null:
		# Close the final few pixels through the flash, clamped by the terrain sweep.
		# Stay on the near side so the landing cut still faces the target.
		move_and_collide(direction * 18.0)
	_begin_action(MoveState.AIR_CUT_ARRIVAL, ANIM_QUICK_AIRATTACK, playable_landing_cut_damage)
	_set_scripted_hits([{"first": 1, "last": 2, "shape": descent_hitbox_name.to_lower()}])
	_spawn_vanish_fog(true, nail_teleport_fog_time)
	velocity = Vector2.ZERO


var reentry_followup: StringName = &""
var reentry_focus_paid := false
@export_range(245.0, 450.0, 5.0) var reentry_height := 300.0
var reentry_landing_x := 0.0
var reentry_dash_velocity := Vector2.ZERO
var vanish_ghost_shader: Shader


func _start_air_reentry(move: StringName, target: Vector2) -> bool:
	if not _can_afford_focus(move):
		return false
	if move != &"" and (move not in REENTRY_MOVES or not is_on_floor()):
		return false
	var animation := ANIM_AIR_KICK if move in [&"", &"dodge", &"counter", &"aerial_combo"] else ANIM_AIR_DESCENT
	if not _has_animation(animation):
		return false
	var side := signf(target.x - global_position.x)
	if is_zero_approx(side):
		side = facing
	for approach in [side, -side]:
		var wave_entry := move in WAVE_REENTRIES
		var spacing := WAVE_SPAWN_DISTANCE + WAVE_RETREAT_DISTANCE if wave_entry else 135.0
		var landing_hint := Vector2(target.x - approach * spacing, global_position.y)
		var floor_hit := _nail_find_landing_target(landing_hint)
		if floor_hit.is_empty():
			continue
		var landing: Vector2 = floor_hit["position"]
		if (move != &"" or is_on_floor()) and absf(landing.y - global_position.y) > 150.0:
			continue
		var spawn_offset := WAVE_RETREAT_DISTANCE if wave_entry else -125.0
		var spawn := landing + Vector2(approach * spawn_offset, -reentry_height)
		var from := Transform2D(global_rotation, global_scale, global_skew, spawn)
		if test_move(from, Vector2.ZERO) or not test_move(from, landing - spawn + Vector2.DOWN * 16.0):
			continue
		_change_focus(-_focus_cost(move))
		_depart_for_air_attack(_arrive_for_reentry.bind(move, animation, spawn, landing.x, approach, true))
		return true
	return false


func _arrive_for_reentry(move: StringName, animation: StringName, spawn: Vector2, landing_x: float, approach: float, focus_paid := false) -> void:
	global_position = spawn
	facing = -approach if move in WAVE_REENTRIES else approach
	_begin_action(MoveState.AIR_REENTRY, animation)
	reentry_followup = move
	reentry_focus_paid = focus_paid
	reentry_landing_x = landing_x
	var speed := chained_kick_landing_down_speed
	if register_as_player:
		speed *= PLAYER_AIRATTACK_SPEED_MULTIPLIER if move == &"air_cut_landing" else PLAYER_REENTRY_DIVE_SPEED_MULTIPLIER
		if move == &"rage_landing":
			speed *= 1.55
	reentry_dash_velocity = Vector2((landing_x - spawn.x) / reentry_height, 1.0) * speed
	velocity = Vector2.ZERO


func _finish_air_reentry() -> void:
	var next := reentry_followup
	reentry_followup = &""
	var already_paid := reentry_focus_paid
	reentry_focus_paid = false
	velocity = Vector2.ZERO
	state = MoveState.FREE
	var manual_landing := manual_air_diving
	manual_air_diving = false
	starting_reentry_followup = true
	_play_reentry_followup(next, already_paid, manual_landing)
	starting_reentry_followup = false


func _play_reentry_followup(next: StringName, already_paid: bool, manual_landing: bool) -> void:
	if next == &"long_combo_landing":
		_start_airattack_after_landing(true)
		return
	if next == &"rage_landing":
		rage_landed = true
		_start_airattack_after_landing()
		return
	if manual_landing and next in WAVE_REENTRIES:
		facing = manual_wave_facing
		_apply_facing()
	if next == &"kick_wave" and not ai_enabled:
		facing = manual_wave_facing
		_apply_facing()
		_start_shockwave_attack(true)
		return
	if next in WAVE_REENTRIES and not manual_landing:
		var target_x := ai_target.global_position.x if ai_enabled and is_instance_valid(ai_target) else get_global_mouse_position().x
		var toward := signf(target_x - global_position.x)
		facing = toward if toward != 0.0 else -facing
		_apply_facing()
		if next == &"kick_wave":
			_start_shockwave_attack(true)
			return
	if next != &"":
		var started := _execute_attack_request(next) if already_paid else _perform_attack_request(next)
		if started:
			return
	_end_action()


func apply_rest_loadout(loadout) -> void:
	if flow_echo_enabled:
		_set_flow_echo_mode(false)
	if rest_loadout != null and rest_loadout.companion != loadout.companion:
		_discard_flow_echo_attack()
		if is_instance_valid(flow_echo_rescue):
			_fade_flow_echo(flow_echo_rescue)
			flow_echo_rescue = null
		_clear_reflection_arrival()
		rest_companion_cooldown = 1.4
	rest_loadout = loadout


func loadout_focus_cost(move: String) -> int:
	return int(FOCUS_COSTS.get(StringName(move), 0))


func loadout_preview(move: StringName) -> Dictionary:
	var clip := move
	var sprite := zemer_sprite
	match move:
		&"throw_nail": clip = ANIM_THROW_NAIL
		&"large_wave", &"large_wave_dive": clip = ANIM_LARGE_SHOCKWAVE
		&"air_wave_dive": clip = ANIM_SHOCKWAVE
		&"long_combo": clip = ANIM_LONG_COMBO
		&"small_wave": clip = ANIM_SHOCKWAVE_GROUND
		&"primary_slash": clip = PRIMARY_SLASHES[0]
		&"thrust": clip = ANIM_THRUST
		&"aerial_combo": clip = ANIM_AERIAL
		&"air_cut_dive", &"air_cut_chase": clip = ANIM_QUICK_AIRATTACK
		&"hyper_dash": clip = ANIM_BOSS_HYPER_DASH
		&"air_kick": clip = ANIM_AIR_KICK
		&"petal_guard":
			var area := attack_areas.get("bigcut") as Area2D
			if area != null:
				for child in area.get_children():
					if child is AnimatedSprite2D and child.sprite_frames != null:
						sprite = child
						clip = child.animation
						break
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(clip):
		return {}
	return {"frames": sprite.sprite_frames, "clip": clip}


func _binding_held(action: int) -> bool:
	return rest_loadout.held(action) if rest_loadout != null else (Input.is_physical_key_pressed(action) if action > 0 else Input.is_mouse_button_pressed(-action))


func _can_companion_target(enemy: Node2D) -> bool:
	return is_instance_valid(enemy) and enemy.get("dead") != true and (not enemy.has_method(&"can_be_targeted_by_companion") or enemy.can_be_targeted_by_companion())


func _update_rest_companion(delta: float) -> void:
	if rest_loadout == null or not register_as_player or ai_enabled or dead or not controls_enabled:
		_clear_reflection_arrival()
		return
	rest_companion_cooldown = maxf(0.0, rest_companion_cooldown - delta)
	if rest_loadout.companion != "reflection":
		return
	if is_instance_valid(reflection_arrival):
		if not _can_companion_target(reflection_target):
			_clear_reflection_arrival()
			return
		reflection_windup -= delta
		if reflection_windup <= 0.0:
			var enemy := reflection_target
			var origin := reflection_arrival.global_position
			_clear_reflection_arrival()
			if not _is_vanished():
				var aim := reflection_aim if reflection_move == &"dive" else enemy.global_position
				_spawn_rest_companion_attack(enemy, reflection_move, aim, origin, true)
		return
	if rest_companion_cooldown > 0.0 or not flow_echoes.is_empty() or _is_vanished():
		return
	rest_companion_cooldown = flow_echo_random.randf_range(2.8, 4.8)
	var target := _find_nail_lock_target(true)
	if not is_instance_valid(target) or target.global_position.distance_to(global_position) > 720.0:
		rest_companion_cooldown = 0.6
		return
	var attack := _plan_rest_companion_attack(target.global_position, false)
	if attack.is_empty():
		return
	reflection_move = attack.kind
	reflection_aim = target.global_position
	reflection_target = target
	reflection_windup = 0.48
	_show_reflection_arrival(attack.origin)


func _plan_rest_companion_attack(aim: Vector2, airborne_only: bool) -> Dictionary:
	var air_moves: Array[StringName] = [&"air_slash", &"aerial", &"dive", &"nail"]
	var kinds := air_moves.duplicate()
	if not airborne_only:
		kinds.append_array([&"basic", &"counter_slash", &"thrust", &"dash", &"hypercut", &"slam", &"small", &"large", &"long", &"hyper_dash", &"spin"])
	kinds.erase(rest_companion_last_attack)
	air_moves.erase(rest_companion_last_attack)
	var prefer_air: bool = rest_loadout.companion == "reflection" and flow_echo_random.randf() < 0.5
	var floor_offset := _flow_echo_floor_offset()
	while not kinds.is_empty():
		var choices := air_moves if prefer_air and not air_moves.is_empty() else kinds
		var kind: StringName = choices[flow_echo_random.randi_range(0, choices.size() - 1)]
		kinds.erase(kind)
		air_moves.erase(kind)
		var side := signf(global_position.x - aim.x)
		if is_zero_approx(side):
			side = -facing
		if rest_loadout.companion == "reflection" and flow_echo_random.randf() < 0.45:
			side = -side
		for approach in [side, -side]:
			var origin := aim + Vector2(approach * 125.0, -62.0)
			if kind == &"dive":
				var ground := _nail_followup_surface(aim + Vector2.UP * 45.0, aim + Vector2.DOWN * 440.0, true)
				if ground.is_empty():
					break
				var landing: Vector2 = ground.position
				var height := flow_echo_random.randf_range(155.0, 225.0)
				origin = landing + Vector2(approach * height, -height - floor_offset)
				if not _flow_echo_diagonal_landing(origin, -approach, floor_offset).is_finite():
					continue
			elif kind in [&"air_slash", &"aerial", &"nail"]:
				origin.x = aim.x + approach * (65.0 if kind == &"air_slash" else 155.0)
				if not _nail_followup_surface(origin, aim).is_empty():
					continue
			else:
				var floor := _nail_followup_surface(origin + Vector2.UP * 100.0, origin + Vector2.DOWN * 390.0, true)
				if floor.is_empty():
					continue
				origin.y = float(floor.position.y) - floor_offset
				if not _nail_followup_surface(origin, aim).is_empty():
					continue
			rest_companion_last_attack = kind
			return {"kind": kind, "origin": origin}
	return {}


func _flow_echo_diagonal_landing(origin: Vector2, side: float, floor_offset: float) -> Vector2:
	var foot := origin + Vector2.DOWN * floor_offset
	var landing := _nail_followup_surface(foot, foot + Vector2(side, 1.0) * 900.0)
	if landing.is_empty() or (landing.normal as Vector2).y >= -0.5:
		return Vector2.INF
	var point: Vector2 = landing.position
	return point - Vector2.DOWN * floor_offset if point.y - foot.y >= 15.0 else Vector2.INF


func _show_reflection_arrival(point: Vector2) -> void:
	var ring := Node2D.new()
	ring.name = "ReflectionArrival"
	ring.top_level = true
	ring.z_as_relative = false
	ring.z_index = 25
	add_child(ring)
	ring.global_position = point
	ring.modulate.a = 0.0
	ring.scale *= 1.12
	reflection_arrival = ring
	for index in 31:
		var angle := TAU * (float(index) + flow_echo_random.randf_range(-0.35, 0.35)) / 31.0
		var radius := flow_echo_random.randf_range(0.56, 1.24)
		var grain := Polygon2D.new()
		var petal := index % 3 == 0
		grain.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(-1, -2), Vector2(4, -1), Vector2(2, 2)]) if petal else PackedVector2Array([Vector2(0, -2), Vector2(1.4, 0), Vector2(0, 2), Vector2(-1.4, 0)])
		grain.color = Color.WHITE
		grain.antialiased = true
		grain.position = Vector2(cos(angle) * 57.0, sin(angle) * 73.0) * radius
		grain.rotation = angle + flow_echo_random.randf_range(-0.65, 0.65)
		ring.add_child(grain)
	var form := ring.create_tween().set_parallel()
	form.tween_property(ring, "modulate:a", 1.0, 0.34)
	form.tween_property(ring, "scale", Vector2.ONE * 0.76, 0.48).set_trans(Tween.TRANS_SINE)
	form.tween_property(ring, "rotation", 0.14, 0.48)


func _clear_reflection_arrival() -> void:
	if is_instance_valid(reflection_arrival):
		reflection_arrival.queue_free()
	reflection_arrival = null
	reflection_target = null


func _rest_echo_available() -> bool:
	return rest_loadout != null and rest_loadout.companion == "echo" and rest_companion_cooldown <= 0.0


func _assist_with_rest_echo(target: Node2D) -> void:
	if not _rest_echo_available() or not _can_companion_target(target) or not flow_echoes.is_empty() or is_instance_valid(flow_echo_rescue):
		return
	if target.global_position.distance_to(global_position) > 300.0:
		return
	var aim := target.global_position
	var attack := _plan_rest_companion_attack(aim, not is_on_floor())
	if attack.is_empty():
		return
	rest_companion_cooldown = 5.5
	_spawn_rest_companion_attack(target, attack.kind, aim, attack.origin)


func _spawn_rest_companion_attack(target: Node2D, kind: StringName, aim: Vector2, origin: Vector2, reflection := false) -> void:
	var count := flow_echoes.size()
	_spawn_flow_echo_followup(kind, aim, null, origin, reflection)
	if flow_echoes.size() > count:
		flow_echoes.back()["target"] = target


func _update_player_afterimages(delta: float) -> void:
	if not register_as_player or ai_enabled or dead or _is_vanished():
		return
	player_afterimage_remaining = maxf(0.0, player_afterimage_remaining - delta)
	flow_petal_remaining = maxf(0.0, flow_petal_remaining - delta)
	if flow_echo_enabled:
		_update_flow_echo_followup()
		var guard_active := _petal_guard_active()
		if not guard_active:
			flow_echo_guard_replayed = false
		var fresh_attack := flow_echo_seen_action != action_generation
		flow_echo_seen_action = action_generation
		var offensive := state not in [MoveState.FREE, MoveState.HEAL, MoveState.NAIL_PREPARE,
			MoveState.PARRY_WAIT, MoveState.PARRY_COUNTER, MoveState.MOVEMENT_DASH, MoveState.DODGE,
			MoveState.SHOCKWAVE, MoveState.LARGE_SHOCKWAVE, MoveState.AIR_WAVE_PREPARE, MoveState.AIR_WAVE_DASH,
			MoveState.LONG_WAVE, MoveState.SLAM, MoveState.THROW_NAIL]
		if fresh_attack and state == MoveState.PRIMARY_SLASH and primary_combo_step > 0:
			var reply := &"sweep" if primary_combo_step == 1 else &"slash"
			_queue_flow_echo_followup(reply, _flow_echo_forward_target(facing))
			_update_flow_echo_followup()
		elif fresh_attack and state == MoveState.POGO:
			_start_flow_echo_pogo_reply()
		elif fresh_attack and offensive:
			_spawn_flow_echo(0)
		elif guard_active and not flow_echo_guard_replayed and flow_echoes.is_empty() and not is_instance_valid(flow_echo_rescue):
			_spawn_flow_echo()
		if not flow_echoes.is_empty() and guard_active:
			flow_echo_guard_replayed = true
	if not flow_mode_enabled and not flow_echo_enabled and action_generation != attack_still_generation:
		if _is_attacking() and state not in [MoveState.HEAL, MoveState.DISAPPEAR, MoveState.DISAPPEAR_SPRITE, MoveState.NAIL_PREPARE] and zemer_sprite.frame >= 2:
			attack_still_generation = action_generation
			_spawn_vanish_ghost(self, 0.24, 0.26, Vector2(-facing * 30.0, -5.0), zemer_sprite, true)
	if player_afterimage_remaining > 0.0:
		return
	if state == MoveState.NAIL_AIRATTACK and not flow_echo_enabled:
		return
	if flow_mode_enabled or flow_echo_enabled:
		var stationary := velocity.length_squared() < 3600.0
		var drift := Vector2(-facing * 92.0, -10.0) if stationary else Vector2.ZERO
		_spawn_vanish_ghost(self, FLOW_TRAIL_LIFETIME, FLOW_ALPHA, drift)
		if flow_petal_remaining <= 0.0:
			_spawn_flow_echo_petals(zemer_sprite, facing)
		player_afterimage_remaining = FLOW_TRAIL_INTERVAL
		return
	if state == MoveState.HEAL:
		return
	var bonus := _low_health_bonus_percent()
	var burst := state in [MoveState.MOVEMENT_DASH, MoveState.HYPER_DASH, MoveState.AIR_CUT_CHASE, MoveState.ESTOCADA]
	var moving := velocity.length_squared() > 3600.0
	var attacking := state != MoveState.FREE and _is_attacking() and zemer_sprite.is_playing()
	if not (burst and moving or bonus >= 25 and attacking or bonus >= 40 and moving):
		return
	var intensity: float = bonus / 55.0
	_spawn_vanish_ghost(self, lerpf(0.10, 0.15, intensity), lerpf(0.22, 0.48, intensity))
	player_afterimage_remaining = lerpf(0.065, 0.038, intensity)


func _set_flow_echo_mode(enabled: bool) -> void:
	if flow_echo_enabled == enabled:
		return
	flow_echo_enabled = enabled
	flow_echo_seen_action = -1 if enabled else action_generation
	flow_echo_guard_replayed = false
	player_afterimage_remaining = 0.0
	if not enabled:
		flow_echo_followup.clear()
		flow_echo_guard_frame = -1
		if is_instance_valid(flow_echo_rescue):
			flow_echo_rescue.queue_free()
		flow_echo_rescue = null
		for echo in flow_echoes:
			_fade_flow_echo(echo.sprite)
		flow_echoes.clear()
		for nail in flow_echo_nails:
			if is_instance_valid(nail.area):
				nail.area.queue_free()
		flow_echo_nails.clear()
	flow_echo_mode_changed.emit(enabled)


func _flow_echo_forward_target(side: float) -> Vector2:
	return global_position + Vector2(side * 450.0, -12.0)


func _queue_flow_echo_followup(kind: StringName, aim: Vector2) -> void:
	if not flow_echo_enabled or dead:
		return
	if flow_echo_followup.get("kind", &"") == &"counter" and kind != &"counter":
		return
	flow_echo_followup = {"kind": kind, "aim": aim, "expires": flow_combat_time + 0.65}


func _update_flow_echo_followup() -> void:
	if flow_echo_followup.is_empty():
		return
	var kind: StringName = flow_echo_followup.kind
	if kind != &"counter" and flow_combat_time > float(flow_echo_followup.expires):
		flow_echo_followup.clear()
		return
	if is_instance_valid(flow_echo_rescue):
		return
	if not flow_echoes.is_empty():
		var attack: Dictionary = flow_echoes.back()
		if kind != &"counter" or attack.connected or attack.cast_done:
			return
		_discard_flow_echo_attack()
	var aim: Vector2 = flow_echo_followup.aim
	flow_echo_followup.clear()
	_spawn_flow_echo_followup(kind, aim)


func _discard_flow_echo_attack() -> void:
	for attack in flow_echoes:
		var sprite := attack.sprite as AnimatedSprite2D
		if is_instance_valid(sprite):
			sprite.hide()
			sprite.queue_free()
	flow_echoes.clear()


func _start_flow_echo_pogo_reply() -> void:
	if not flow_echoes.is_empty() or is_instance_valid(flow_echo_rescue):
		return
	if flow_echo_random.randf() >= FLOW_ECHO_POGO_VARIATION_CHANCE:
		_spawn_flow_echo(0)
		return
	var enemy := _find_long_combo_air_target()
	var aim := enemy.global_position if is_instance_valid(enemy) else _flow_echo_forward_target(facing)
	var kind := &"dive" if flow_echo_random.randf() < 0.65 else &"thrust"
	_spawn_flow_echo_followup(kind, aim)


func _continue_flow_echo(echo: Dictionary, sprite: AnimatedSprite2D) -> bool:
	if not flow_echo_enabled or not echo.get("may_chain", false) or not (echo.connected or echo.cast_done):
		return false
	if flow_echo_followup.get("kind", &"") == &"counter":
		var aim: Vector2 = flow_echo_followup.aim
		flow_echo_followup.clear()
		_spawn_flow_echo_followup(&"counter", aim, sprite)
		return true
	var enemy := _find_long_combo_air_target()
	if not is_instance_valid(enemy):
		return false
	var aim := enemy.global_position
	var distance := absf(aim.x - sprite.global_position.x)
	var kind := &"thrust" if distance > 95.0 else &"sweep"
	if distance > 235.0:
		kind = &"small" if echo.cast.get("kind", &"") == &"large" else &"large"
	_spawn_flow_echo_followup(kind, aim, sprite)
	return true


func _spawn_flow_echo_followup(kind: StringName, aim: Vector2, existing: AnimatedSprite2D = null,
		origin_override := Vector2.INF, is_reflection := false) -> void:
	var starts_from_previous_attack := is_instance_valid(existing)
	var origin := existing.global_position if starts_from_previous_attack else zemer_sprite.global_position
	if origin_override.is_finite():
		origin = origin_override
	var floor_offset := _flow_echo_floor_offset()
	var ground_only := kind in [&"counter", &"thrust", &"basic", &"sweep", &"dash", &"hypercut", &"slam", &"small", &"large", &"long", &"hyper_dash", &"spin"] if origin_override.is_finite() else kind in [&"counter", &"thrust"]
	if ground_only:
		var floor := _flow_echo_support(origin, floor_offset)
		if floor.is_empty():
			kind = &"air_slash"
			ground_only = false
		else:
			origin.y = float(floor.position.y) - floor_offset
	var clip: StringName
	var release: int
	var faces_right: bool
	var hit_end := -1
	var hitbox := ""
	var swing_frames := PackedInt32Array()
	var replay_state := -1
	var boss_damage := 0
	match kind:
		&"counter_slash":
			clip = &"counterattack"
			release = 1
			swing_frames = PackedInt32Array([1])
			faces_right = counter_sprite_faces_right
			hitbox = "counter"
			boss_damage = counter_damage
		&"basic":
			var slash_index := flow_echo_random.randi_range(0, PRIMARY_SLASHES.size() - 1)
			clip = PRIMARY_SLASHES[slash_index]
			release = PRIMARY_HIT_FRAMES[slash_index].x
			hit_end = PRIMARY_HIT_FRAMES[slash_index].y
			faces_right = combo_sprite_faces_right
			hitbox = "attackcombo"
			boss_damage = basic_damage
		&"dash":
			clip = ANIM_DASH
			release = 4
			swing_frames = PackedInt32Array([4, 12])
			faces_right = dash_combo_sprite_faces_right
			hitbox = "attackthendissapear"
			boss_damage = dash_damage
		&"hyper_dash":
			clip = ANIM_BOSS_HYPER_DASH
			release = HYPER_DASH_HOLD_FRAME
			swing_frames = PackedInt32Array([HYPER_DASH_HOLD_FRAME])
			faces_right = hyper_dash_corrected_sprite_faces_right
			hitbox = "attackthendissapear"
			boss_damage = hyper_dash_damage
		&"long":
			clip = ANIM_LONG_COMBO
			release = 5
			swing_frames = PackedInt32Array([5, 8, 11])
			faces_right = long_combo_sprite_faces_right
			hitbox = "attackcombo"
			boss_damage = basic_damage
		&"spin":
			clip = &"spinattack"
			release = 3
			swing_frames = PackedInt32Array([3, 8, 11, 14, 16, 19, 23])
			faces_right = combo_sprite_faces_right
			hitbox = "counter"
			boss_damage = dash_damage
		&"hypercut":
			clip = ANIM_HYPERCUT
			release = hypercut_hit_frame
			swing_frames = PackedInt32Array([release])
			faces_right = hypercut_sprite_faces_right_corrected
			hitbox = "hypercut"
			replay_state = MoveState.HYPERCUT
			boss_damage = hypercut_damage
		&"slam":
			clip = ANIM_STAB if _has_animation(ANIM_STAB) else ANIM_SLAM
			release = slam_impact_frame
			faces_right = slam_sprite_faces_right
		&"aerial":
			clip = ANIM_AERIAL
			release = 6
			swing_frames = PackedInt32Array([6, 10])
			faces_right = false
			hitbox = aerial_slash_hitbox_name.to_lower()
			replay_state = MoveState.AERIAL
			boss_damage = aerial_damage
		&"large":
			clip = ANIM_LARGE_SHOCKWAVE
			release = _active_large_wave_release_frame()
			faces_right = large_shockwave_cast_faces_right
		&"small":
			var on_ground := ground_only if origin_override.is_finite() else is_on_floor()
			clip = ANIM_SHOCKWAVE_GROUND if on_ground else ANIM_SHOCKWAVE
			release = ground_wave_frame3_corrected if on_ground else shockwave_release_frame
			faces_right = ground_wave_variation_corrected_faces_right if on_ground else airshockwave_sprite_faces_right_corrected
		&"nail":
			clip = ANIM_THROW_NAIL
			release = nail_throw_frame
			faces_right = nail_throw_sprite_faces_right
		&"dive":
			clip = ANIM_AIR_KICK
			release = kick_launch_frame
			faces_right = kick_sprite_faces_right
		&"counter", &"thrust":
			clip = ANIM_ESTOCADA
			release = estocada_hit_frame
			faces_right = estocada_sprite_faces_right
		&"air_slash":
			clip = ANIM_QUICK_AIRATTACK
			release = 1
			hit_end = 2
			faces_right = descent_sprite_faces_right
		&"sweep", &"slash":
			var combo := 2 if kind == &"sweep" else 0
			clip = PRIMARY_SLASHES[combo]
			release = PRIMARY_HIT_FRAMES[combo].x
			hit_end = PRIMARY_HIT_FRAMES[combo].y
			faces_right = combo_sprite_faces_right
		_:
			return
	if not _has_animation(clip):
		return
	var frames := zemer_sprite.sprite_frames.get_frame_count(clip)
	release = clampi(release, 0, frames - 1)
	var first_frame := 0
	var side := signf(aim.x - origin.x)
	if is_zero_approx(side):
		side = facing
	var ghost := existing
	if is_instance_valid(ghost):
		for child in ghost.get_children():
			if child is CanvasItem:
				child.hide()
			child.queue_free()
		ghost.animation = clip
		ghost.set_frame_and_progress(first_frame, 0.0)
	else:
		ghost = _make_flow_echo_sprite(clip, first_frame)
		ghost.name = "ZemerReflection" if is_reflection else "ZemerComboEcho"
		if is_reflection:
			ghost.modulate.a = 0.86
			_apply_vanish_ghost_glow(ghost)
	ghost.offset = sprite_original_offset
	ghost.global_position = origin
	var mirrored := side != facing
	ghost.flip_h = side < 0.0 if faces_right else side > 0.0
	var cast := {}
	var shapes: Array[Dictionary] = []
	var slash := {}
	var damage := 0
	var motion := Vector2.ZERO
	var lunge_left := 0.0
	var reposition := 0.0
	var dive_target := Vector2.INF
	var target_range := absf(aim.x - origin.x)
	if starts_from_previous_attack and kind != &"dive" and _has_animation(ANIM_MOVEMENT_DASH):
		reposition = clampf(target_range - 145.0, 0.0, FLOW_ECHO_REPOSITION_DISTANCE)
		if reposition < 38.0:
			reposition = 0.0
	if kind == &"dive":
		dive_target = _flow_echo_diagonal_landing(origin, side, floor_offset)
		if not dive_target.is_finite():
			if is_reflection:
				ghost.queue_free()
			else:
				_spawn_flow_echo_followup(&"thrust", aim, ghost)
			return
		var area := attack_areas.get("aerialcut") as Area2D
		if is_instance_valid(area):
			for child in area.get_children():
				_capture_echo_shape(child as CollisionShape2D, shapes, zemer_sprite.global_position)
		if mirrored:
			var mirror := Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2.ZERO)
			for blade in shapes:
				blade.pose = mirror * (blade.pose as Transform2D)
		hit_end = frames - 1
		damage = aerial_damage
		cast = {"kind": "ground", "frame": release, "after_landing": true}
	elif kind == &"slam":
		cast = {"kind": "ground", "frame": release}
	elif not hitbox.is_empty():
		var area := attack_areas.get(hitbox) as Area2D
		if is_instance_valid(area):
			for child in area.get_children():
				_capture_echo_shape(child as CollisionShape2D, shapes, zemer_sprite.global_position)
		else:
			_capture_echo_shape(slash_hitboxes.get(hitbox) as CollisionShape2D, shapes, zemer_sprite.global_position)
		if replay_state >= 0:
			slash = _copy_flow_echo_slash(ghost, frames, replay_state)
		if mirrored:
			var mirror := Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2.ZERO)
			for blade in shapes:
				blade.pose = mirror * (blade.pose as Transform2D)
			if not slash.is_empty():
				var art := slash.sprite as AnimatedSprite2D
				art.transform = mirror * art.transform
		damage = boss_damage
		if kind in [&"dash", &"hyper_dash", &"long", &"aerial"]:
			lunge_left = minf(target_range + 55.0, FLOW_ECHO_LUNGE_DISTANCE)
	elif kind in [&"counter", &"thrust"]:
		var area := attack_areas.get("estocada") as Area2D
		if is_instance_valid(area):
			for child in area.get_children():
				_capture_echo_shape(child as CollisionShape2D, shapes, zemer_sprite.global_position)
		slash = _copy_flow_echo_slash(ghost, frames, MoveState.ESTOCADA)
		if mirrored:
			var mirror := Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2.ZERO)
			for blade in shapes:
				blade.pose = mirror * (blade.pose as Transform2D)
			if not slash.is_empty():
				var art := slash.sprite as AnimatedSprite2D
				art.transform = mirror * art.transform
		damage = estocada_damage if origin_override.is_finite() else playable_estocada_damage
		hit_end = release + 3
		lunge_left = clampf((target_range - reposition) * 0.78, 0.0, FLOW_ECHO_LUNGE_DISTANCE)
	elif kind in [&"sweep", &"slash", &"air_slash"]:
		var slash_hitbox := descent_hitbox_name.to_lower() if kind == &"air_slash" else "attackcombo"
		_capture_echo_shape(slash_hitboxes.get(slash_hitbox) as CollisionShape2D, shapes, zemer_sprite.global_position)
		if mirrored:
			var mirror := Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2.ZERO)
			for blade in shapes:
				blade.pose = mirror * (blade.pose as Transform2D)
		damage = aerial_damage if kind == &"air_slash" else basic_damage
		if origin_override.is_finite() or starts_from_previous_attack or not is_zero_approx(_held_horizontal_direction()) or absf(velocity.x) > 60.0:
			lunge_left = clampf(target_range - reposition - 32.0, 0.0, FLOW_ECHO_LUNGE_DISTANCE)
	else:
		cast = {"kind": kind, "frame": release, "aim": aim, "quick": kind == &"small" and (ground_only or is_on_floor())}
		# Give the answering shot a different origin without moving Ze'mer.
		var lane_offset := Vector2(-side * 28.0, 0.0)
		if not origin_override.is_finite() and not starts_from_previous_attack and _nail_followup_surface(global_position, global_position + lane_offset).is_empty():
			ghost.global_position += lane_offset
		if kind in [&"small", &"nail"] and (starts_from_previous_attack or absf(velocity.x) > 60.0 or not is_zero_approx(_held_horizontal_direction())):
			lunge_left = clampf(target_range - reposition - 88.0, 0.0, 128.0)
	if lunge_left > 0.0:
		motion.x = side * FLOW_ECHO_LUNGE_SPEED
	_spawn_flow_echo_petals(ghost, side)
	var damage_frames: Array[Dictionary] = []
	for frame in range(first_frame, frames):
		var window := swing_frames.find(frame) if not swing_frames.is_empty() else (0 if frame >= release and frame <= hit_end else -1)
		damage_frames.append({"window": window, "shapes": shapes if window >= 0 else []})
	if reposition > 0.0:
		ghost.animation = ANIM_MOVEMENT_DASH
		ghost.set_frame_and_progress(0, 0.0)
		ghost.flip_h = side < 0.0 if movement_dash_flip_corrected_faces_right else side > 0.0
	flow_echoes.append({
		"sprite": ghost, "start": first_frame, "delay": FLOW_ECHO_DELAY,
		"entry_dash_left": reposition, "entry_dash_distance": reposition,
		"attack_clip": clip, "attack_flip_h": side < 0.0 if faces_right else side > 0.0,
		"fps": maxf(1.0, ghost.sprite_frames.get_animation_speed(clip)),
		"windup_end": release, "frame_time": 0.0, "damage_frames": damage_frames, "hits": {},
		"damage": roundi(damage * FLOW_ECHO_DAMAGE_SCALE), "ground_only": ground_only,
		"motion": motion, "first_moving_frame": maxi(0, release - 1), "last_moving_frame": frames - 1,
		"dive_target": dive_target, "dive_launch": release,
		"gravity": 0.0, "landed": false, "body_finished": false, "landing_wait": 0.8 if dive_target.is_finite() else 0.0,
		"slash": slash, "cast": cast, "cast_done": false, "connected": false,
		"may_chain": flow_echo_enabled and not is_reflection and not is_instance_valid(existing) and flow_echo_random.randf() < FLOW_ECHO_CHAIN_CHANCE,
		"lunge_left": lunge_left, "facing": side, "petals": [], "petal_hits": {},
		"trail_distance_left": 44.0, "dash_trail_left": FLOW_ECHO_DASH_TRAIL_SPACING,
		"body_offset": global_position - zemer_sprite.global_position,
		"floor_offset": _flow_echo_floor_offset(),
	})


func _spawn_flow_echo(start_frame := -1) -> void:
	if flow_echoes.size() >= FLOW_ECHO_LIMIT or is_instance_valid(flow_echo_rescue):
		return
	if state == MoveState.AERIAL and (aerial_waiting_for_landing or aerial_strike_landed):
		return
	var clip := zemer_sprite.animation
	if not _has_animation(clip):
		return
	if state == MoveState.ESTOCADA and _flow_echo_support(zemer_sprite.global_position, _flow_echo_floor_offset()).is_empty():
		_spawn_flow_echo_followup(&"air_slash", _flow_echo_forward_target(facing))
		return
	var direction := signf(velocity.x) if absf(velocity.x) > 60.0 else facing

	if not zemer_sprite.is_playing() and state not in [MoveState.HYPER_DASH, MoveState.NAIL_AIRATTACK, MoveState.AIR_CUT_CHASE, MoveState.AIR_CUT_QUICK, MoveState.AIR_DESCENT] and not _petal_guard_active():
		return
	var initial_frame := zemer_sprite.frame if start_frame < 0 else start_frame
	var ghost := _make_flow_echo_sprite(clip, initial_frame)
	ghost.name = "ZemerAttackEcho"
	_spawn_flow_echo_petals(ghost, direction)

	var frames: int = ghost.sprite_frames.get_frame_count(clip)
	var damage_frames: Array[Dictionary] = []
	for frame in range(ghost.frame, frames):
		damage_frames.append(_flow_echo_hit_spec(frame, frames))
	var motion := Vector2.ZERO
	var first_moving_frame := ghost.frame
	var last_moving_frame := frames - 1
	var gravity := 0.0
	if state in [MoveState.AERIAL, MoveState.JUMP_STRIKE]:
		first_moving_frame = mini(AERIAL_LAUNCH_FRAME, frames - 1)
		var flight := _aerial_reference_flight_time()
		var height := maxf(1.0, aerial_strike_arc_height)
		var lift := -4.0 * height / flight if ghost.frame <= first_moving_frame else velocity.y
		motion = Vector2(_aerial_travel_direction() * aerial_strike_forward_speed, lift) * FLOW_ECHO_RATE
		gravity = 8.0 * height * 1.4 / (flight * flight) * FLOW_ECHO_RATE * FLOW_ECHO_RATE
	elif state == MoveState.DASH:
		motion = Vector2(facing * dash_slide_speed * FLOW_ECHO_RATE, 0.0)
		first_moving_frame = dash_slide_start_frame
		last_moving_frame = dash_slide_end_frame
	elif state == MoveState.HYPER_DASH:
		motion = Vector2(facing * maxf(absf(velocity.x), hyper_dash_speed * hyper_dash_speed_multiplier_corrected) * FLOW_ECHO_RATE, 0.0)
		first_moving_frame = mini(5, frames - 1)
	elif state == MoveState.NAIL_AIRATTACK:
		motion = global_position.direction_to(nail_ballistic_target) * nail_followup_travel_speed * FLOW_ECHO_RATE
	elif state == MoveState.AIR_CUT_CHASE:
		motion = global_position.direction_to(air_cut_destination) * nail_followup_travel_speed * FLOW_ECHO_RATE
	elif state == MoveState.LONG_COMBO:
		first_moving_frame = 5
		last_moving_frame = mini(11, last_moving_frame)
		motion = Vector2(long_combo_crossing_direction * _long_combo_crossing_speed() * FLOW_ECHO_RATE, 0.0)
	elif state == MoveState.AIR_WAVE_DASH and not is_on_floor():
		motion = Vector2(facing * descent_forward_speed, descent_minimum_down_speed) * maxf(0.1, r_air_dash_speed_multiplier) * FLOW_ECHO_RATE
	elif state in [MoveState.AIR_DESCENT, MoveState.AIR_CUT_QUICK] and not is_on_floor() and not airborne_appearance_grounded:
		first_moving_frame = maxi(0, descent_hit_frame - 1) if airborne_hovering else ghost.frame
		var dive_scale := _airattack_speed_multiplier() if state == MoveState.AIR_CUT_QUICK else 1.0
		motion = Vector2(facing * descent_forward_speed, descent_minimum_down_speed) * dive_scale * FLOW_ECHO_RATE
	elif state == MoveState.AIR_REENTRY and not is_on_floor():
		first_moving_frame = 4 if manual_air_diving else kick_launch_frame
		if manual_air_diving and reentry_followup in WAVE_REENTRIES:
			first_moving_frame = frames - 1
		motion = reentry_dash_velocity * FLOW_ECHO_RATE
	elif state == MoveState.AIR_KICK and not is_on_floor():
		first_moving_frame = kick_launch_frame
		if kick_chain_mode == 0:
			motion = Vector2(facing * kick_diagonal_speed, kick_down_speed) * FLOW_ECHO_RATE
			var dash_frames := ceili(kick_dash_duration * ghost.sprite_frames.get_animation_speed(clip) * absf(zemer_sprite.speed_scale))
			last_moving_frame = mini(last_moving_frame, first_moving_frame + dash_frames)
		elif airborne_diving or kick_chain_mode == 3:
			motion = velocity * FLOW_ECHO_RATE
		else:
			motion = Vector2(facing * chained_kick_dive_forward_speed, chained_kick_landing_down_speed) * FLOW_ECHO_RATE
	elif state == MoveState.SLAM and ground_slam_was_in_air and not is_on_floor():
		motion.y = 1450.0 * FLOW_ECHO_RATE

	var cast := _flow_echo_cast(frames)
	var lunge_left := 0.0
	var movement := _held_horizontal_direction()
	if is_zero_approx(movement) and absf(velocity.x) > 60.0:
		movement = signf(velocity.x)
	if motion.is_zero_approx() and not is_zero_approx(movement) and current_damage > 0:
		motion.x = movement * FLOW_ECHO_LUNGE_SPEED
		lunge_left = FLOW_ECHO_LUNGE_DISTANCE
	flow_echoes.append({
		"sprite": ghost, "start": ghost.frame, "delay": FLOW_ECHO_DELAY,
		"fps": maxf(1.0, ghost.sprite_frames.get_animation_speed(clip) * absf(zemer_sprite.speed_scale) * FLOW_ECHO_RATE),
		"frame_time": 0.0, "damage_frames": damage_frames, "hits": {},
		"damage": roundi(current_damage * FLOW_ECHO_DAMAGE_SCALE), "ground_only": state == MoveState.ESTOCADA,
		"motion": motion, "first_moving_frame": first_moving_frame, "last_moving_frame": last_moving_frame,
		"gravity": gravity, "landed": false, "body_finished": false, "landing_wait": 1.2 if gravity > 0.0 else 0.0,
		"slash": _copy_flow_echo_slash(ghost, frames),
		"cast": cast, "cast_done": false, "connected": false, "lunge_left": lunge_left, "facing": facing,
		"may_chain": flow_echo_enabled and flow_echo_random.randf() < FLOW_ECHO_CHAIN_CHANCE,
		"pogo_rebound": state == MoveState.POGO,
		"petals": _copy_flow_echo_petals(ghost), "petal_hits": {}, "trail_distance_left": 44.0, "dash_trail_left": FLOW_ECHO_DASH_TRAIL_SPACING,
		"body_offset": global_position - zemer_sprite.global_position,
		"floor_offset": _flow_echo_floor_offset(),
	})


func _make_flow_echo_sprite(clip: StringName, frame: int) -> AnimatedSprite2D:
	var ghost := AnimatedSprite2D.new()
	ghost.sprite_frames = zemer_sprite.sprite_frames
	ghost.animation = clip
	ghost.frame = frame
	ghost.texture_filter = zemer_sprite.texture_filter
	ghost.centered = zemer_sprite.centered
	ghost.offset = zemer_sprite.offset
	ghost.flip_h = zemer_sprite.flip_h
	ghost.flip_v = zemer_sprite.flip_v
	ghost.top_level = true
	ghost.z_as_relative = false
	ghost.z_index = 24
	ghost.modulate.a = FLOW_ALPHA
	if rest_loadout == null:
		_apply_vanish_ghost_glow(ghost)
	add_child(ghost)
	ghost.global_transform = zemer_sprite.global_transform
	return ghost


func try_flow_echo_rescue(impact: Vector2, attack_origin: Vector2, source: Node) -> bool:
	if not flow_echo_enabled and not _rest_echo_available():
		return false
	if not register_as_player or dead or _is_vanished() or _protected_attack_phase() or _can_parry():
		return false
	if invulnerability_time > 0.0 or state == MoveState.MOVEMENT_DASH or is_instance_valid(flow_echo_rescue):
		return false
	if not _has_animation(ANIM_COUNTER):
		return false
	if not flow_echoes.is_empty():
		var attack: Dictionary = flow_echoes.back()
		if attack.connected or attack.cast_done:
			return false
		_discard_flow_echo_attack()
	flow_echo_seen_action = action_generation
	if rest_loadout != null:
		rest_companion_cooldown = 5.5

	var frame := mini(9, zemer_sprite.sprite_frames.get_frame_count(ANIM_COUNTER) - 1)
	var guard := _make_flow_echo_sprite(ANIM_COUNTER, frame)
	guard.name = "ZemerRescueEcho"
	flow_echo_rescue = guard
	var guard_side := signf(attack_origin.x - global_position.x)
	if is_zero_approx(guard_side):
		guard_side = facing
	guard.flip_h = guard_side < 0.0 if counter_sprite_faces_right else guard_side > 0.0
	var center := (body_collision.global_transform * body_collision.shape.get_rect()).get_center()
	guard.global_position += impact - center
	_spawn_flow_echo_petals(guard, guard_side)
	guard.play(ANIM_COUNTER)
	flow_echo_guard_frame = Engine.get_physics_frames()
	guard.set_frame_and_progress(frame, 0.0)
	guard.animation_finished.connect(func() -> void: _fade_flow_echo(guard), CONNECT_ONE_SHOT)
	_play_weapon_clash(impact, FLOW_ALPHA)
	parry_succeeded.emit(source)
	return true


func _copy_flow_echo_slash(ghost: AnimatedSprite2D, frames: int, replay_state := -1) -> Dictionary:
	if replay_state < 0:
		replay_state = state
	var area_name: String
	var preferred: StringName
	var release: int
	match replay_state:
		MoveState.AERIAL:
			area_name = "aerial"
			preferred = &"aerial"
			release = mini(6, frames - 1)
		MoveState.HYPERCUT:
			area_name = "hypercut"
			preferred = &"default"
			release = clampi(hypercut_hit_frame, 0, frames - 1)
		MoveState.ESTOCADA:
			area_name = "estocada"
			preferred = &"estocada"
			release = clampi(estocada_hit_frame, 0, frames - 1)
		_:
			return {}
	var area := attack_areas.get(area_name) as Area2D
	if not is_instance_valid(area):
		return {}
	for child in area.get_children():
		var source := child as AnimatedSprite2D
		if source == null or source.sprite_frames == null:
			continue
		var art := AnimatedSprite2D.new()
		art.name = "EchoSlash"
		art.sprite_frames = source.sprite_frames
		art.animation = preferred if art.sprite_frames.has_animation(preferred) else source.animation
		art.centered = source.centered
		art.offset = source.offset
		art.flip_h = source.flip_h
		art.flip_v = source.flip_v
		art.texture_filter = source.texture_filter
		art.z_index = 1
		art.hide()
		ghost.add_child(art)
		var pose := source.global_transform
		pose.origin += ghost.global_position - zemer_sprite.global_position
		art.global_transform = pose
		var speed := 1.0 if replay_state == MoveState.ESTOCADA else maxf(1.0, attack_effect_speed_multiplier)
		var fps := maxf(1.0, art.sprite_frames.get_animation_speed(art.animation) * speed * action_speed_multiplier * FLOW_ECHO_RATE)
		var first := source.frame if ghost.frame > release and source.is_playing() else 0
		art.frame = first
		return {"sprite": art, "release": release, "sync_to_body": replay_state == MoveState.AERIAL,
			"fps": fps, "elapsed": 0.0, "finished": false}
	return {}


func _copy_flow_echo_petals(ghost: AnimatedSprite2D) -> Array[Dictionary]:
	var petals: Array[Dictionary] = []
	for original in active_slash_petals:
		var area := original.area as Area2D
		var art := original.sprite as AnimatedSprite2D
		if not is_instance_valid(area) or not is_instance_valid(art):
			continue
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = art.sprite_frames
		sprite.centered = art.centered
		sprite.offset = art.offset
		sprite.texture_filter = art.texture_filter
		ghost.add_child(sprite)
		sprite.global_transform = art.global_transform
		sprite.speed_scale = art.speed_scale * FLOW_ECHO_RATE
		sprite.play(art.animation)
		sprite.set_frame_and_progress(art.frame, art.frame_progress)
		var shapes: Array[Dictionary] = []
		for child in area.get_children():
			_capture_echo_shape(child as CollisionShape2D, shapes, ghost.global_position)
		petals.append({"sprite": sprite, "shapes": shapes})
	return petals

func _flow_echo_hit_spec(frame: int, frame_count: int) -> Dictionary:
	var area: Area2D = current_attack_area
	var hitbox := ""
	var window := -1
	if state == MoveState.ESTOCADA:
		if frame >= mini(estocada_hit_frame, frame_count - 1):
			window = 0
			area = attack_areas.get("estocada") as Area2D
	elif state == MoveState.AERIAL and zemer_sprite.animation == ANIM_AERIAL:
		if frame >= 6 and frame <= 7:
			window = 0
		elif frame >= 9 and frame <= AERIAL_LAST_HIT_FRAME:
			window = 1
		area = attack_areas.get("aerial") as Area2D
	elif not scripted_hits.is_empty():
		for index in scripted_hits.size():
			var hit: Dictionary = scripted_hits[index]
			if frame >= int(hit.first) and (frame <= int(hit.last) or state == MoveState.HYPERCUT):
				window = index
				hitbox = String(hit.shape)
				break
		if not hitbox.is_empty():
			if hitbox in ["estocada", "hypercut"]:
				area = attack_areas.get(hitbox) as Area2D
				hitbox = ""
			elif not slash_hitboxes.has(hitbox):
				area = attack_areas.get("aerialcut" if state == MoveState.AIR_KICK else "bigcut") as Area2D
				hitbox = ""
	else:
		for index in current_attack_windows.size():
			var bounds := current_attack_windows[index]
			if float(frame + 1) / frame_count >= bounds.x and float(frame) / frame_count <= bounds.y:
				window = index
				hitbox = percentage_slash_hitbox
				break

	var shapes: Array[Dictionary] = []
	if window >= 0:
		if not hitbox.is_empty():
			_capture_echo_shape(_slash_shape_for_frame(hitbox, frame), shapes, zemer_sprite.global_position)
		elif is_instance_valid(area):
			for child in area.get_children():
				_capture_echo_shape(child as CollisionShape2D, shapes, zemer_sprite.global_position)
	return {"window": window, "shapes": shapes}


func _capture_echo_shape(shape: CollisionShape2D, shapes: Array[Dictionary], origin: Vector2) -> void:
	if shape != null and shape.shape != null:
		var pose := shape.global_transform
		pose.origin -= origin
		shapes.append({"shape": shape.shape, "pose": pose})


func _flow_echo_cast(frames: int) -> Dictionary:
	match state:
		MoveState.SHOCKWAVE:
			return {"frame": _active_small_wave_release_frame(), "kind": "m" if shockwave_from_m else "small", "quick": quick_ground_wave}
		MoveState.LARGE_SHOCKWAVE:
			return {"frame": _active_large_wave_release_frame(), "kind": "large"}
		MoveState.AIR_WAVE_DASH, MoveState.LONG_WAVE:
			if zemer_sprite.animation == ANIM_SHOCKWAVE:
				return {"frame": clampi(r_air_wave_frame7_corrected, 0, frames - 1), "kind": "rage" if rage_landed else "small"}
		MoveState.SLAM:
			return {"frame": clampi(slam_impact_frame, 0, frames - 1), "kind": "ground", "finisher": rage_finisher}
		MoveState.THROW_NAIL:
			return {"frame": clampi(nail_throw_frame, 0, frames - 1), "kind": "nail", "aim": nail_throw_aim_position}
	return {}


func _update_flow_echoes(delta: float) -> void:
	for index in range(flow_echoes.size() - 1, -1, -1):
		var echo := flow_echoes[index]
		var sprite := echo.sprite as AnimatedSprite2D
		if not is_instance_valid(sprite):
			flow_echoes.remove_at(index)
			continue
		if echo.has("target") and (not is_instance_valid(echo.target) or not _can_companion_target(echo.target)):
			flow_echoes.remove_at(index)
			_fade_flow_echo(sprite)
			continue
		var wait := float(echo.delay)
		echo.delay = maxf(0.0, wait - delta)
		var time_left := maxf(0.0, delta - wait)
		if time_left > 0.00001 and float(echo.get("entry_dash_left", 0.0)) > 0.0:
			time_left -= _advance_flow_echo_reposition(echo, sprite, time_left)
		while time_left > 0.00001:
			var frame_seconds: float = sprite.sprite_frames.get_frame_duration(sprite.animation, sprite.frame) / float(echo.fps)
			if sprite.frame < int(echo.get("windup_end", 0)):
				frame_seconds *= 1.10
			var remaining := time_left if echo.body_finished else maxf(0.00001, frame_seconds - float(echo.frame_time))
			var step := minf(time_left, remaining)
			var motion := _flow_echo_step(echo, sprite, step)
			_advance_flow_echo_slash(echo.slash, sprite.frame, step)
			_resolve_flow_echo_frame(echo, sprite, motion)
			sprite.global_position += motion
			if absf(motion.x) > step * 580.0:
				_emit_flow_echo_dash_trail(echo, sprite, absf(motion.x))
			if float(echo.trail_distance_left) > 0.0:
				echo.trail_distance_left = float(echo.trail_distance_left) - motion.length()
				if float(echo.trail_distance_left) <= 0.0:
					_spawn_flow_echo_petals(sprite, signf(motion.x) if not is_zero_approx(motion.x) else float(echo.facing))
			echo.frame_time = float(echo.frame_time) + step
			time_left -= step
			if not echo.body_finished and step >= remaining:
				if sprite.frame + 1 >= sprite.sprite_frames.get_frame_count(sprite.animation):
					echo.body_finished = true
				else:
					sprite.frame += 1
					echo.frame_time = 0.0
			if echo.body_finished:
				echo.landing_wait = float(echo.landing_wait) - step
				var slash_done: bool = echo.slash.is_empty() or echo.slash.sync_to_body or echo.slash.finished
				if slash_done and (echo.landed or float(echo.landing_wait) <= 0.0):
					flow_echoes.remove_at(index)
					if not _continue_flow_echo(echo, sprite):
						_fade_flow_echo(sprite)
					break


func _flow_echo_floor_offset() -> float:
	var bounds := body_collision.global_transform * body_collision.shape.get_rect()
	return bounds.end.y - zemer_sprite.global_position.y


func _flow_echo_support(origin: Vector2, floor_offset: float) -> Dictionary:
	var feet := origin + Vector2.DOWN * floor_offset
	return _nail_followup_surface(feet + Vector2.UP * 12.0, feet + Vector2.DOWN * 14.0, true)


func _flow_echo_grounded_motion(echo: Dictionary, sprite: AnimatedSprite2D, distance: float) -> Vector2:
	var origin := sprite.global_position
	var floor_offset := float(echo.floor_offset)
	var safe_x := _flow_echo_safe_travel_x(origin, distance, floor_offset)
	if not echo.get("ground_only", false):
		return Vector2(safe_x, 0.0)
	var floor := _flow_echo_support(origin + Vector2(safe_x, 0.0), floor_offset)
	if floor.is_empty():
		return Vector2.ZERO
	return Vector2(safe_x, float(floor.position.y) - floor_offset - origin.y)


func _flow_echo_safe_travel_x(origin: Vector2, distance: float, floor_offset: float) -> float:
	if is_zero_approx(distance):
		return distance
	var chest := origin + Vector2.DOWN * (floor_offset * 0.5)
	var hit := _nail_followup_surface(chest, chest + Vector2(distance, 0.0))
	if hit.is_empty():
		return distance
	return signf(distance) * maxf(0.0, absf(float(hit.position.x) - chest.x) - 2.0)


func _advance_flow_echo_reposition(echo: Dictionary, sprite: AnimatedSprite2D, delta: float) -> float:
	var left := float(echo.entry_dash_left)
	var duration := minf(delta, left / FLOW_ECHO_LUNGE_SPEED)
	var requested := float(echo.facing) * duration * FLOW_ECHO_LUNGE_SPEED
	var motion := _flow_echo_grounded_motion(echo, sprite, requested)
	var distance := motion.x
	sprite.global_position += motion
	left = maxf(0.0, left - absf(distance))
	var frames := sprite.sprite_frames.get_frame_count(ANIM_MOVEMENT_DASH)
	var progress := 1.0 - left / float(echo.entry_dash_distance)
	sprite.frame = clampi(floori(progress * frames), 0, frames - 1)
	_emit_flow_echo_dash_trail(echo, sprite, absf(distance))
	if left <= 0.01 or not is_equal_approx(distance, requested):
		left = 0.0
		sprite.animation = echo.attack_clip
		sprite.flip_h = echo.attack_flip_h
		sprite.set_frame_and_progress(int(echo.start), 0.0)
	echo.entry_dash_left = left
	return duration


func _emit_flow_echo_dash_trail(echo: Dictionary, sprite: AnimatedSprite2D, distance: float) -> void:
	echo.dash_trail_left = float(echo.dash_trail_left) - distance
	if float(echo.dash_trail_left) <= 0.0:
		_spawn_vanish_ghost(self, 0.12, FLOW_ALPHA * 0.55, Vector2.ZERO, sprite)
		echo.dash_trail_left = fposmod(float(echo.dash_trail_left), FLOW_ECHO_DASH_TRAIL_SPACING)
		if is_zero_approx(float(echo.dash_trail_left)):
			echo.dash_trail_left = FLOW_ECHO_DASH_TRAIL_SPACING


func _flow_echo_step(echo: Dictionary, sprite: AnimatedSprite2D, step: float) -> Vector2:
	var dive_target: Vector2 = echo.get("dive_target", Vector2.INF)
	if dive_target.is_finite():
		if echo.landed or sprite.frame < int(echo.dive_launch):
			return Vector2.ZERO
		var end := sprite.global_position.move_toward(dive_target, chained_kick_landing_down_speed * step)
		echo.landed = end.is_equal_approx(dive_target)
		return end - sprite.global_position
	if sprite.frame < int(echo.first_moving_frame) or sprite.frame > int(echo.last_moving_frame):
		return Vector2.ZERO
	var velocity_now: Vector2 = echo.motion
	if echo.landed or (echo.body_finished and is_zero_approx(float(echo.gravity))):
		return Vector2.ZERO
	velocity_now.y += float(echo.gravity) * step
	echo.motion = velocity_now
	var motion := velocity_now * step
	var lunge := float(echo.lunge_left)
	if lunge > 0.0:
		motion.x = signf(motion.x) * minf(absf(motion.x), lunge)
	var allowed := _flow_echo_grounded_motion(echo, sprite, motion.x)
	var blocked := not is_equal_approx(allowed.x, motion.x)
	motion.x = allowed.x
	if echo.get("ground_only", false):
		motion.y = allowed.y
	if lunge > 0.0:
		echo.lunge_left = maxf(0.0, lunge - absf(allowed.x))
	if blocked or (lunge > 0.0 and float(echo.lunge_left) == 0.0):
		echo.lunge_left = 0.0
		echo.motion = Vector2(0.0, velocity_now.y)
	if motion.y > 0.0 and not echo.get("ground_only", false):
		var foot := sprite.global_position + Vector2.DOWN * float(echo.floor_offset)
		var floor := _nail_followup_surface(foot + Vector2.UP * 3.0, foot + motion, true)
		if not floor.is_empty():
			motion = (floor.position as Vector2) - foot
			echo.landed = true
	return motion


func _advance_flow_echo_slash(effect: Dictionary, body_frame: int, step: float) -> void:
	if effect.is_empty() or effect.finished or body_frame < int(effect.release):
		return
	var sprite := effect.sprite as AnimatedSprite2D
	var frames := sprite.sprite_frames
	var count := frames.get_frame_count(sprite.animation)
	if effect.sync_to_body:
		var slash_frame := body_frame - int(effect.release)
		sprite.visible = slash_frame < count
		if slash_frame < count:
			sprite.frame = slash_frame
		return
	sprite.show()
	effect.elapsed = float(effect.elapsed) + step
	var frame_seconds := frames.get_frame_duration(sprite.animation, sprite.frame) / float(effect.fps)
	while effect.elapsed >= frame_seconds:
		effect.elapsed = float(effect.elapsed) - frame_seconds
		if sprite.frame + 1 >= count:
			sprite.hide()
			effect.finished = true
			return
		sprite.frame += 1
		frame_seconds = frames.get_frame_duration(sprite.animation, sprite.frame) / float(effect.fps)


func _resolve_flow_echo_frame(echo: Dictionary, sprite: AnimatedSprite2D, motion: Vector2) -> void:
	var hit: Dictionary = echo.damage_frames[sprite.frame - int(echo.start)]
	var has_slash: bool = echo.slash.is_empty() or echo.slash.sync_to_body or not echo.slash.finished
	if has_slash and not hit.shapes.is_empty() and int(echo.damage) > 0:
		var hits: Dictionary = echo.hits
		if not hits.has(hit.window):
			hits[hit.window] = {}
		var struck := _damage_from_flow_echo(hit.shapes, sprite.global_position, motion, int(echo.damage), hits[hit.window])
		if struck and echo.get("pogo_rebound", false) and not echo.connected:
			var travel: Vector2 = echo.motion
			echo.motion = Vector2(travel.x, jump_velocity * 0.45)
			echo.gravity = gravity
			echo.landing_wait = 0.35
		echo.connected = struck or echo.connected
	for petal in echo.petals:
		var art := petal.sprite as AnimatedSprite2D
		if art.frame > 0 or art.sprite_frames.get_frame_count(art.animation) <= 2:
			echo.connected = _damage_from_flow_echo(petal.shapes, sprite.global_position, motion, roundi(petal_guard_contact_damage * FLOW_ECHO_DAMAGE_SCALE), echo.petal_hits) or echo.connected
	var cast: Dictionary = echo.cast
	if cast.is_empty() or echo.cast_done:
		return
	var on_landing: bool = cast.get("after_landing", false)
	if (on_landing and not echo.landed) or (not on_landing and sprite.frame != int(cast.frame)):
		return
	echo.cast_done = true
	var origin: Vector2 = sprite.global_position + motion + echo.body_offset
	match String(cast.kind):
		"ground":
			var floor_point := Vector2(origin.x, sprite.global_position.y + motion.y + float(echo.floor_offset))
			var floor := _nail_followup_surface(floor_point + Vector2.UP * 12.0, floor_point + Vector2.DOWN * 960.0, true)
			if not floor.is_empty():
				floor_point = floor.position
			_spawn_playable_ground_waves(cast.get("finisher", false), floor_point, echo.hits.get(0, {}) if on_landing else {})
		"nail":
			_spawn_flow_echo_nail(origin, cast.aim, float(echo.facing))
		_:
			_spawn_shockwave_variant(cast.kind, echo.facing, origin, cast.get("quick", false))


func _damage_from_flow_echo(shapes: Array, origin: Vector2, motion: Vector2, amount: int, hits: Dictionary) -> bool:
	var connected := false
	for candidate in get_tree().get_nodes_in_group(&"enemy"):
		if candidate == self or not candidate is Node2D or _resolve_enemy(candidate) == null:
			continue
		var enemy := candidate as Node2D
		if not _can_companion_target(enemy):
			continue
		var id := enemy.get_instance_id()
		if hits.has(id):
			continue
		var hurtbox := enemy.get_node_or_null("Hurtbox") as Area2D
		if hurtbox != null and (not hurtbox.monitorable or (hurtbox.collision_layer & attack_collision_mask) == 0):
			continue
		var hurt := _damage_shape(enemy)
		if hurt == null or hurt.disabled or hurt.shape == null or not enemy.has_method(&"take_damage"):
			continue
		for blade in shapes:
			var pose: Transform2D = blade.pose
			pose.origin += origin
			var shape: Shape2D = blade.shape
			if shape.collide_with_motion(pose, motion, hurt.shape, hurt.global_transform, Vector2.ZERO):
				hits[id] = true
				enemy.call(&"take_damage", amount, origin, "zemer_echo")
				connected = true
				break
	return connected


func _spawn_flow_echo_nail(origin: Vector2, aim: Vector2, side: float) -> void:
	if not is_instance_valid(nail_template):
		return
	var nail := nail_template.duplicate() as Area2D
	if nail == null:
		return
	add_child(nail)
	nail.top_level = true
	nail.global_position = origin + Vector2(side * nail_throw_spawn_offset.x, nail_throw_spawn_offset.y) * global_scale.abs()
	nail.global_scale = nail_template.global_scale.abs()
	var direction := nail.global_position.direction_to(aim)
	if direction.is_zero_approx():
		direction = Vector2(side, 0.0)
	nail.global_rotation = direction.angle() + (0.0 if nail_sprite_faces_right else PI)
	nail.collision_layer = 0
	nail.collision_mask = 0
	nail.monitoring = false
	nail.monitorable = false
	nail.modulate.a = FLOW_ALPHA
	nail.show()
	var shapes: Array[Dictionary] = []
	for child in nail.get_children():
		_capture_echo_shape(child as CollisionShape2D, shapes, nail.global_position)
	var speed := nail_throw_speed * (FLOW_NAIL_THROW_SPEED if flow_mode_enabled else PLAYER_NAIL_THROW_SPEED) * FLOW_ECHO_RATE
	flow_echo_nails.append({"area": nail, "shapes": shapes, "hits": {},
		"damage": roundi(nail_outbound_damage * FLOW_ECHO_DAMAGE_SCALE),
		"velocity": direction * speed, "left": nail_throw_range * nail_range_multiplier / maxf(1.0, speed)})


func _update_flow_echo_nails(delta: float) -> void:
	for index in range(flow_echo_nails.size() - 1, -1, -1):
		var item := flow_echo_nails[index]
		var nail := item.area as Area2D
		var start := nail.global_position
		var motion: Vector2 = item.velocity * minf(delta, float(item.left))
		var collision := _nail_followup_surface(start, start + motion)
		if not collision.is_empty():
			motion = collision.position - start
		_damage_from_flow_echo(item.shapes, start, motion, int(item.damage), item.hits)
		nail.global_position += motion
		item.left = float(item.left) - delta
		if item.left <= 0.0 or not collision.is_empty():
			flow_echo_nails.remove_at(index)
			_fade_flow_echo(nail)


func _fade_flow_echo(sprite: Node2D) -> void:
	if not is_instance_valid(sprite):
		return
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, FLOW_ECHO_FADE)
	tween.tween_callback(sprite.queue_free)



func _get_flow_petal_samples(texture: Texture2D) -> Array:
	var key := texture.get_instance_id()
	if flow_petal_samples.has(key):
		return flow_petal_samples[key]
	var bands: Array[PackedVector2Array] = []
	var image := texture.get_image()
	if image == null or image.is_empty():
		flow_petal_samples[key] = bands
		return bands
	var used := image.get_used_rect()
	var margin: Vector2 = texture.margin.position if texture is AtlasTexture else Vector2.ZERO
	for band in range(FLOW_PETAL_BANDS):
		var samples := PackedVector2Array()
		var top := used.position.y + floori(float(used.size.y * band) / FLOW_PETAL_BANDS)
		var bottom := used.position.y + ceili(float(used.size.y * (band + 1)) / FLOW_PETAL_BANDS)
		for y in range(top, bottom, maxi(1, floori((bottom - top) / 5.0))):
			for x in range(used.position.x, used.end.x, maxi(1, floori(used.size.x / 28.0))):
				if image.get_pixel(x, y).a >= 0.5:
					samples.append(Vector2(x + 0.5, y + 0.5) + margin)
		bands.append(samples)
	flow_petal_samples[key] = bands
	return bands


func _spawn_flow_echo_petals(sprite: AnimatedSprite2D, direction: float) -> void:
	flow_petal_remaining = 0.16
	if flow_petal_count + FLOW_PETAL_BANDS > FLOW_PETAL_LIMIT:
		return
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if texture == null:
		return
	if flow_petal_glow == null:
		flow_petal_glow = CanvasItemMaterial.new()
		flow_petal_glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		flow_petal_glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var texture_size := texture.get_size()
	var corner := sprite.offset - (texture_size * 0.5 if sprite.centered else Vector2.ZERO)
	var player_draw_order := zemer_sprite.z_index + (z_index if zemer_sprite.z_as_relative else 0)
	var foreground := flow_petal_random.randf() < 0.5
	for samples: PackedVector2Array in _get_flow_petal_samples(texture):
		if samples.is_empty():
			continue
		var point := samples[flow_petal_random.randi_range(0, samples.size() - 1)]
		if sprite.flip_h:
			point.x = texture_size.x - point.x
		if sprite.flip_v:
			point.y = texture_size.y - point.y
		var layer := player_draw_order + (1 if foreground else -1)
		_spawn_flow_petal(sprite.to_global(corner + point), direction, layer, foreground)
		foreground = not foreground


func _spawn_flow_petal(origin: Vector2, direction: float, layer: int, foreground: bool) -> void:
	var outline := PackedVector2Array([Vector2(-4, 0), Vector2(-1, -2), Vector2(3, -1), Vector2(4, 0), Vector2(1, 2), Vector2(-2, 1)])
	var petal := Polygon2D.new()
	petal.name = "ZemerEchoPetal"
	petal.polygon = outline
	petal.color = Color(1.0, 1.0, 1.0, 0.42 if foreground else 0.30)
	petal.antialiased = true
	petal.material = flow_petal_glow
	petal.top_level = true
	petal.z_as_relative = false
	petal.z_index = layer
	add_child(petal)
	flow_petal_count += 1
	petal.tree_exited.connect(func() -> void: flow_petal_count -= 1)
	petal.global_position = origin
	petal.rotation = flow_petal_random.randf_range(-PI, PI)
	petal.scale *= flow_petal_random.randf_range(0.65, 1.2) * (1.0 if foreground else 0.8)
	var halo := Polygon2D.new()
	halo.polygon = outline
	halo.color = Color(1.0, 1.0, 1.0, 0.12)
	halo.antialiased = true
	halo.scale = Vector2(1.65, 1.85)
	halo.use_parent_material = true
	petal.add_child(halo)

	var wind := flow_petal_random.randf_range(8.0, 32.0) * (1.0 if foreground else 0.65)
	var landing := origin + Vector2(-direction * wind, 180.0)
	var ray_start := Vector2(landing.x, origin.y - 4.0)
	var floor := _nail_followup_surface(ray_start, ray_start + Vector2.DOWN * 1200.0, true)
	if not floor.is_empty():
		landing.y = maxf(origin.y, (floor.position as Vector2).y - 2.0)
	var distance := landing.y - origin.y
	var duration := clampf(distance / flow_petal_random.randf_range(62.0, 84.0), 0.85, 5.5)
	var flutter := flow_petal_random.randf_range(5.0, 13.0)
	var sides := -1.0 if flow_petal_random.randf() < 0.5 else 1.0
	var fall := petal.create_tween().set_parallel()
	fall.tween_method(func(progress: float) -> void:
		var point := origin.lerp(landing, progress)
		point.x += sin(progress * TAU * 1.5) * sin(progress * PI) * flutter * sides
		petal.global_position = point
	, 0.0, 1.0, duration)
	fall.tween_property(petal, "rotation", petal.rotation + sides * TAU, duration)
	fall.chain().tween_interval(0.25)
	fall.chain().tween_property(petal, "modulate:a", 0.0, flow_petal_random.randf_range(0.85, 1.25))
	fall.chain().tween_callback(petal.queue_free)


func _apply_vanish_ghost_glow(ghost: CanvasItem) -> void:
	if vanish_ghost_shader == null:
		vanish_ghost_shader = Shader.new()
		vanish_ghost_shader.code = """
shader_type canvas_item;
render_mode unshaded;
varying float opacity;
void vertex() {
	opacity = COLOR.a;
}
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE * 3.0;
	float a = texture(TEXTURE, UV).a * 0.40;
	a += texture(TEXTURE, UV + vec2(p.x, 0.0)).a * 0.15;
	a += texture(TEXTURE, UV - vec2(p.x, 0.0)).a * 0.15;
	a += texture(TEXTURE, UV + vec2(0.0, p.y)).a * 0.15;
	a += texture(TEXTURE, UV - vec2(0.0, p.y)).a * 0.15;
	COLOR = vec4(vec3(1.0), a * opacity);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = vanish_ghost_shader
	ghost.material = mat


func _spawn_vanish_ghost(parent: Node, duration: float, opacity := 1.0, drift := Vector2.ZERO,
		source: AnimatedSprite2D = null, attack_still := false) -> void:
	var pose := source if source != null else zemer_sprite
	if not pose.visible or pose.sprite_frames == null or not pose.sprite_frames.has_animation(pose.animation):
		return
	var ghost := Sprite2D.new()
	ghost.name = "ZemerAfterimage"
	ghost.texture = pose.sprite_frames.get_frame_texture(pose.animation, pose.frame)
	ghost.texture_filter = texture_filter
	ghost.centered = pose.centered
	ghost.offset = pose.offset
	ghost.flip_h = pose.flip_h
	ghost.flip_v = pose.flip_v
	ghost.modulate.a = opacity
	ghost.top_level = true
	ghost.z_as_relative = false
	ghost.z_index = 24
	if attack_still:
		ghost.name = "ZemerAttackStill"
		var material := ShaderMaterial.new()
		material.shader = ATTACK_EDGE_FADE
		material.set_shader_parameter("draw_size", ghost.get_rect().size)
		material.set_shader_parameter("draw_center", ghost.get_rect().get_center())
		ghost.material = material
		ghost.z_index = pose.z_index + (z_index if pose.z_as_relative else 0) - 1
	else:
		_apply_vanish_ghost_glow(ghost)
	parent.add_child(ghost)
	ghost.global_transform = pose.global_transform
	if attack_still:
		ghost.global_position += Vector2(-facing * 16.0, -2.0)
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, duration)
	if not drift.is_zero_approx():
		fade.parallel().tween_property(ghost, "global_position", ghost.global_position + drift, duration)
	fade.tween_callback(ghost.queue_free)


func _spawn_reappear_orb(duration: float) -> void:
	var orb := _make_vanish_orb()
	orb.name = "ReappearOrb"
	var full_scale := orb.scale
	orb.scale = full_scale * 0.025
	var orb_material := orb.material as ShaderMaterial
	orb_material.set_shader_parameter("fill", 1.0)

	# Reverse the vanish: expand the white core, then clear it into a fading rim.
	var reveal := orb.create_tween().set_parallel(true)
	reveal.tween_property(orb, "scale", full_scale, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal.tween_property(orb_material, "shader_parameter/fill", 0.0, duration * 0.62).set_delay(duration * 0.18)
	reveal.tween_property(orb, "modulate:a", 0.0, duration * 0.64).set_delay(duration * 0.36)
	reveal.chain().tween_callback(orb.queue_free)


func _spawn_vanish_fog(reverse_effect: bool, duration_override: float = -1.0) -> void:
	# A pure-white central disk softens into a transparent circular fog edge.
	# Fine particles expand on vanish and converge on reappearance.
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		scene_root = get_parent()
	if scene_root == null:
		return
	if vanish_radial_shader == null:
		vanish_radial_shader = Shader.new()
		vanish_radial_shader.code = "shader_type canvas_item;\nvoid fragment() {\n vec2 centered = UV * 2.0 - vec2(1.0);\n float radius = length(centered);\n float ring = exp(-pow(abs(radius - 0.70) / 0.105, 2.0));\n float haze = (1.0 - smoothstep(0.0, 0.92, radius)) * 0.26;\n COLOR = vec4(0.83, 0.91, 1.0, (ring * 0.85 + haze) * COLOR.a);\n}"
	var radius: float = maxf(20.0, vanish_glow_radius) * 1.65
	var glow: Polygon2D = Polygon2D.new()
	glow.name = "ZemerWhiteFogGradient"
	glow.polygon = PackedVector2Array([Vector2(-radius, -radius), Vector2(radius, -radius), Vector2(radius, radius), Vector2(-radius, radius)])
	glow.uv = PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)])
	var glow_material: ShaderMaterial = ShaderMaterial.new()
	glow_material.shader = vanish_radial_shader
	glow.material = glow_material
	glow.z_as_relative = false
	glow.z_index = 25
	scene_root.add_child(glow)
	glow.global_position = global_position + Vector2(0.0, -24.0)
	glow.modulate.a = 0.95
	glow.scale = Vector2.ONE * 1.10
	var duration: float = maxf(0.02, duration_override) if duration_override > 0.0 else maxf(0.12, vanish_reappear_duration if reverse_effect else vanish_flash_duration)
	if reverse_effect:
		_spawn_reappear_orb(duration)
	if reverse_effect and _has_animation(&"appear") and zemer_sprite.sprite_frames.get_frame_count(&"appear") > 0:
		var pose := AnimatedSprite2D.new()
		pose.sprite_frames = zemer_sprite.sprite_frames
		pose.texture_filter = texture_filter
		pose.centered = zemer_sprite.centered
		pose.offset = zemer_sprite.offset
		pose.flip_h = zemer_sprite.flip_h
		pose.z_as_relative = false
		pose.z_index = 24
		scene_root.add_child(pose)
		pose.global_transform = zemer_sprite.global_transform
		var clip_units := 0.0
		for frame_index in range(pose.sprite_frames.get_frame_count(&"appear")):
			clip_units += pose.sprite_frames.get_frame_duration(&"appear", frame_index)
		var clip_fps := pose.sprite_frames.get_animation_speed(&"appear")
		pose.play(&"appear", clip_units / (clip_fps * duration) if clip_fps > 0.0 else 1.0)
		var fade := pose.create_tween()
		fade.tween_property(pose, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fade.tween_callback(pose.queue_free)
	else:
		_spawn_vanish_ghost(scene_root, duration * 0.70)
	var glow_tween: Tween = get_tree().create_tween()
	glow_tween.set_parallel(true)
	glow_tween.tween_property(glow, "scale", Vector2(0.06, 0.12), duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if reverse_effect:
		glow_tween.tween_property(glow, "modulate:a", 1.0, duration * 0.48)
	else:
		glow_tween.tween_property(glow, "modulate:a", 0.0, duration)
	glow_tween.set_parallel(false)
	if reverse_effect:
		glow_tween.tween_property(glow, "modulate:a", 0.0, duration * 0.52)
	glow_tween.tween_callback(Callable(glow, "queue_free"))
	for i in range(maxi(4, vanish_fog_puff_count * 2)):
		var speck: Polygon2D = Polygon2D.new()
		var count: int = 9
		var rr: float = randf_range(1.8, 5.2)
		var points: PackedVector2Array = PackedVector2Array()
		for j in range(count):
			var theta: float = TAU * float(j) / float(count)
			points.append(Vector2(cos(theta), sin(theta)) * rr)
		speck.polygon = points
		speck.color = Color(1.0, 1.0, 1.0, randf_range(0.55, 0.9))
		speck.z_as_relative = false
		speck.z_index = 26
		scene_root.add_child(speck)
		var angle: float = randf() * TAU
		var radial_direction: Vector2 = Vector2(cos(angle), sin(angle))
		var destination: Vector2 = radial_direction * randf_range(radius * 0.55, radius * 1.35)
		var center: Vector2 = global_position + Vector2(0, -24.0)
		speck.global_position = center + (destination if reverse_effect else Vector2.ZERO)
		var movement_tween: Tween = get_tree().create_tween()
		movement_tween.set_parallel(true)
		movement_tween.tween_property(speck, "global_position", center if reverse_effect else center + destination, duration)
		movement_tween.tween_property(speck, "modulate:a", 0.0, duration)
		movement_tween.set_parallel(false)
		movement_tween.tween_callback(Callable(speck, "queue_free"))

func _finish_sprite_disappear_teleport() -> void:
	if state != MoveState.DISAPPEAR_SPRITE:
		return
	# X now vanishes in place. Its tiny upward hop is its only displacement;
	# gravity stays locked while invisible and resumes on visible reappearance.
	disappear_hidden_gravity_locked = true
	_end_action()
	if state == MoveState.FREE:
		zemer_sprite.visible = false
		velocity = Vector2.ZERO

func _start_manual_vanish() -> bool:
	_start_disappear()
	return true


func _start_counter_wait() -> void:
	if flow_mode_enabled:
		parry_guard_remaining = 0.0
	_begin_action(MoveState.PARRY_WAIT, ANIM_COUNTER)
	counter_cooldown_time = 0.0 if flow_mode_enabled else parry_cooldown


func _can_parry() -> bool:
	return not dead and not _is_vanished() and state == MoveState.PARRY_WAIT and (register_as_player or zemer_sprite.frame >= 3) and (counter_holding or zemer_sprite.frame <= 8)


func _confirm_parry(source: Node, focus_counter := false, attack_origin := Vector2.INF) -> void:
	parry_guard_remaining = PARRY_GUARD_SECONDS
	if focus_counter and is_instance_valid(source) and source.has_method(&"receive_dash_parry"):
		if source.receive_dash_parry(playable_counter_damage, global_position):
			parry_damage_source = source
	if flow_echo_enabled:
		var target := source as Node2D
		var aim := attack_origin
		if not aim.is_finite():
			aim = target.global_position if is_instance_valid(target) else _flow_echo_forward_target(facing)
		_queue_flow_echo_followup(&"counter", aim)
	elif _rest_echo_available():
		var target := _resolve_enemy(source) if is_instance_valid(source) else null
		if target == null:
			target = _find_nail_lock_target()
		_assist_with_rest_echo(target)
	parry_succeeded.emit(source)


func block_parried_attack_against(target: Node2D) -> void:
	parried_attack_targets[target.get_instance_id()] = true


func is_current_attack_parried_by(target: Node2D) -> bool:
	return _is_attacking() and parried_attack_targets.has(target.get_instance_id())


func _start_counter_retaliation(source: Node, strike := true, attack_origin := Vector2.INF) -> void:
	var focus_counter := strike and register_as_player and state == MoveState.PARRY_WAIT
	_begin_action(MoveState.PARRY_COUNTER, ANIM_COUNTER, counter_damage, "" if register_as_player else "bigcut")
	_confirm_parry(source, focus_counter, attack_origin)
	if strike:
		_set_scripted_hits([{"first": 11, "last": 13, "shape": "counter"}])
	if register_as_player:
		velocity.x = 0.0
	if _has_animation(ANIM_COUNTER):
		var last: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_COUNTER) - 1
		zemer_sprite.set_frame_and_progress(mini(9, maxi(0, last)), 0.0)


func try_parry_nail(nail_position: Vector2, sender: Node) -> bool:
	if is_waiting_to_engage():
		return try_parry_melee(nail_position, sender)
	if not _can_parry():
		if not flow_echo_enabled or body_collision == null or body_collision.shape == null:
			return false
		var bounds := body_collision.global_transform * body_collision.shape.get_rect()
		return try_flow_echo_rescue(nail_position.clamp(bounds.position, bounds.end), nail_position, sender)
	var toward_nail := signf(nail_position.x - global_position.x)
	if toward_nail != 0.0:
		facing = toward_nail
	_start_counter_retaliation(sender, false)
	_play_weapon_clash(global_position + Vector2(facing * 34.0, 8.0))
	return true


func try_reflect_shockwave(wave: Node2D, incoming_speed: float, sender: Node2D) -> bool:
	if not register_as_player or not _can_parry() or is_zero_approx(incoming_speed):
		return false
	facing = -signf(incoming_speed)
	wave.scale.x *= -1.0
	GroundWave.track(wave, self, GroundWave.reflected_speed(incoming_speed))
	_start_counter_retaliation(sender, false)
	_play_weapon_clash(global_position + Vector2(facing * 34.0, 8.0))
	return true


func _start_dodge() -> void:
	_begin_action(MoveState.DODGE, ANIM_DODGE)
	invulnerability_time = maxf(invulnerability_time, dodge_invulnerability)


func _update_action_movement(delta: float) -> void:
	if is_counter_knocked_out():
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		boss_knockout_remaining = maxf(0.0, boss_knockout_remaining - delta)
		if boss_knockout_remaining == 0.0:
			_depart_for_air_attack(_return_from_counter_knockout)
		return
	if _is_boss_hyper_dash():
		_update_boss_hyper_dash(delta)
		return
	if is_waiting_to_engage():
		velocity.x = 0.0
		return
	if state == MoveState.AIR_CUT_CHASE:
		_update_playable_air_cut_chase(delta)
		return
	if rage_finisher and state == MoveState.SLAM:
		_update_rage_finisher_movement()
		return
	if (rage_landed and state == MoveState.AIR_CUT_QUICK) or state == MoveState.AIR_CUT_ARRIVAL:
		velocity.x = 0.0
		return
	# These Godot clips split the original dash into wind-up and crossing poses.
	match state:
		MoveState.DASH_ANTIC:
			var windup := zemer_sprite.frame >= 1 and zemer_sprite.frame < 4
			zemer_sprite.speed_scale = _attack_playback_scale() * (1.1 if windup else 1.0)
		MoveState.HYPER_DASH:
			var crossing := zemer_sprite.frame >= 5 and hyper_dash_pause_left <= 0.0
			var crossing_rate := 1.75 if ai_enabled and not ai_single_pass else 1.5
			zemer_sprite.speed_scale = _attack_playback_scale() * (crossing_rate if crossing else 1.0)
		MoveState.DISAPPEAR_SPRITE:
			zemer_sprite.speed_scale = _attack_playback_scale() * 2.0
	if state in [MoveState.AERIAL_TURN, MoveState.AERIAL_RETURN_TURN]:
		velocity.x = 0.0
		return
	if state == MoveState.AIR_REENTRY:
		if not manual_air_diving:
			current_action_time += delta
			if not zemer_sprite.is_playing() and current_action_time >= maxf(1.6, _current_animation_duration() + 1.0):
				reentry_followup = &""
				_end_action()
				return
		var launch_frame := 4 if manual_air_diving else kick_launch_frame
		if manual_air_diving and reentry_followup in WAVE_REENTRIES:
			launch_frame = zemer_sprite.sprite_frames.get_frame_count(ANIM_AIR_DESCENT) - 1
		if reentry_followup == &"rage_landing":
			# Start moving on the tucked dive pose, then hold the streak until landing.
			launch_frame = mini(LONG_COMBO_DIVE_LAUNCH_FRAME, zemer_sprite.sprite_frames.get_frame_count(ANIM_AIR_DESCENT) - 1)
		elif zemer_sprite.animation == ANIM_AIR_DESCENT and reentry_followup in [&"air_cut_landing", &"long_combo_landing"]:
			var last_frame := zemer_sprite.sprite_frames.get_frame_count(ANIM_AIR_DESCENT) - 1
			if zemer_sprite.frame < last_frame:
				velocity = Vector2.ZERO
				return
			zemer_sprite.play(ANIM_QUICK_AIRATTACK)
			zemer_sprite.set_frame_and_progress(0, 0.0)
			zemer_sprite.pause()
		if zemer_sprite.frame < launch_frame and zemer_sprite.is_playing():
			velocity = Vector2.ZERO
		else:
			velocity = reentry_dash_velocity
			var remaining_x := reentry_landing_x - global_position.x
			velocity.x = signf(remaining_x) * minf(absf(velocity.x), absf(remaining_x) / maxf(delta, 0.001))
		return
	if state == MoveState.HYPER_DASH:
		velocity.x = 0.0
		if hyper_dash_pause_left > 0.0:
			hyper_dash_pause_left = maxf(0.0, hyper_dash_pause_left - delta)
			if hyper_dash_pause_left <= 0.0:
				hyper_dash_pass_index += 1
				if ai_enabled:
					zemer_sprite.show()
					_spawn_vanish_fog(true, 0.12)
				var held := _held_horizontal_direction()
				if ai_enabled:
					hyper_dash_direction *= -1.0
				elif held != 0.0:
					hyper_dash_direction = held
				facing = hyper_dash_direction
				hyper_dash_pass_start_x = global_position.x
				hit_this_window.clear()
				zemer_sprite.play(ANIM_THRUST)
				zemer_sprite.set_frame_and_progress(5 if ai_enabled else 3, 0.0)
				_apply_facing()
			return
		if zemer_sprite.frame >= 5:
			var remaining := maxf(0.0, hyper_dash_pass_distance - absf(global_position.x - hyper_dash_pass_start_x))
			var speed := hyper_dash_speed * maxf(1.0, hyper_dash_speed_multiplier_corrected)
			velocity.x = hyper_dash_direction * minf(speed, remaining / maxf(0.0001, delta))
		return
	if state == MoveState.LONG_WAVE:
		velocity = Vector2.ZERO
		if zemer_sprite.is_playing():
			return
		if zemer_sprite.animation == ANIM_AIR_DESCENT:
			if is_on_floor():
				_start_long_combo_wave()
			else:
				velocity = Vector2(-facing * 0.65, 1.0) * chained_kick_landing_down_speed
		else:
			_on_animation_finished()
		return
	if state == MoveState.LONG_COMBO:
		_update_long_combo_crossing(delta)
		return
	if state == MoveState.DISAPPEAR:
		_update_disappear_effect(delta)
		return
	current_action_time += delta
	if aerial_strike_launch_pending and state in [MoveState.JUMP_STRIKE, MoveState.AERIAL]:
		# Frame callback is the primary trigger; this guards against a fast
		# animation that advances multiple sprites between physics ticks.
		_try_launch_aerial_on_sprite_frame()
		if aerial_strike_launch_pending:
			velocity.x = 0.0
			return
	if state == MoveState.NAIL_PREPARE:
		if ai_enabled and ai_nail_plan == 2 and zemer_sprite.frame >= 4:
			ai_nail_plan = 0
			_start_nail_throw()
			return
		velocity = Vector2.ZERO
		_update_nail_preparation_facing()
		if register_as_player and not ai_enabled:
			if not nail_followup_held:
				_finish_nail_teleport()
				return
			nail_followup_elapsed += delta
			if nail_followup_elapsed >= NAIL_FOLLOWUP_HOLD_SECONDS - 0.000001:
				nail_followup_held = false
				_start_nail_airattack_dash()
		return
	if state == MoveState.AIR_WAVE_PREPARE:
		# Air R's frame 9 must finish before the downwards dash begins.
		velocity = Vector2.ZERO
		return
	if state == MoveState.NAIL_AIRATTACK:
		velocity = Vector2.ZERO
		if not nail_ballistic_landed:
			var remaining := nail_ballistic_target - global_position
			var step := remaining.limit_length(nail_followup_travel_speed * delta)
			var samples := 1
			if register_as_player:
				nail_trail_remaining -= delta
				if not flow_echo_enabled and nail_trail_remaining <= 0.0 and step.length_squared() > 900.0:
					_spawn_vanish_ghost(self, FLOW_TRAIL_LIFETIME if flow_mode_enabled else 0.12, FLOW_ALPHA if flow_mode_enabled else 0.24)
					nail_trail_remaining = FLOW_TRAIL_INTERVAL if flow_mode_enabled else lerpf(0.055, 0.038, _low_health_bonus_percent() / 55.0)
				_update_attack_frame()
				if active_window >= 0:
					samples = clampi(ceili(step.length() / 36.0), 1, 12)
			for index in samples:
				var collision := move_and_collide(step / float(samples))
				if register_as_player and active_window >= 0:
					_update_attack_hits()
				if collision != null:
					nail_ballistic_landed = true
					break
			nail_ballistic_landed = nail_ballistic_landed or step.is_equal_approx(remaining)
		return

	if state == MoveState.AIR_KICK and kick_chain_mode == 3:
		# Aiming already updates during the aerial hover, not only while dashing.
		_update_nail_kick_mouse_aim()
		current_action_limit = maxf(current_action_limit, current_action_time + 0.4)
		if nail_kick_hover_remaining > 0.0:
			nail_kick_hover_remaining = maxf(0.0, nail_kick_hover_remaining - delta)
			velocity = Vector2.ZERO
			if nail_kick_hover_remaining <= 0.0:
				zemer_sprite.play(ANIM_AIR_KICK)
			return
		if nail_kick_dash_started:
			nail_kick_dash_elapsed += delta
			_set_nail_homing_velocity()
			if kick_last_frame_held:
				return
	if state == MoveState.AIR_KICK and kick_chain_mode == 1 and kick_last_frame_held:
		# Hold frame 7 while the full diagonal dash finishes on the floor.
		current_action_limit = maxf(current_action_limit, current_action_time + 0.5)
		if not is_on_floor():
			velocity.x = facing * chained_kick_dive_forward_speed
			velocity.y = maxf(velocity.y, chained_kick_landing_down_speed)
		else:
			velocity = Vector2.ZERO
		return
	if airborne_hovering:
		var dash_start: int = kick_launch_frame if state == MoveState.AIR_KICK else maxi(0, descent_hit_frame - 1)
		if zemer_sprite.frame < dash_start:
			# Hold completely still. Gravity is suppressed during this phase.
			velocity = Vector2.ZERO
			current_action_limit = maxf(current_action_limit, current_action_time + 0.5)
			return
		airborne_hovering = false
		airborne_diving = true
		if state == MoveState.AIR_KICK:
			kick_dash_started = true
			if kick_chain_mode == 3:
				nail_kick_dash_started = true
				_set_nail_homing_velocity()
			else:
				velocity.x = facing * chained_kick_dive_forward_speed
				velocity.y = chained_kick_landing_down_speed
		else:
			var dive_scale := _airattack_speed_multiplier() if state == MoveState.AIR_CUT_QUICK else 1.0
			velocity.x = facing * descent_forward_speed * dive_scale
			velocity.y = descent_minimum_down_speed * dive_scale
			if state == MoveState.AIR_CUT_QUICK and not is_on_floor():
				_hold_airattack_dive_pose()
	if airborne_impact_frame_held and not is_on_floor():
		# Do not time out while the strike sprite is held in mid-air.
		current_action_limit = maxf(current_action_limit, current_action_time + 0.5)
	if state == MoveState.AIR_DESCENT and airborne_diving and not airborne_impact_frame_held and not is_on_floor() and not long_combo_dive:
		var impact_frame: int = mini(descent_hit_frame, zemer_sprite.sprite_frames.get_frame_count(zemer_sprite.animation) - 1)
		if zemer_sprite.frame >= impact_frame:
			# Hold hit sprite until landing, then finish the animation.
			airborne_impact_frame_held = true
			zemer_sprite.set_frame_and_progress(impact_frame, 0.0)
			zemer_sprite.pause()
			current_action_limit = maxf(current_action_limit, current_action_time + 0.5)
	if state == MoveState.SLAM and ground_slam_was_in_air and not is_on_floor():
		current_action_limit = maxf(current_action_limit, current_action_time + 0.25)
	if (state == MoveState.AIR_DESCENT or state == MoveState.AIR_CUT_QUICK) and not is_on_floor():
		# Don't end the attack/disappear before it physically touches the ground.
		current_action_limit = maxf(current_action_limit, current_action_time + 0.25)
	if current_action_time >= current_action_limit and not aerial_waiting_for_landing and not _estocada_effect_pending():
		if state == MoveState.DISAPPEAR_SPRITE:
			_finish_sprite_disappear_teleport()
		elif state == MoveState.AIR_DESCENT or state == MoveState.AIR_CUT_QUICK:
			if is_on_floor():
				_end_action()
			else:
				_wait_for_descent_landing()
		elif state == MoveState.AIR_KICK:
			if is_on_floor():
				_finish_air_kick()
			else:
				_end_action()
		else:
			_end_action()
		return
	if aerial_strike_landed and state in [MoveState.AERIAL, MoveState.JUMP_STRIKE]:
		velocity.x = 0.0
		return
	if aerial_waiting_for_landing:
		if state == MoveState.AIR_DESCENT or state == MoveState.AIR_CUT_QUICK:
			velocity.x = 0.0
			var dive_scale := _airattack_speed_multiplier() if state == MoveState.AIR_CUT_QUICK else 1.0
			velocity.y = maxf(velocity.y, descent_minimum_down_speed * dive_scale)
		elif state == MoveState.JUMP_STRIKE or state == MoveState.AERIAL:
			# Both aerial moves keep their full dash speed until they land.
			velocity.x = _aerial_travel_direction() * aerial_strike_forward_speed
		else:
			velocity.x = move_toward(velocity.x, facing * aerial_forward_speed * 0.20, aerial_forward_speed * delta * 2.0)
		return

	match state:
		MoveState.PRIMARY_SLASH, MoveState.POGO:
			var movement := _held_horizontal_direction()
			if state == MoveState.PRIMARY_SLASH and not is_zero_approx(movement):
				facing = signf(movement)
				_apply_facing()
			var speed := _player_run_speed() if register_as_player and not ai_enabled else walk_speed
			var desired := _with_dash_jump_carry(movement * speed)
			velocity.x = move_toward(velocity.x, desired, walk_speed * 10.0 * delta * (FLOW_RUN_MULTIPLIER if flow_mode_enabled else 1.0))
		MoveState.BASIC:
			velocity.x = move_toward(velocity.x, 0.0, walk_speed * 8.0 * delta)
		MoveState.DASH_ANTIC:
			var backstep := zemer_sprite.frame in [2, 3] and not _has_animation(ANIM_BOSS_HYPER_DASH)
			velocity.x = -facing * walk_speed * 2.0 if backstep else 0.0
		MoveState.DASH:
			# Exactly one continuous slide, through the flurry on sprites 9 to 12.
			var frame_now: int = zemer_sprite.frame
			velocity.x = (facing * dash_slide_speed
				if frame_now >= dash_slide_start_frame and frame_now <= dash_slide_end_frame
				else 0.0)
		MoveState.AIR_WAVE_DASH:
			# Only after preparation is over: airshockwave downward dash.
			if is_on_floor():
				velocity = Vector2.ZERO
			else:
				velocity = Vector2(facing * descent_forward_speed, descent_minimum_down_speed) * maxf(0.1, r_air_dash_speed_multiplier)
		MoveState.AIR_DESCENT, MoveState.AIR_CUT_QUICK:
			if not is_on_floor():
				descent_off_ground_seen = true
			if airborne_appearance_grounded or (descent_off_ground_seen and is_on_floor()):
				airborne_appearance_grounded = true
				velocity = Vector2.ZERO
			else:
				var dive_scale := _airattack_speed_multiplier() if state == MoveState.AIR_CUT_QUICK else 1.0
				velocity.x = facing * descent_forward_speed * dive_scale
				velocity.y = maxf(velocity.y, descent_minimum_down_speed * dive_scale)
		MoveState.DISAPPEAR:
			velocity.x = facing * disappear_slide_speed if disappear_slide_active else 0.0
		MoveState.LARGE_SHOCKWAVE:
			velocity.x = 0.0
			_aim_large_shockwave()
		MoveState.AIR_KICK:
			if kick_chain_mode != 0:
				# M/B aim down at the ground; nail mode 3 aims AT THE ENEMY.
				if kick_chain_mode == 3:
					if nail_kick_dash_started:
						_set_nail_homing_velocity()
					else:
						velocity = Vector2.ZERO
				elif airborne_diving and not is_on_floor():
					velocity.x = facing * chained_kick_dive_forward_speed
					velocity.y = maxf(velocity.y, chained_kick_landing_down_speed)
				elif is_on_floor():
					velocity = Vector2.ZERO
			else:
				# U: original regular jumping kick.
				if not kick_dash_started and zemer_sprite.frame >= kick_launch_frame:
					kick_dash_started = true
					kick_dash_remaining = kick_dash_duration
				if kick_dash_remaining > 0.0:
					kick_dash_remaining = maxf(0.0, kick_dash_remaining - delta)
					velocity.x = facing * kick_diagonal_speed
					velocity.y = kick_down_speed
				else:
					velocity.x = move_toward(velocity.x, 0.0, walk_speed * 4.0 * delta)
		MoveState.AERIAL:
			velocity.x = _aerial_travel_direction() * aerial_strike_forward_speed
		MoveState.JUMP_STRIKE:
			# Continuous aggressive horizontal travel, from takeoff to landing.
			velocity.x = facing * aerial_strike_forward_speed
		MoveState.THRUST, MoveState.ESTOCADA:
			velocity.x = 0.0
		MoveState.THROW_NAIL:
			# No unintended sliding during throwingnail.
			velocity.x = 0.0
		MoveState.HYPERCUT:
			velocity.x = 0.0
		MoveState.DISAPPEAR_SPRITE:
			# X hops vertically and stays over its original X coordinate.
			velocity.x = 0.0
		MoveState.SLAM:
			velocity.x = move_toward(velocity.x, 0.0, walk_speed * 8.0 * delta)
			if ground_slam_was_in_air and not is_on_floor():
				velocity.y = maxf(velocity.y, 1450.0)
		MoveState.SHOCKWAVE:
			var move_speed := walk_speed * QUICK_WAVE_WALK_SPEED * _held_horizontal_direction() if quick_ground_wave else 0.0
			velocity.x = move_toward(velocity.x, move_speed, walk_speed * 12.0 * delta)
		MoveState.PARRY_WAIT:
			velocity.x = move_toward(velocity.x, 0.0, walk_speed * 12.0 * delta)
			_update_counter_wait(delta)
		MoveState.SPIN:
			var speed := walk_speed if register_as_player else walk_speed * BOSS_SPIN_DASH_SPEED_MULTIPLIER
			velocity.x = facing * speed if zemer_sprite.frame >= 9 and zemer_sprite.frame <= 24 else 0.0
		MoveState.STANDING_COUNTER:
			if ai_enabled:
				velocity.x = 0.0
			else:
				var walk_input := _held_horizontal_direction()
				velocity.x = move_toward(velocity.x, walk_input * walk_speed, walk_speed * 10.0 * delta)
		MoveState.PARRY_COUNTER:
			velocity.x = 0.0 if register_as_player else facing * counter_short_lunge_speed
		MoveState.DODGE:
			velocity.x = -facing * walk_speed * 3.0 * (FLOW_DASH_MULTIPLIER if flow_mode_enabled else 1.0)
		MoveState.MOVEMENT_DASH:
			velocity.x = facing * movement_dash_active_speed


func _update_counter_wait(delta: float) -> void:
	if counter_holding:
		counter_hold_left -= delta
		if counter_hold_left <= 0.0:
			_end_action()
		return

	if not _has_animation(ANIM_COUNTER):
		_end_action()
		return
	var last_frame: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_COUNTER) - 1
	if not register_as_player:
		# ZCInit uses sprites 0–2. ZCIdle opens the actual parry window.
		if zemer_sprite.frame >= 3:
			counter_holding = true
			counter_hold_left = 0.42
		return
	if zemer_sprite.frame >= mini(8, maxi(0, last_frame)):
		zemer_sprite.set_frame_and_progress(mini(8, maxi(0, last_frame)), 0.0)
		zemer_sprite.pause()
		counter_holding = true
		counter_hold_left = parry_hold_duration


func _animation_progress() -> float:
	if zemer_sprite == null or zemer_sprite.sprite_frames == null:
		return 0.0
	var animation_name: StringName = zemer_sprite.animation
	if not zemer_sprite.sprite_frames.has_animation(animation_name):
		return 0.0
	var count: int = maxi(1, zemer_sprite.sprite_frames.get_frame_count(animation_name))
	return clampf((float(zemer_sprite.frame) + zemer_sprite.frame_progress) / float(count), 0.0, 1.0)


func _set_scripted_hits(hit_data: Array[Dictionary]) -> void:
	scripted_hits = hit_data.duplicate(true)
	active_window = -1


func _on_zemer_frame_changed() -> void:
	if dead or is_counter_knocked_out():
		_align_defeat_frame()
		return
	if boss_windup_remaining > 0.0 or _try_hold_boss_windup():
		return
	if is_waiting_to_engage() and zemer_sprite.animation == ANIM_CHILL:
		_apply_facing()
	if not register_as_player and state == MoveState.DASH_ANTIC:
		if zemer_sprite.frame == 7:
			_combat_cue(&"blade")
		elif zemer_sprite.frame == 11:
			_combat_cue(&"dash_intro")
	if _is_boss_hyper_dash() and zemer_sprite.animation == ANIM_BOSS_COMBO_DASH:
		if zemer_sprite.frame >= BOSS_COMBO_DASH_FLIP and facing == hyper_dash_direction:
			facing = -hyper_dash_direction
			_apply_facing()
		_update_attack_frame()
	elif _is_boss_hyper_dash() and zemer_sprite.frame == HYPER_DASH_HOLD_FRAME and not boss_hyper_dash_finishing:
		zemer_sprite.pause()
	elif _is_boss_hyper_dash() and zemer_sprite.frame > HYPER_DASH_HOLD_FRAME:
		_update_attack_frame()
	_update_pogo_orb()
	if state == MoveState.DISAPPEAR_SPRITE and zemer_sprite.animation == ANIM_DISAPPEAR:
		var last := zemer_sprite.sprite_frames.get_frame_count(ANIM_DISAPPEAR) - 1
		if zemer_sprite.frame >= maxi(0, last - 1):
			_start_disappear(true)
			return
	if state == MoveState.AERIAL:
		_sync_aerial_slash()
	# Jump and dash when the current aerial's launch frame is shown.
	_try_launch_aerial_on_sprite_frame()
	# Counter/parry, slam, and dodge get a body collider fitted to EACH frame.
	_sync_frame_body_collision()
	# Exactly frame 3 of throwingnail launches the real nail Area2D.
	if state == MoveState.THROW_NAIL and not nail_throw_released:
		if zemer_sprite.frame >= mini(maxi(0, nail_throw_frame), zemer_sprite.sprite_frames.get_frame_count(ANIM_THROW_NAIL) - 1):
			_release_nail()
	if turn_in_progress and zemer_sprite.animation == ANIM_TURN:
		var count: int = zemer_sprite.sprite_frames.get_frame_count(ANIM_TURN)
		var switch_frame: int = maxi(1, int(count / 2.0))
		if not turn_flip_completed and zemer_sprite.frame >= switch_frame:
			turn_flip_completed = true
			facing = turn_target_facing
			_apply_facing()
	# X: tiny rising hop, with gravity locked from frame 4 and throughout
	# invisibility. Reset only when the sprite is visibly revealed.
	if state == MoveState.DISAPPEAR_SPRITE and zemer_sprite.frame >= disappear_gravity_off_frame:
		disappear_hidden_gravity_locked = true
		velocity.y = -absf(disappear_frame4_rise_speed)
	# Keep weapon clashes and wave releases synchronized to their drawn frames.
	if state in [MoveState.PRIMARY_SLASH, MoveState.HYPERCUT, MoveState.SHOCKWAVE, MoveState.LARGE_SHOCKWAVE, MoveState.AIR_WAVE_DASH, MoveState.LONG_WAVE]:
		_update_attack_frame()


func _sync_aerial_slash() -> bool:
	var area := attack_areas.get("aerial") as Area2D
	if area == null or zemer_sprite.animation != ANIM_AERIAL:
		return false
	if aerial_waiting_for_landing:
		return true
	if area.find_children("*", "CollisionShape2D", false, false).is_empty():
		return false
	var art: AnimatedSprite2D
	for child: Node in area.get_children():
		if child is AnimatedSprite2D:
			art = child as AnimatedSprite2D
			break
	var clip: StringName = &"aerial"
	var effect_frames := 0
	if art != null and art.sprite_frames != null:
		if not art.sprite_frames.has_animation(clip):
			clip = &"default"
		if art.sprite_frames.has_animation(clip):
			effect_frames = art.sprite_frames.get_frame_count(clip)
	var last_body_frame := zemer_sprite.sprite_frames.get_frame_count(ANIM_AERIAL) - 1
	var index := zemer_sprite.frame - mini(6, last_body_frame)
	var frame := zemer_sprite.frame
	var window := -1
	if frame >= 6 and frame <= 7:
		window = 0
	elif frame >= 9 and frame <= AERIAL_LAST_HIT_FRAME:
		window = 1
	if current_attack_area != area or active_window != window:
		_set_area_enabled(area, window >= 0)
		if window >= 0:
			hit_this_window.clear()
			_strike_cue()
	current_attack_area = area
	active_window = window
	var show_art := index >= 0 and index < effect_frames
	area.visible = show_art or window >= 0
	if art != null:
		art.visible = show_art
	if show_art:
		art.animation = clip
		art.pause()
		art.set_frame_and_progress(index, zemer_sprite.frame_progress)
	return true


func _estocada_effect_pending() -> bool:
	return state == MoveState.ESTOCADA and estocada_effect != null and (not estocada_effect_started or estocada_effect.is_playing())


func _update_estocada_effect() -> void:
	if not estocada_effect_started and zemer_sprite.frame >= mini(estocada_hit_frame, zemer_sprite.sprite_frames.get_frame_count(ANIM_ESTOCADA) - 1):
		estocada_effect_started = true
		active_window = 0
		hit_this_window.clear()
		_strike_cue()
		_set_area_enabled(current_attack_area, true)
		_play_effect_animation(current_attack_area)
	elif estocada_effect_started and active_window >= 0 and not estocada_effect.is_playing():
		active_window = -1
		_set_area_enabled(current_attack_area, false)


func _update_attack_frame() -> void:
	if state == MoveState.DISAPPEAR or manual_vanish_wait or boss_windup_remaining > 0.0:
		return
	if state == MoveState.AERIAL and _sync_aerial_slash():
		return
	if state == MoveState.ESTOCADA and estocada_effect != null:
		_update_estocada_effect()
		return
	if aerial_waiting_for_landing:
		return

	# Safeguard when fast animation playback skips the frame signal in physics.
	if state == MoveState.THROW_NAIL and not nail_throw_released and _has_animation(ANIM_THROW_NAIL):
		var release_frame: int = mini(maxi(0, nail_throw_frame), zemer_sprite.sprite_frames.get_frame_count(ANIM_THROW_NAIL) - 1)
		if zemer_sprite.frame >= release_frame:
			_release_nail()

	var frame_index: int = zemer_sprite.frame
	if not scripted_hits.is_empty():
		var next_window: int = -1
		for i: int in range(scripted_hits.size()):
			var hit_data: Dictionary = scripted_hits[i]
			if state == MoveState.HYPER_DASH and zemer_sprite.animation != ANIM_BOSS_COMBO_DASH:
				if is_zero_approx(velocity.x) or (not _is_boss_hyper_dash() and absf(global_position.x - hyper_dash_pass_start_x) >= hyper_dash_pass_distance):
					continue
			if frame_index >= int(hit_data["first"]) and frame_index <= int(hit_data["last"]):
				next_window = i
				break
		# Fast playback can skip the exact sprite-7 tick. Once reached,
		# retain the real hypercut visual and damage hitbox through the end
		# of its short impact hold, rather than flashing it for one frame.
		if state == MoveState.HYPERCUT and scripted_hits.size() > 0:
			var required_frame: int = int(scripted_hits[0]["first"])
			if frame_index >= required_frame or hypercut_hit_started:
				next_window = 0
		if next_window != active_window:
			active_window = next_window
			hit_this_window = {}
			_disable_all_attack_areas()
			current_attack_area = null
			if next_window >= 0:
				_strike_cue()
				var hitbox_name: String = String(scripted_hits[next_window]["shape"])
				if hitbox_name == "estocada" or hitbox_name == "hypercut":
					# Enable the actual dedicated Area2D for this strike.
					current_attack_area = attack_areas.get(hitbox_name) as Area2D
					if current_attack_area != null:
						_set_area_enabled(current_attack_area, true)
						_play_effect_animation(current_attack_area)
						if hitbox_name == "hypercut" and state == MoveState.HYPERCUT:
							hypercut_hit_started = true
				else:
					var effect_name: String = "aerialcut" if state == MoveState.AIR_KICK else "bigcut"
					var visual_area: Area2D = attack_areas.get(effect_name) as Area2D
					if slash_area != null and slash_hitboxes.has(hitbox_name):
						current_attack_area = slash_area
						if visual_area != null and not (register_as_player and state == MoveState.PARRY_COUNTER) and state not in [MoveState.LONG_WAVE, MoveState.LONG_COMBO, MoveState.SPIN, MoveState.STANDING_COUNTER, MoveState.PRIMARY_SLASH, MoveState.AIR_DESCENT, MoveState.AIR_CUT_QUICK, MoveState.NAIL_AIRATTACK, MoveState.AIR_WAVE_DASH, MoveState.HYPER_DASH]:
							# HYPER_DASH uses ONLY the already authored slash CollisionShape2D.
							# No bigcut or other extra visual slash should appear.
							visual_area.visible = true
							_play_effect_animation(visual_area)
					else:
						if state == MoveState.STANDING_COUNTER:
							return
						current_attack_area = visual_area
						if current_attack_area != null:
							_set_area_enabled(current_attack_area, true)
							_play_effect_animation(current_attack_area)
	else:
		var ratio: float = _animation_progress()
		var new_window: int = -1
		for i: int in range(current_attack_windows.size()):
			var window: Vector2 = current_attack_windows[i]
			if ratio >= window.x and ratio <= window.y:
				new_window = i
				break

		if new_window != active_window:
			active_window = new_window
			if new_window >= 0:
				_strike_cue()
			hit_this_window.clear()
			if percentage_slash_hitbox != "":
				# Activate only the dedicated CollisionShape2D for this attack.
				# No aerialcut Area2D, bigcut, other slash hitboxes, or visual FX.
				_disable_all_attack_areas()
				current_attack_area = null
				if active_window >= 0 and slash_area != null and slash_hitboxes.has(percentage_slash_hitbox):
					current_attack_area = slash_area
			elif current_attack_area != null:
				_set_area_enabled(current_attack_area, active_window >= 0)
				if active_window >= 0:
					_play_effect_animation(current_attack_area)

	_sync_slash_shape(_active_slash_shape())
	if not r_air_wave_fired and zemer_sprite.animation == ANIM_SHOCKWAVE and state in [MoveState.AIR_WAVE_DASH, MoveState.LONG_WAVE]:
		var r_release: int = mini(maxi(0, r_air_wave_frame7_corrected),
			maxi(0, zemer_sprite.sprite_frames.get_frame_count(ANIM_SHOCKWAVE) - 1))
		if frame_index >= r_release:
			r_air_wave_fired = true
			_spawn_shockwave_variant("rage" if register_as_player and rage_landed else "small", facing)
	if state == MoveState.SHOCKWAVE and frame_index >= _active_small_wave_release_frame() and not shockwave_fired:
		shockwave_fired = true
		_spawn_shockwaves()
	if state == MoveState.LARGE_SHOCKWAVE and frame_index >= _active_large_wave_release_frame() and not shockwave_fired:
		_aim_large_shockwave()
		shockwave_fired = true
		_spawn_shockwave_variant("large", facing)
	if state == MoveState.SLAM and not slam_wave_fired:
		# Midair slam impacts the physical ground; grounded slam releases on its frame.
		var maximum_frame: int = maxi(0, zemer_sprite.sprite_frames.get_frame_count(zemer_sprite.animation) - 1)
		var impact_frame: int = mini(slam_impact_frame, maximum_frame)
		if (ground_slam_was_in_air and is_on_floor() and (not rage_finisher or not airborne_hovering)) or (not ground_slam_was_in_air and frame_index >= impact_frame):
			slam_wave_fired = true
			if rage_finisher:
				zemer_sprite.play()
			attack_guard_time = GROUND_STAB_GUARD_SECONDS if register_as_player else IMPACT_GUARD_SECONDS
			if register_as_player or use_shared_ground_wave:
				_attack_voice(true)
				_combat_cue(&"land")
				if register_as_player:
					_spawn_playable_ground_waves(rage_finisher)
				else:
					ground_stab_impact.emit(global_position)
			else:
				_spawn_shockwave_variant("slam", -1.0)
				_spawn_shockwave_variant("slam", 1.0)
			_begin_slam_camera_shake()

	if not register_as_player and state == MoveState.PARRY_COUNTER and not scripted_hits.is_empty() and frame_index >= 12 and not shockwave_fired:
		shockwave_fired = true
		_spawn_shockwaves()


func _slash_shape_for_frame(fallback_hitbox: String, frame: int) -> CollisionShape2D:
	if state in FRAME_FITTED_SLASH_STATES:
		var key := "%sdmg%d" % [zemer_sprite.animation, frame]
		var fitted := slash_hitboxes.get(key) as CollisionShape2D
		if fitted != null:
			return fitted
	return slash_hitboxes.get(fallback_hitbox) as CollisionShape2D


func _active_slash_shape() -> CollisionShape2D:
	if slash_area == null or current_attack_area != slash_area or active_window < 0:
		return null
	var hitbox := percentage_slash_hitbox
	if not scripted_hits.is_empty():
		if active_window >= scripted_hits.size():
			return null
		hitbox = String(scripted_hits[active_window]["shape"])
	return _slash_shape_for_frame(hitbox, zemer_sprite.frame)


func _sync_slash_shape(shape: CollisionShape2D) -> void:
	# Geometry changes within an existing hit window. Keep its hit IDs intact.
	if enabled_slash_shape == shape:
		return
	if enabled_slash_shape != null:
		enabled_slash_shape.set_deferred("disabled", true)
	enabled_slash_shape = shape
	if enabled_slash_shape != null:
		enabled_slash_shape.set_deferred("disabled", false)


func parry_strike_shapes() -> Array[CollisionShape2D]:
	var shapes_to_check: Array[CollisionShape2D] = []
	if current_attack_area == null or active_window < 0 or dead or _is_vanished():
		return shapes_to_check
	if current_attack_area == slash_area:
		var shape := _active_slash_shape()
		if shape != null:
			shapes_to_check.append(shape)
	else:
		for child: Node in current_attack_area.get_children():
			if child is CollisionShape2D:
				shapes_to_check.append(child as CollisionShape2D)
	return shapes_to_check


func draw_extra_combat_hitboxes(debug: Node2D) -> void:
	if last_slash_gap != null and current_attack_area == slash_area and active_window >= 0:
		var frames: Vector2i = last_slash_gap.get_meta(&"gap_frames")
		if zemer_sprite.frame == frames.y:
			debug.draw_collision(last_slash_gap, debug.ATTACK, true)
	if is_instance_valid(flying_nail) and not nail_embedded:
		debug.draw_area_shapes(flying_nail, debug.PROJECTILE)
	for petal in active_slash_petals:
		debug.draw_area_shapes(petal.area, debug.ATTACK)


func try_weapon_clash(enemy_shapes: Array[CollisionShape2D], source: Node2D) -> bool:
	if not register_as_player or dead or enemy_shapes.is_empty():
		return false
	if clash_used and parry_guard_remaining > 0.0 and clash_source == source:
		return true
	if state != MoveState.PRIMARY_SLASH or clash_used:
		return false
	var hit_frames := Vector2i(1, 2) if primary_combo_step < 0 else PRIMARY_HIT_FRAMES[primary_combo_step]
	if zemer_sprite.frame < hit_frames.x - 1 or zemer_sprite.frame > hit_frames.y:
		return false
	var shape_name := descent_hitbox_name.to_lower() if primary_combo_step < 0 else "attackcombo"
	var blade := _slash_shape_for_frame(shape_name, maxi(hit_frames.x, zemer_sprite.frame))
	if blade == null or blade.shape == null:
		return false
	for enemy_blade in enemy_shapes:
		if enemy_blade == null or enemy_blade.shape == null:
			continue
		if not blade.shape.collide(blade.global_transform, enemy_blade.shape, enemy_blade.global_transform):
			continue
		var blade_bounds := blade.global_transform * blade.shape.get_rect()
		var enemy_bounds := enemy_blade.global_transform * enemy_blade.shape.get_rect()
		_finish_weapon_clash(source, blade_bounds.intersection(enemy_bounds).get_center())
		return true
	return false


func try_attack_parry(attack: CollisionShape2D, travel: Vector2, source: Node2D) -> bool:
	if not register_as_player or clash_used:
		return false
	var start := attack.global_transform
	start.origin -= travel
	for blade in parry_strike_shapes():
		if blade.shape == null:
			continue
		var contacts := blade.shape.collide_with_motion_and_get_contacts(
			blade.global_transform, Vector2.ZERO, attack.shape, start, travel)
		if contacts.size() >= 2:
			_finish_weapon_clash(source, contacts[0].lerp(contacts[1], 0.5))
			return true
	return false


func _finish_weapon_clash(source: Node2D, point: Vector2) -> void:
	clash_used = true
	clash_source = source
	if source.has_method(&"block_parried_attack_against"):
		source.block_parried_attack_against(self)
	_play_weapon_clash(point)
	_confirm_parry(source)


func _play_weapon_clash(point: Vector2, opacity := 1.0) -> void:
	if clash_timer == null:
		clash_timer = Timer.new()
		clash_timer.ignore_time_scale = true
		clash_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		clash_timer.one_shot = true
		clash_timer.timeout.connect(_restore_clash_speed)
		add_child(clash_timer)
	if not clash_pause_active:
		clash_pause_active = true
		clash_resume_scale = Engine.time_scale
		Engine.time_scale = clash_resume_scale * 0.1
	clash_timer.start(WEAPON_CLASH_SECONDS)
	_combat_cue(&"guard")
	shake_camera(5.0, 0.12)
	var spark := Polygon2D.new()
	var outline := PackedVector2Array()
	for index in 16:
		var radius := 31.0 if index % 2 == 0 else 5.0
		outline.append(Vector2.from_angle(TAU * float(index) / 16.0) * radius)
	spark.polygon = outline
	spark.color = Color(1.0, 0.92, 0.72, opacity)
	spark.z_as_relative = false
	spark.z_index = 30
	spark.top_level = true
	add_child(spark)
	spark.global_position = point
	var fade := spark.create_tween()
	fade.tween_property(spark, "modulate:a", 0.0, 0.14)
	fade.tween_callback(spark.queue_free)


func _restore_clash_speed() -> void:
	if clash_pause_active:
		Engine.time_scale = clash_resume_scale
		clash_pause_active = false


func _update_attack_hits() -> bool:
	if state == MoveState.POGO:
		var generation := action_generation
		_check_pogo_sweeps()
		if generation != action_generation or dead:
			return true
	if current_attack_area == null or active_window < 0:
		return false
	var strike_generation := action_generation
	var shapes_to_check := parry_strike_shapes()
	var earns_focus := state in [MoveState.PRIMARY_SLASH, MoveState.POGO, MoveState.BASIC]
	if register_as_player and state == MoveState.PRIMARY_SLASH and not clash_used:
		for enemy in get_tree().get_nodes_in_group(&"enemy"):
			if enemy.has_method(&"parry_strike_shapes") and try_weapon_clash(enemy.parry_strike_shapes(), enemy):
				break
	elif not register_as_player and is_instance_valid(ai_opponent) and ai_opponent.has_method(&"try_weapon_clash"):
		var parried: bool = ai_opponent.try_weapon_clash(shapes_to_check, self)
		if strike_generation != action_generation or dead:
			return true
		if parried:
			hit_this_window[ai_opponent.get_instance_id()] = true
	# Dedicated attack Areas also detect hurtboxes through their overlap lists.
	if current_attack_area != slash_area:
		for body: Node2D in current_attack_area.get_overlapping_bodies():
			_try_damage(body, current_damage, hit_this_window, true, earns_focus, current_attack_area)
			if strike_generation != action_generation or dead:
				return true
		for another_area: Area2D in current_attack_area.get_overlapping_areas():
			_try_damage(another_area, current_damage, hit_this_window, true, earns_focus, current_attack_area)
			if strike_generation != action_generation or dead:
				return true
	var gap_shape: CollisionShape2D
	if register_as_player and current_attack_area == slash_area and (state == MoveState.LONG_COMBO or state in FRAME_FITTED_SLASH_STATES):
		var key := "%s:%d" % [zemer_sprite.animation, zemer_sprite.frame]
		var candidate := slash_gap_shapes.get(key) as CollisionShape2D
		if candidate != null:
			var frames: Vector2i = candidate.get_meta(&"gap_frames")
			# Resolve the sweep once, as the next damage pose begins.
			if last_slash_damage_frame == frames.x:
				gap_shape = candidate
				last_slash_gap = candidate
				shapes_to_check.push_front(gap_shape)
	# Explicit shape checks let a one-frame strike hit before overlaps refresh.
	for shape_node: CollisionShape2D in shapes_to_check:
		if shape_node == null or shape_node.shape == null:
			continue
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		query.shape = shape_node.shape
		query.transform = shape_node.global_transform
		query.collision_mask = attack_collision_mask & ~slash_terrain_exclusion_mask
		query.collide_with_areas = true
		query.collide_with_bodies = true
		query.exclude = [get_rid()]
		for hit: Dictionary in get_world_2d().direct_space_state.intersect_shape(query, 64):
			var other: Object = hit.get("collider") as Object
			if other is Node:
				var previous_hits := last_slash_damage_hits if shape_node == gap_shape else {}
				_try_damage(other as Node, current_damage, hit_this_window, true, earns_focus, current_attack_area, previous_hits, shape_node)
				if strike_generation != action_generation or dead:
					return true
	if register_as_player and current_attack_area == slash_area:
		last_slash_damage_frame = zemer_sprite.frame
		last_slash_damage_hits = hit_this_window
	return false


func _check_pogo_sweeps() -> void:
	var shape := slash_hitboxes.get("pogo") as CollisionShape2D
	if not shape or not shape.shape:
		return
	var reach := (shape.global_transform * shape.shape.get_rect()).size * 0.5
	var center := shape.global_position
	var prior_center := pogo_previous_center
	pogo_previous_center = center
	var hit_active := active_window >= 0 and center.distance_to(prior_center) <= POGO_MAX_SWEEP_STEP
	var mask := attack_collision_mask & ~slash_terrain_exclusion_mask
	var generation := action_generation
	for enemy: Node in get_tree().get_nodes_in_group(&"enemy"):
		if enemy == self or not enemy is Node2D:
			continue
		var hurtbox := enemy.get_node_or_null("Hurtbox") as Area2D
		var hit_shape := _damage_shape(enemy as Node2D)
		if not hurtbox or not hurtbox.monitorable or (hurtbox.collision_layer & mask) == 0:
			continue
		if not hit_shape or not hit_shape.shape or hit_shape.disabled:
			continue
		var bounds := hit_shape.global_transform * hit_shape.shape.get_rect()
		var enemy_center := bounds.get_center()
		var id := enemy.get_instance_id()
		var old_center: Vector2 = pogo_enemy_centers.get(id, enemy_center)
		pogo_enemy_centers[id] = enemy_center
		if not hit_active or hit_this_window.has(id) or old_center.distance_to(enemy_center) > POGO_MAX_SWEEP_STEP:
			continue
		var from := prior_center - old_center
		var to := center - enemy_center
		if from.distance_squared_to(to) < 1.0:
			continue
		if _pogo_crosses_hurtbox(from, to, bounds.size * 0.5, reach):
			_try_damage(hurtbox, current_damage, hit_this_window, true, true, current_attack_area)
			if generation != action_generation or dead:
				return


func _pogo_crosses_hurtbox(from: Vector2, to: Vector2, half_size: Vector2, reach: Vector2) -> bool:
	# In relative space the hurtbox is stationary, even if both fighters are moving.
	var normalized_half := half_size / reach
	from /= reach
	to /= reach
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			var corner := normalized_half * Vector2(x, y)
			if Geometry2D.segment_intersects_circle(from, to, corner, 1.0) >= 0.0:
				return true
	# The straight sides between the rounded corners.
	var wide_half := normalized_half + Vector2.RIGHT
	var tall_half := normalized_half + Vector2.DOWN
	for half: Vector2 in [wide_half, tall_half]:
		var rect := Rect2(-half, half * 2.0)
		if rect.has_point(from) or rect.has_point(to):
			return true
		var edge := rect.end
		var sides := [rect.position, Vector2(edge.x, rect.position.y), edge, Vector2(rect.position.x, edge.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(from, to, sides[i], sides[(i + 1) % 4]) != null:
				return true
	return false


func _update_grounded_slash_recoil(delta: float) -> void:
	if is_zero_approx(grounded_slash_recoil):
		return
	if not is_on_floor() or state not in [MoveState.PRIMARY_SLASH, MoveState.FREE]:
		grounded_slash_recoil = 0.0
		return
	var next_speed := move_toward(grounded_slash_recoil, 0.0, 2050.0 * delta)
	var displacement := Vector2((grounded_slash_recoil + next_speed) * 0.5 * delta, 0.0)
	grounded_slash_recoil = 0.0 if move_and_collide(displacement) else next_speed

func _try_damage(collider: Node, amount: int, hit_ids: Dictionary, from_overlap := false, earns_focus := false,
		attack_area: Area2D = null, previous_hits: Dictionary = {}, contact_shape: CollisionShape2D = null, from_echo := false) -> void:
	# Terrain overlaps are never damage targets. They cannot impart
	# physics impulse through an Area2D, unlike the body collider.
	if collider is TileMapLayer or collider.is_in_group(&"terrain"):
		return
	var victim: Node2D = _resolve_enemy(collider)
	if victim == null:
		return
	if state == MoveState.PRIMARY_SLASH and clash_used and victim == clash_source:
		return
	if state == MoveState.PARRY_COUNTER and victim == parry_damage_source:
		return
	if from_overlap:
		var hurtbox := victim.get_node_or_null("Hurtbox") as Area2D
		if hurtbox != null and collider != hurtbox:
			return
	var key: int = victim.get_instance_id()
	if hit_ids.has(key) or previous_hits.has(key):
		return
	hit_ids[key] = true
	if attack_area != null:
		if attack_area == flying_nail:
			if victim.has_method(&"try_parry_nail") and victim.try_parry_nail(attack_area.global_position, self):
				return
		elif is_current_attack_parried_by(victim):
			return
		elif amount > 0 and victim.has_method(&"try_parry_melee") and victim.try_parry_melee(global_position, self):
			block_parried_attack_against(victim)
			return
	if state == MoveState.AIR_KICK and kick_chain_mode == 3 and nail_kick_dash_started and victim == nail_lock_target:
		nail_kick_target_hit = true
	var accepted := false
	if victim.has_method(&"take_damage"):
		var result: Variant = victim.call(&"take_damage", amount, global_position, "zemer")
		accepted = not result is bool or result
	elif victim.has_method(&"tomar_dano"):
		victim.call(&"tomar_dano", amount)
		accepted = true
	if accepted and register_as_player and not from_echo:
		if amount > 0 and is_instance_valid(victim) and _rest_echo_available():
			var finisher := state == MoveState.PRIMARY_SLASH and primary_combo_step == PRIMARY_SLASHES.size() - 1
			if finisher or (state in [MoveState.ESTOCADA, MoveState.HYPERCUT, MoveState.POGO] and flow_echo_random.randf() < 0.35):
				_assist_with_rest_echo(victim)
		if amount > 0 and state == MoveState.PRIMARY_SLASH and primary_combo_step >= 0 and is_on_floor() and recoil_action_generation != action_generation:
			var away := signf(global_position.x - victim.global_position.x)
			grounded_slash_recoil = 155.0 * (away if not is_zero_approx(away) else -facing)
			recoil_action_generation = action_generation
		if state == MoveState.POGO and not pogo_bounced:
			air_dash_used = false
			double_jump_used = false
			pogo_bounced = true
			velocity.y = jump_velocity
		if earns_focus:
			if attack_area != null and attack_area == flying_nail:
				nail_outbound_focus_earned = true
			_change_focus(1)
		if from_overlap and amount > 0 and (earns_focus or amount >= 60) and is_instance_valid(victim):
			var target_shape := _damage_shape(victim)
			var point := victim.global_position
			if target_shape != null and target_shape.shape != null:
				var bounds := target_shape.global_transform * target_shape.shape.get_rect()
				point = bounds.get_center()
				point.x = lerpf(point.x, clampf(global_position.x, bounds.position.x, bounds.end.x), 0.66)
				if contact_shape != null and contact_shape.shape != null:
					var cut := bounds.intersection(contact_shape.global_transform * contact_shape.shape.get_rect())
					if cut.has_area():
						point = cut.get_center()
			combat_feedback.confirm_hit(point, Vector2(facing, -0.25))


func _resolve_enemy(collider: Node) -> Node2D:
	if collider is PracticeTarget:
		return collider as Node2D
	var candidate: Node = collider
	while candidate != null:
		if candidate == self:
			return null
		if ai_enabled and candidate == ai_opponent:
			return ai_opponent
		if candidate.is_in_group(&"ally") or candidate.is_in_group(&"party_member"):
			return null
		if candidate is Node2D and (candidate.is_in_group(&"enemy") or candidate.is_in_group(&"boss") or candidate.is_in_group(&"knight")):
			return candidate as Node2D
		if candidate is CharacterBody2D and candidate.has_method(&"take_damage") and not candidate.is_in_group(&"player"):
			return candidate as Node2D
		candidate = candidate.get_parent()
	return null


func _find_attack_area(node_name: String) -> Area2D:
	var node: Node = get_node_or_null(NodePath(node_name))
	if node is Area2D:
		return node as Area2D
	if node != null:
		for child: Node in node.get_children():
			if child is Area2D:
				return child as Area2D
	return null


func _configure_attack_area(area: Area2D) -> void:
	area.collision_layer = 0
	area.collision_mask = attack_collision_mask
	area.monitoring = true
	area.monitorable = false


func _set_area_enabled(area: Area2D, enabled: bool) -> void:
	if not is_instance_valid(area):
		return
	area.visible = enabled
	for child: Node in area.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).set_deferred("disabled", not enabled)
	if String(area.name).to_lower() == "hypercut" or String(area.name).to_lower() == "estocada":
		# These Area2D effects and their art can be saved hidden in the editor.
		# Show/hide every visual descendant for the exact active hit frame.
		# Collision helpers remain governed by the disabled flag above.
		for descendant: Node in area.find_children("*", "", true, false):
			if descendant is CollisionShape2D:
				(descendant as CollisionShape2D).set_deferred("disabled", not enabled)
			elif descendant is CanvasItem:
				(descendant as CanvasItem).visible = enabled


func _disable_all_attack_areas() -> void:
	for entry: Variant in attack_areas.values():
		if entry is Area2D:
			_set_area_enabled(entry as Area2D, false)
	_sync_slash_shape(null)


func _petal_guard_active() -> bool:
	return petal_guard_remaining > 0.0 and not dead


func _activate_slash_petal_guard() -> bool:
	# Play the existing slash effects around Ze’mer while she moves and fights.
	if not slash_petals_enabled or _petal_guard_active() or dead or state != MoveState.FREE:
		return false
	var visual_source: AnimatedSprite2D = null
	var source_area: Area2D = attack_areas.get("bigcut") as Area2D
	if source_area == null:
		source_area = attack_areas.get("hypercut") as Area2D
	if source_area == null:
		push_warning("Ze'mer petal guard: no authored bigcut or hypercut art")
		return false
	for node: Node in source_area.get_children():
		if node is AnimatedSprite2D:
			visual_source = node as AnimatedSprite2D
			break
	if visual_source == null or visual_source.sprite_frames == null:
		push_warning("Ze'mer petal guard: source lacks AnimatedSprite2D art")
		return false
	var animation_name: StringName = visual_source.animation
	if not visual_source.sprite_frames.has_animation(animation_name):
		var names: PackedStringArray = visual_source.sprite_frames.get_animation_names()
		if names.is_empty():
			return false
		animation_name = StringName(names[0])
	# Duplicate the original SpriteFrames, not its pixels or a new drawing.
	# The duplicate loops independently for the entire duration.
	var looping_frames: SpriteFrames = visual_source.sprite_frames.duplicate(true) as SpriteFrames
	looping_frames.set_animation_loop(animation_name, true)
	var frame_texture: Texture2D = looping_frames.get_frame_texture(animation_name, 0)
	var art_size: Vector2 = frame_texture.get_size() if frame_texture != null else Vector2(160.0, 56.0)
	var count: int = maxi(3, slash_petal_count)
	_combat_cue(&"guard")
	petal_guard_elapsed = 0.0
	petal_guard_remaining = maxf(0.1, petal_guard_duration)
	petal_guard_enemy_next_hit.clear()
	combo_next_attack = &""
	for index: int in range(count):
		var theta: float = TAU * float(index) / float(count)
		var area := Area2D.new()
		area.name = "ZemerOriginalPetal_%d" % index
		area.collision_layer = 0
		area.collision_mask = attack_collision_mask & ~slash_terrain_exclusion_mask
		area.monitoring = true
		area.monitorable = false
		area.z_index = 12
		area.z_as_relative = false
		# EXACT V47 local petal placement, not V48's 85px orbit.
		area.position = source_area.position + visual_source.position + Vector2(cos(theta), sin(theta)) * 24.0
		area.rotation = theta + PI * 0.25
		add_child(area)
		var petal := AnimatedSprite2D.new()
		petal.sprite_frames = looping_frames
		petal.animation = animation_name
		petal.centered = visual_source.centered
		petal.offset = visual_source.offset
		petal.texture_filter = texture_filter if visual_source.texture_filter == TEXTURE_FILTER_PARENT_NODE else visual_source.texture_filter
		# EXACT V47 source transform, multiplied by exactly 2 by default.
		petal.scale = (visual_source.scale * source_area.scale
			* slash_petal_visual_scale * maxf(1.0, petal_original_art_size_multiplier))
		petal.modulate = Color(1.0, 1.0, 1.0, 0.75)
		area.add_child(petal)
		petal.speed_scale = maxf(1.0, attack_effect_speed_multiplier)
		petal.play(animation_name)
		# Contact hitbox overlays the old visual, without adding any extra art.
		var hit_shape := RectangleShape2D.new()
		hit_shape.size = Vector2(
			maxf(18.0, art_size.x * absf(petal.scale.x) * 0.62),
			maxf(12.0, art_size.y * absf(petal.scale.y) * 0.38))
		var hit_collision := CollisionShape2D.new()
		hit_collision.shape = hit_shape
		area.add_child(hit_collision)
		petal.set_frame_and_progress(index % looping_frames.get_frame_count(animation_name), 0.0)
		active_slash_petals.append({"area": area, "sprite": petal})
	return true


func _petal_guard_hit(collider: Node) -> void:
	var victim: Node2D = _resolve_enemy(collider)
	if victim == null or not is_instance_valid(victim):
		return
	var key: int = victim.get_instance_id()
	if petal_guard_elapsed < float(petal_guard_enemy_next_hit.get(key, -1.0)):
		return
	var hits: Dictionary = {}
	_try_damage(collider, maxi(1, petal_guard_contact_damage), hits, true)
	if hits.has(key):
		petal_guard_enemy_next_hit[key] = petal_guard_elapsed + maxf(0.05, petal_guard_hit_interval)


func _end_slash_petal_guard() -> void:
	petal_guard_remaining = 0.0
	for entry: Dictionary in active_slash_petals:
		var area: Area2D = entry.get("area") as Area2D
		if is_instance_valid(area):
			area.monitoring = false
			area.queue_free()
	active_slash_petals.clear()
	petal_guard_enemy_next_hit.clear()


func _update_slash_petals(delta: float) -> void:
	if petal_guard_remaining <= 0.0:
		return
	if dead:
		_end_slash_petal_guard()
		return
	petal_guard_remaining = maxf(0.0, petal_guard_remaining - delta)
	petal_guard_elapsed += delta
	if petal_guard_remaining <= 0.0:
		_end_slash_petal_guard()
		return
	# The slashes follow her even while she moves or uses a different attack.
	for entry: Dictionary in active_slash_petals:
		var area: Area2D = entry.get("area") as Area2D
		if not is_instance_valid(area):
			continue
		var slash: AnimatedSprite2D = entry.sprite
		if slash.sprite_frames.get_frame_count(slash.animation) > 2 and slash.frame == 0:
			continue
		for body: Node2D in area.get_overlapping_bodies():
			_petal_guard_hit(body)
		for other_area: Area2D in area.get_overlapping_areas():
			_petal_guard_hit(other_area)


func _play_effect_animation(area: Area2D) -> void:
	for child: Node in area.get_children():
		if child is AnimatedSprite2D:
			var effect: AnimatedSprite2D = child as AnimatedSprite2D
			if effect.sprite_frames == null:
				continue
			var anim: StringName = &"default"
			if area.name == &"estocada":
				anim = &"estocada"
				if not effect.sprite_frames.has_animation(anim):
					anim = effect.animation
			if not effect.sprite_frames.has_animation(anim):
				var names: PackedStringArray = effect.sprite_frames.get_animation_names()
				if names.is_empty():
					continue
				anim = StringName(names[0])
			var effect_speed := 1.0 if state == MoveState.ESTOCADA and area.name == &"estocada" else maxf(1.0, attack_effect_speed_multiplier)
			effect.speed_scale = effect_speed * action_speed_multiplier
			effect.play(anim)
			effect.set_frame_and_progress(0, 0.0)


func _setup_projectile_animation_loop(wave: Area2D, authored_small: bool = false) -> void:
	for descendant: Node in wave.find_children("*", "AnimatedSprite2D", true, false):
		var effect: AnimatedSprite2D = descendant as AnimatedSprite2D
		if effect == null or effect.sprite_frames == null:
			continue
		if authored_small and flow_mode_enabled:
			effect.speed_scale *= FLOW_WAVE_SPEED
		var frames: SpriteFrames = effect.sprite_frames.duplicate(true) as SpriteFrames
		if frames == null:
			continue
		effect.sprite_frames = frames
		var anim_name: StringName = effect.animation
		if not frames.has_animation(anim_name) or frames.get_frame_count(anim_name) < 6:
			continue
		frames.set_animation_loop(anim_name, false)
		if authored_small:
			var loop_name := &"travel_loop"
			frames.add_animation(loop_name)
			frames.set_animation_speed(loop_name, frames.get_animation_speed(anim_name))
			frames.set_animation_loop(loop_name, true)
			for index in range(2, 6):
				frames.add_frame(loop_name, frames.get_frame_texture(anim_name, index), frames.get_frame_duration(anim_name, index))
			effect.animation_finished.connect(effect.play.bind(loop_name), CONNECT_ONE_SHOT)
		else:
			effect.animation_finished.connect(_on_projectile_animation_finished.bind(effect, anim_name))
			effect.frame_changed.connect(_on_projectile_frame_changed.bind(effect, anim_name))
		effect.play(anim_name)
		effect.set_frame_and_progress(0, 0.0)


func _on_projectile_frame_changed(effect: AnimatedSprite2D, animation_name: StringName) -> void:
	if not is_instance_valid(effect) or effect.animation != animation_name:
		return
	if effect.frame > 5:
		effect.set_frame_and_progress(2, 0.0)


func _on_projectile_animation_finished(effect: AnimatedSprite2D, animation_name: StringName) -> void:
	if not is_instance_valid(effect) or effect.animation != animation_name:
		return
	# First play: 0 -> 1 -> 2 -> 3 -> 4 -> 5
	# Subsequent plays:          2 -> 3 -> 4 -> 5 -> ...
	effect.play(animation_name)
	effect.set_frame_and_progress(2, 0.0)


func _apply_facing() -> void:
	if zemer_sprite == null:
		return
	# The native facing differs per source sprite sheet.
	# State overrides also work when an attack falls back to another animation.
	var faces_right_by_default: bool = main_sprite_faces_right
	match zemer_sprite.animation:
		&"jump", &"fall", ANIM_FALLING:
			faces_right_by_default = not main_sprite_faces_right
		ANIM_WALK:
			faces_right_by_default = walk_sprite_faces_right
		ANIM_TURN:
			faces_right_by_default = turn_sprite_faces_right
		ANIM_IDLE, ANIM_IDLE_ALT, ANIM_HEAL:
			faces_right_by_default = idle_sprite_faces_right
		ANIM_CHILL:
			faces_right_by_default = idle_sprite_faces_right if zemer_sprite.frame == 0 else not idle_sprite_faces_right
		ANIM_BASIC, &"mainattackvariation", &"mainattackvariation2", &"mainattackvariation3":
			faces_right_by_default = combo_sprite_faces_right
		ANIM_LONG_COMBO:
			faces_right_by_default = long_combo_sprite_faces_right
		ANIM_THRUST:
			faces_right_by_default = thrust_sprite_faces_right
		ANIM_ESTOCADA:
			faces_right_by_default = estocada_sprite_faces_right
		ANIM_JUMP_STRIKE:
			faces_right_by_default = aerial_strike_sprite_faces_right
		ANIM_AERIAL:
			if not register_as_player:
				faces_right_by_default = false
		ANIM_COUNTER:
			faces_right_by_default = counter_sprite_faces_right
		ANIM_DASH, ANIM_DASH_ANTIC:
			faces_right_by_default = dash_combo_sprite_faces_right
		ANIM_AIR_KICK:
			faces_right_by_default = kick_sprite_faces_right
		ANIM_SLAM, ANIM_STAB:
			faces_right_by_default = slam_sprite_faces_right
		ANIM_DODGE:
			faces_right_by_default = dodge_sprite_faces_right
		ANIM_HYPERCUT:
			faces_right_by_default = hypercut_sprite_faces_right_corrected
		ANIM_THROW_NAIL:
			faces_right_by_default = nail_throw_sprite_faces_right
		ANIM_LARGE_SHOCKWAVE:
			faces_right_by_default = large_shockwave_cast_faces_right
		ANIM_SHOCKWAVE_GROUND:
			faces_right_by_default = ground_wave_variation_corrected_faces_right
		ANIM_SHOCKWAVE:
			faces_right_by_default = airshockwave_sprite_faces_right_corrected
		ANIM_DISAPPEAR:
			faces_right_by_default = disappear_sprite_faces_right_corrected
		ANIM_MOVEMENT_DASH:
			faces_right_by_default = movement_dash_flip_corrected_faces_right
		ANIM_AIR_DESCENT, ANIM_QUICK_AIRATTACK:
			faces_right_by_default = descent_sprite_faces_right
	if state == MoveState.THRUST:
		faces_right_by_default = thrust_sprite_faces_right
	elif state == MoveState.ESTOCADA:
		faces_right_by_default = estocada_sprite_faces_right
	elif state in [MoveState.JUMP_STRIKE, MoveState.POGO]:
		faces_right_by_default = aerial_strike_sprite_faces_right
	elif state in [MoveState.PARRY_WAIT, MoveState.PARRY_COUNTER, MoveState.STANDING_COUNTER]:
		faces_right_by_default = counter_sprite_faces_right
	elif state in [MoveState.SPIN, MoveState.DASH, MoveState.DASH_ANTIC]:
		faces_right_by_default = dash_combo_sprite_faces_right
	elif state == MoveState.AIR_DESCENT or state == MoveState.AIR_CUT_QUICK:
		faces_right_by_default = descent_sprite_faces_right
	elif state == MoveState.AIR_KICK:
		faces_right_by_default = kick_sprite_faces_right
	elif state == MoveState.SLAM:
		faces_right_by_default = slam_sprite_faces_right
	elif state == MoveState.DODGE:
		faces_right_by_default = dodge_sprite_faces_right
	elif state == MoveState.HYPERCUT:
		faces_right_by_default = hypercut_sprite_faces_right_corrected
	elif state == MoveState.HYPER_DASH:
		if zemer_sprite.animation == ANIM_BOSS_COMBO_DASH:
			faces_right_by_default = long_combo_sprite_faces_right
		else:
			faces_right_by_default = hyper_dash_corrected_sprite_faces_right if _is_boss_hyper_dash() else thrust_sprite_faces_right
	elif state == MoveState.THROW_NAIL:
		faces_right_by_default = nail_throw_sprite_faces_right
	elif state == MoveState.LARGE_SHOCKWAVE:
		faces_right_by_default = large_shockwave_cast_faces_right
	elif state == MoveState.SHOCKWAVE:
		faces_right_by_default = ground_wave_variation_corrected_faces_right if zemer_sprite.animation == ANIM_SHOCKWAVE_GROUND else airshockwave_sprite_faces_right_corrected
	elif state == MoveState.MOVEMENT_DASH:
		faces_right_by_default = movement_dash_flip_corrected_faces_right
	elif state == MoveState.NAIL_PREPARE:
		faces_right_by_default = nail_teleport_prepare_faces_right
	elif state == MoveState.NAIL_AIRATTACK:
		faces_right_by_default = nail_teleport_attack_faces_right
	var sprite_facing := facing
	if state == MoveState.LONG_WAVE and zemer_sprite.animation == ANIM_AIR_DESCENT:
		sprite_facing = -facing
	zemer_sprite.flip_h = (sprite_facing < 0.0) if faces_right_by_default else (sprite_facing > 0.0)
	_update_chill_alignment()
	for area_name: String in attack_areas:
		var area: Area2D = attack_areas[area_name] as Area2D
		var original: Vector2 = original_effect_scales[area_name]
		var flip: bool = (facing < 0.0) if attack_effects_face_right else (facing > 0.0)
		if area_name == "aerial":
			area.scale.x = original.x * (-1.0 if zemer_sprite.flip_h else 1.0)
		else:
			area.scale.x = absf(original.x) * (-1.0 if flip else 1.0)
	if slash_area != null:
		var mirror_slashes: bool = (facing < 0.0) if slash_hitboxes_face_right else (facing > 0.0)
		if state == MoveState.LONG_COMBO or state in FRAME_FITTED_SLASH_STATES:
			mirror_slashes = zemer_sprite.flip_h
		slash_area.scale.x = absf(slash_original_scale.x) * (-1.0 if mirror_slashes else 1.0)


func _spawn_shockwaves() -> void:
	# R's original small shot stays short. M's identical-looking projectile
	# flies far farther instead, without stretching its sprite.
	_spawn_shockwave_variant("m" if shockwave_from_m else "small", facing)


var playable_ground_waves: Array[Dictionary] = []


func _spawn_playable_ground_waves(finisher := false, echo_origin: Variant = null, prior_hits: Dictionary = {}) -> void:
	var floor_y := (body_collision.global_transform * body_collision.shape.get_rect()).end.y
	var floor_point := Vector2(global_position.x, floor_y)
	if echo_origin != null:
		floor_point = echo_origin as Vector2
	else:
		_queue_flow_echo_followup(&"nail", _flow_echo_forward_target(facing))
	var cast_hits := prior_hits
	var opacity := FLOW_ALPHA if echo_origin != null else 1.0
	var damage_scale := FLOW_ECHO_DAMAGE_SCALE if echo_origin != null else 1.0
	var time_scale := FLOW_WAVE_SPEED if flow_mode_enabled else 1.0
	if not finisher:
		_hit_ground_stab_impact(floor_point, cast_hits, damage_scale, opacity)
	for direction in [-1.0, 1.0]:
		var wave := GroundWave.new()
		wave.configure_zemer_stab(direction)
		wave.modulate.a = opacity
		wave.scale *= ground_attack_scale
		if finisher:
			wave.heavy = true
			wave.crest_width_multiplier *= 1.35
		wave.top_level = true
		wave.z_as_relative = false
		wave.z_index = 1
		add_child(wave)
		wave.global_position = floor_point
		var speed: float = direction * GroundWave.ZEMER_SPEED
		GroundWave.track(wave, self, speed * time_scale)
		var hits := {} if finisher else cast_hits
		playable_ground_waves.append({"wave": wave, "speed": speed, "time_scale": time_scale,
			"hits": hits, "damage": roundi((150 if finisher else slam_wave_damage) * damage_scale), "from_echo": echo_origin != null})


func _hit_ground_stab_impact(floor_point: Vector2, cast_hits: Dictionary, damage_scale := 1.0, opacity := 1.0) -> void:
	var burst_shape := CapsuleShape2D.new()
	burst_shape.radius = 48.0
	burst_shape.height = 220.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = burst_shape
	query.transform = Transform2D(PI * 0.5, floor_point + Vector2.UP * 46.0 * ground_attack_scale)
	query.transform = query.transform.scaled_local(Vector2.ONE * ground_attack_scale)
	if is_instance_valid(combat_hitbox_debug):
		combat_hitbox_debug.mark_impact(burst_shape, query.transform)
	query.collision_mask = attack_collision_mask & ~slash_terrain_exclusion_mask
	query.collide_with_areas = true
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var collider := hit.get("collider") as Node
		if collider != null:
			_try_damage(collider, roundi(ground_stab_impact_damage * damage_scale), cast_hits, true, false, null, {}, null, opacity < 1.0)

	var flash := Line2D.new()
	var points := PackedVector2Array()
	for index in 40:
		points.append(Vector2.from_angle(TAU * float(index) / 40.0) * Vector2(burst_shape.height * 0.5, 14.0))
	flash.points = points
	flash.closed = true
	flash.width = 3.5
	flash.antialiased = true
	flash.default_color = Color(0.82, 0.94, 1.0, opacity)
	flash.top_level = true
	flash.z_as_relative = false
	flash.z_index = 3
	flash.scale = Vector2(0.55, 0.65) * ground_attack_scale
	add_child(flash)
	flash.global_position = floor_point + Vector2.UP * 11.0 * ground_attack_scale
	var fade := flash.create_tween().set_parallel()
	fade.tween_property(flash, "scale", Vector2.ONE * ground_attack_scale, 0.13).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	fade.tween_property(flash, "modulate:a", 0.0, 0.20)
	fade.chain().tween_callback(flash.queue_free)


func _combat_body(fighter: Node2D) -> CollisionShape2D:
	var shape := fighter.get_node_or_null("CollisionShape2D") as CollisionShape2D
	return shape if shape != null else fighter.get_node_or_null("Body") as CollisionShape2D


func _damage_shape(fighter: Node2D) -> CollisionShape2D:
	var hurtbox := fighter.get_node_or_null("Hurtbox/CollisionShape2D") as CollisionShape2D
	return hurtbox if hurtbox != null else _combat_body(fighter)


func stir_attack_mist(point: Vector2, wind: Vector2, radius: float) -> void:
	var arena := get_parent()
	if arena != null and arena.has_method(&"push_combat_mist"):
		arena.call(&"push_combat_mist", point, wind, radius)

func _update_playable_ground_waves(delta: float) -> void:
	for index in range(playable_ground_waves.size() - 1, -1, -1):
		var entry := playable_ground_waves[index]
		var wave: GroundWave = entry.wave
		var step := delta * float(entry.time_scale)
		wave.expand(wave.age + step)
		var speed := GroundWave.travel_speed(entry.speed, wave.age - step * 0.5, wave.acceleration_time) * float(entry.time_scale)
		wave.position.x += speed * delta
		stir_attack_mist(wave.global_position + Vector2.UP * 24.0, Vector2(speed, -110.0), 145.0)
		if wave.age >= GroundWave.ZEMER_LIFETIME:
			wave.queue_free()
			playable_ground_waves.remove_at(index)
			continue
		if not wave.can_hit():
			continue
		for group in [&"enemy", &"boss", &"knight"]:
			for fighter in get_tree().get_nodes_in_group(group):
				if not fighter is Node2D or entry.hits.has(fighter.get_instance_id()) or _resolve_enemy(fighter) == null:
					continue
				var shape := _damage_shape(fighter)
				if shape != null and not shape.disabled and shape.shape != null and wave.overlaps_player(shape.global_transform * shape.shape.get_rect()):
					_try_damage(fighter, int(entry.damage), entry.hits, false, false, null, {}, null, entry.from_echo)


func _spawn_shockwave_variant(kind: String, direction_value: float, echo_origin: Variant = null, echo_quick := false) -> void:
	var scene_parent: Node = get_tree().current_scene
	if scene_parent == null:
		scene_parent = get_parent()
	if scene_parent == null:
		return
	var direction_sign: float = 1.0 if direction_value >= 0.0 else -1.0
	var length_factor: float = shockwave_length_multiplier
	var thickness_factor: float = shockwave_thickness_multiplier
	var wave_speed: float = shockwave_speed
	var lifetime: float = shockwave_lifetime
	var damage_amount: int = shockwave_damage
	var from_echo := echo_origin != null
	var damage_scale := FLOW_ECHO_DAMAGE_SCALE if from_echo else 1.0
	if not from_echo and kind != "slam":
		_queue_flow_echo_followup(&"small" if kind == "large" else &"large", _flow_echo_forward_target(direction_sign))
	var quick := echo_quick if from_echo else state == MoveState.SHOCKWAVE and quick_ground_wave
	if kind == "small" and quick:
		damage_amount = quick_ground_wave_damage
		wave_speed = quick_ground_wave_speed
	if not from_echo and (kind != "slam" or direction_sign < 0.0):
		_attack_voice(kind in ["slam", "large"])
		_combat_cue(&"land" if kind == "slam" else &"heavy" if kind == "large" else &"wave")
	if kind == "m":
		wave_speed = m_followup_wave_speed * m_wave_speed_multiplier
		lifetime = m_followup_wave_lifetime
	elif kind == "large":
		damage_amount = playable_large_shockwave_damage if register_as_player else large_shockwave_damage
		# Exactly three times the source art AND collision together.
		length_factor = large_shockwave_size_multiplier
		thickness_factor = large_shockwave_size_multiplier
		wave_speed = large_shockwave_speed
		lifetime = large_shockwave_lifetime
	elif kind == "slam":
		length_factor = slam_wave_length_multiplier
		thickness_factor = slam_wave_thickness_multiplier * e_wave_extra_thickness
		wave_speed = slam_wave_start_speed * e_wave_speed_multiplier
		lifetime = slam_wave_lifetime
		damage_amount = slam_wave_damage
	# 2.5x velocity and 4x lifetime = ~10x travel distance, preserving
	# their respective art, threefold T size, and animation loop.
	var speed_factor: float = maxf(1.0, shockwave_travel_speed_multiplier)
	var time_scale := FLOW_WAVE_SPEED if flow_mode_enabled else 1.0
	wave_speed *= speed_factor * time_scale
	lifetime *= maxf(1.0, shockwave_travel_multiplier) / (speed_factor * time_scale)
	if kind == "rage":
		damage_amount = 80
	elif register_as_player and kind == "small" and not quick:
		damage_amount = 65
	var small_wave := kind in ["small", "m", "rage"]
	var wave := _make_shockwave_visual(scene_parent, direction_sign, length_factor, thickness_factor, kind == "large", small_wave)
	if wave == null:
		return
	if not from_echo and kind == "large" and state == MoveState.LARGE_SHOCKWAVE:
		attack_guard_time = IMPACT_GUARD_SECONDS
	if not small_wave and (register_as_player or kind != "large"):
		var ground_offset_y := 65.0 * absf(global_scale.y) if kind == "slam" else 0.0
		var spawn_facing := direction_sign if from_echo else facing
		var spawn_offset_x := (45.0 * direction_sign + 30.0 * spawn_facing) * absf(global_scale.x)
		wave.global_position = global_position + Vector2(spawn_offset_x, ground_offset_y)
	if from_echo:
		wave.modulate.a = FLOW_ALPHA
		wave.global_position += (echo_origin as Vector2) - global_position
	wave.monitoring = true
	wave.collision_layer = 0
	wave.collision_mask = attack_collision_mask
	_set_area_enabled(wave, true)
	var initial_speed := wave_speed if register_as_player else GroundWave.travel_speed(wave_speed, 0.0)
	GroundWave.track(wave, self, direction_sign * initial_speed)

	traveling_shockwaves.append({
		"node": wave,
		"direction": direction_sign,
		"time": lifetime,
		"lifetime": lifetime,
		"initial_speed": wave_speed,
		"time_scale": time_scale,
		"kind": kind,
		"from_echo": from_echo,
		"damage": roundi(damage_amount * damage_scale),
		"hits": {}
	})




func make_big_shockwave(parent_node: Node, direction: float) -> Area2D:
	return _make_shockwave_visual(parent_node, direction, large_shockwave_size_multiplier, large_shockwave_size_multiplier)


func _make_shockwave_visual(parent_node: Node, direction: float, length_factor: float, thickness_factor: float, clip_to_floor: bool = false, small_wave: bool = false) -> Area2D:
	var template := small_shockwave_template if small_wave else shockwave_template
	if not is_instance_valid(template):
		push_warning("Ze'mer: missing %s attack template" % ("shockwavesmall" if small_wave else "shockwave2"))
		return null
	var wave := template.duplicate() as Area2D
	if wave == null:
		return null
	parent_node.add_child(wave)
	wave.z_as_relative = false
	if small_wave:
		# Mirror the entire authored placement so the capsule and blade stay together.
		var mirror := Transform2D(Vector2(signf(direction), 0.0), Vector2.DOWN, Vector2.ZERO)
		var launch_transform := template.transform
		launch_transform.origin = SMALL_WAVE_SPAWN_OFFSET
		wave.global_transform = global_transform * mirror * launch_transform
		wave.z_index = template.z_index + z_index if template.z_as_relative else template.z_index
	elif clip_to_floor and not register_as_player:
		_place_authored_boss_shockwave(wave, template, direction, Vector2(length_factor, thickness_factor))
		wave.z_index = low_attack_draw_order
		_play_effect_animation(wave)
	else:
		var source_scale := template.global_scale.abs()
		wave.scale = source_scale * Vector2(length_factor * signf(direction), thickness_factor)
		wave.z_index = low_attack_draw_order
		_play_effect_animation(wave)
	wave.texture_filter = texture_filter
	wave.visible = true
	if clip_to_floor and shockwave_floor_clip != null:
		wave.get_node("AnimatedSprite2D").material = shockwave_floor_clip
	_setup_projectile_animation_loop(wave, small_wave)
	return wave


func _place_authored_boss_shockwave(wave: Area2D, template: Area2D, direction: float, size: Vector2) -> void:
	var blade := wave.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var anchor := blade.position
	var authored_direction := -1.0 if blade.flip_h else 1.0
	var mirror := Transform2D(Vector2(signf(direction) * authored_direction, 0.0), Vector2.DOWN, Vector2.ZERO)
	# Keep the drawn launch point fixed while scaling or reflecting the wave.
	var placement := template.transform
	placement.origin = placement * anchor
	for child in wave.get_children():
		if child is Node2D:
			child.position -= anchor
	wave.global_transform = global_transform * mirror * placement.scaled_local(size)


func _update_shockwaves(delta: float) -> void:
	for index: int in range(traveling_shockwaves.size() - 1, -1, -1):
		var data: Dictionary = traveling_shockwaves[index]
		var wave: Area2D = data["node"] as Area2D
		if not is_instance_valid(wave):
			traveling_shockwaves.remove_at(index)
			continue
		data["time"] = float(data["time"]) - delta
		var speed_value: float = float(data["initial_speed"])
		if not data.get("reflected", false):
			var time_scale := float(data.time_scale)
			var elapsed: float = (float(data["lifetime"]) - maxf(0.0, float(data["time"]))) * time_scale
			if not register_as_player:
				speed_value = GroundWave.travel_speed(speed_value, elapsed - delta * 0.5)
			if String(data["kind"]) == "rage":
				speed_value *= lerpf(1.0, 1.5, smoothstep(0.0, 0.75, elapsed))
			if String(data["kind"]) == "slam":
				# Keep the stab's existing top speed and exponential ramp.
				var acceleration_age := elapsed if register_as_player else maxf(0.0, elapsed - GroundWave.DEFAULT_ACCELERATION_TIME)
				var top_speed := slam_wave_max_speed * e_wave_speed_multiplier * maxf(1.0, shockwave_travel_speed_multiplier) * time_scale
				speed_value = minf(top_speed, speed_value * pow(2.0, acceleration_age * slam_wave_exponential_acceleration))
		var travel_speed := float(data["direction"]) * speed_value
		wave.global_position.x += travel_speed * delta
		wave.set_meta(&"wave_speed", travel_speed)
		stir_attack_mist(wave.global_position, Vector2(travel_speed, -110.0), 145.0)
		var hit_ids: Dictionary = data["hits"]
		var wave_damage: int = int(data["damage"])
		if data.get("reflected", false):
			if GroundWave.reflected_hit(wave, self, wave_damage):
				data["time"] = 0.0
		elif not _reflect_enemy_sprite_wave(wave, data, speed_value):
			for body: Node2D in wave.get_overlapping_bodies():
				_try_damage(body, wave_damage, hit_ids, true, false, null, {}, null, data.get("from_echo", false))
			for area: Area2D in wave.get_overlapping_areas():
				_try_damage(area, wave_damage, hit_ids, true, false, null, {}, null, data.get("from_echo", false))
		if float(data["time"]) <= 0.0:
			wave.queue_free()
			traveling_shockwaves.remove_at(index)


func _reflect_enemy_sprite_wave(wave: Area2D, data: Dictionary, speed: float) -> bool:
	if register_as_player or not is_instance_valid(ai_opponent) or not ai_opponent.has_method(&"try_reflect_shockwave"):
		return false
	var hurtbox := ai_opponent.get_node_or_null("Hurtbox") as Area2D
	if hurtbox == null or not wave.overlaps_area(hurtbox):
		return false
	var incoming_speed := speed * float(data["direction"])
	if not ai_opponent.try_reflect_shockwave(wave, incoming_speed, self):
		return false
	var outgoing_speed := GroundWave.reflected_speed(incoming_speed)
	data["reflected"] = true
	data["direction"] = signf(outgoing_speed)
	data["initial_speed"] = absf(outgoing_speed)
	data["time"] = maxf(float(data["time"]), 2.5)
	return true


func _end_action() -> void:
	boss_windup_remaining = 0.0
	boss_windup_frame = -1
	if register_as_player and rage_landed and state == MoveState.LONG_COMBO and long_combo_passes_left <= 1 and not dead:
		_depart_for_air_attack(_arrive_for_rage_finisher)
		return
	if long_combo_dive and not dead:
		long_combo_dive = false
		_depart_for_air_attack(_arrive_for_long_combo_crossing.bind(true))
		return
	var jump_after_combo := player_long_combo_active and long_combo_jump_queued
	player_long_combo_active = false
	long_combo_jump_queued = false
	rage_antic_pending = false
	rage_landed = false
	rage_finisher = false
	_clear_pogo_orb()
	dash_vanish_buffered = false
	var was_basic: bool = state == MoveState.BASIC
	var finished_state: MoveState = state
	var next_primary := primary_combo_step + 1
	var chain_primary := finished_state == MoveState.PRIMARY_SLASH and primary_follow_up and combo_next_attack == &"" and is_on_floor() and velocity.y >= 0.0
	primary_combo_step = -1
	primary_follow_up = false
	# Restore standard art and reused slash collision geometry after nail aim.
	zemer_sprite.rotation = 0.0
	if slash_area != null:
		slash_area.rotation = 0.0
	hypercut_hit_started = false
	estocada_finished_waiting = false
	estocada_effect_started = false
	state = MoveState.FREE
	_sync_frame_body_collision()
	if finished_state != MoveState.AIR_KICK:
		airkick_shockwave_pending = false
	# Restore normal playback immediately after the I attack.
	zemer_sprite.speed_scale = original_sprite_speed_scale
	counter_holding = false
	aerial_waiting_for_landing = false
	aerial_strike_landed = false
	aerial_animation_length = 0.0
	kick_dash_started = false
	kick_dash_remaining = 0.0
	kick_chain_mode = 0
	kick_last_frame_held = false
	nail_lock_target = null
	nail_kick_hover_remaining = 0.0
	nail_kick_dash_started = false
	nail_kick_dash_elapsed = 0.0
	nail_kick_target_hit = false
	airborne_hovering = false
	airborne_diving = false
	airborne_impact_frame_held = false
	dash_burst_index = -1
	dash_burst_remaining = 0.0
	dash_burst_speed = 0.0
	aerial_strike_gravity = 0.0
	aerial_strike_delay_remaining = 0.0
	aerial_strike_launch_pending = false
	scripted_hits.clear()
	percentage_slash_hitbox = ""
	active_window = -1
	hit_this_window.clear()
	_disable_all_attack_areas()
	current_attack_area = null
	current_attack_windows.clear()
	velocity.x = clampf(velocity.x, -walk_speed, walk_speed)
	# Absolutely no gap between attacks; the next buffered move can begin
	# straight from the current attack without any idle or vanish detour.
	attack_recovery_time = 0.0
	counter_cooldown_time = 0.0
	if finished_state == MoveState.AERIAL and not ai_enabled:
		var original_facing := -facing
		if _has_animation(ANIM_TURN):
			_begin_action(MoveState.AERIAL_RETURN_TURN, ANIM_TURN)
			_start_turn(original_facing)
			velocity.x = 0.0
			return
		facing = original_facing
		_apply_facing()
	if combo_next_attack != &"":
		var following: StringName = combo_next_attack
		var direction := buffered_attack_direction
		combo_next_attack = &""
		queued_long_combo = false
		_cancel_vanish_windup()
		if vanish_mode_enabled and _start_air_reentry(following, global_position + Vector2(facing * 260.0, 0.0)):
			return
		if _perform_attack_request(following, direction):
			return
	if chain_primary:
		_play_primary_slash(next_primary)
		return
	if was_basic and queued_long_combo:
		queued_long_combo = false
		attack_recovery_time = 0.0
		if _perform_attack_request(&"long_combo"):
			return
	queued_long_combo = false
	if _try_start_queued_heal():
		_cancel_vanish_windup()
		return
	if jump_after_combo:
		_try_normal_jump()
		return
	if not heal_queued and vanish_mode_enabled and finished_state not in [MoveState.FREE, MoveState.PRIMARY_SLASH, MoveState.POGO, MoveState.AIR_REENTRY, MoveState.DASH_ANTIC, MoveState.PARRY_WAIT, MoveState.DISAPPEAR, MoveState.DODGE, MoveState.MOVEMENT_DASH, MoveState.DISAPPEAR_SPRITE, MoveState.BOSS_CHILL]:
		if _start_manual_vanish():
			return
	_cancel_vanish_windup()
	_play_locomotion()


func _on_animation_finished() -> void:
	if dead or state == MoveState.MOVEMENT_DASH or is_counter_knocked_out():
		return
	if state == MoveState.FREE and zemer_sprite.animation == ANIM_FALLING:
		return
	if is_waiting_to_engage():
		boss_first_attack_after_chill = true
		_end_action()
		return
	if state == MoveState.HEAL:
		_end_heal()
		return
	if dash_vanish_buffered:
		_try_buffered_dash_vanish()
		if manual_vanish_wait:
			return
	if state == MoveState.AERIAL_RETURN_TURN:
		turn_in_progress = false
		facing = turn_target_facing
		_apply_facing()
		_end_action()
		return
	if state == MoveState.AERIAL_TURN:
		facing = turn_target_facing
		_launch_aerial_combo_animation()
		return
	if state == MoveState.AIR_REENTRY:
		zemer_sprite.pause()
		return
	if state == MoveState.LONG_WAVE:
		if zemer_sprite.animation == ANIM_AIR_DESCENT:
			return
		_update_attack_frame()
		if _update_attack_hits():
			return
		if rage_landed:
			_arrive_for_long_combo_crossing(true)
		else:
			_depart_for_air_attack(_arrive_for_long_combo_dive)
		return
	# The nail MUST be thrown even when frame 3 is the last frame.
	if state == MoveState.THROW_NAIL:
		if not nail_throw_released:
			_release_nail()
		if ai_enabled:
			_end_action()
			return
		if _has_animation(ANIM_DISAPPEAR):
			_begin_action(MoveState.DISAPPEAR_SPRITE, ANIM_DISAPPEAR)
			velocity = Vector2.ZERO
			return
	if state == MoveState.FREE:
		if turn_in_progress and zemer_sprite.animation == ANIM_TURN:
			_finish_turn()
		return
	if state == MoveState.DISAPPEAR:
		# Fog transition is timer-driven; never use 'dissapear' sprite frames.
		return
	if state == MoveState.DISAPPEAR_SPRITE:
		# Exactly when X ends: teleport and vanish; gravity stays off until visible.
		_finish_sprite_disappear_teleport()
		return
	if state == MoveState.NAIL_PREPARE:
		if not register_as_player or ai_enabled:
			_start_nail_airattack_dash()
		return
	if state == MoveState.AIR_WAVE_PREPARE:
		# The last sprite of the SAME prep animation triggers R airshockwave.
		_start_air_wave_strike()
		return
	if state == MoveState.NAIL_AIRATTACK:
		_update_attack_frame()
		if _update_attack_hits():
			return
		if not nail_ballistic_landed:
			# Hold the final pose until the trajectory finishes. Do not
			# deactivate the movement just because the fast art ran out.
			nail_ballistic_animation_done = true
			zemer_sprite.pause()
			return
		_end_action()
		return
	if state == MoveState.SHOCKWAVE or state == MoveState.LARGE_SHOCKWAVE or state == MoveState.AIR_WAVE_DASH:
		# Short shockwavevariation/renamed shockwavebig may release their
		# projectile on the final sprite. Process it before leaving the state.
		_update_attack_frame()
	if state == MoveState.ESTOCADA:
		_update_attack_frame()
		if _update_attack_hits():
			return
		if _estocada_effect_pending():
			estocada_finished_waiting = true
			zemer_sprite.pause()
			return
	if state == MoveState.HYPER_DASH:
		zemer_sprite.pause() # Keep the final pose until the physical pass ends.
		return
	if state == MoveState.HYPERCUT:
		# Resolve a hit on the final frame before returning to locomotion.
		_update_attack_frame()
		if _update_attack_hits():
			return
		_end_action()
		return
	if state == MoveState.AIR_DESCENT or state == MoveState.AIR_CUT_QUICK:
		_update_attack_frame()
		if _update_attack_hits():
			return
		if rage_landed and state == MoveState.AIR_CUT_QUICK:
			_start_long_combo_wave()
			return
		if is_on_floor():
			_end_action()
		else:
			_wait_for_descent_landing()
		return
	# Do NOT loop Zemer's own shockwave animation. The 2-5 loop belongs
	# only to the actual shockwave2 projectile AnimatedSprite2D.
	if state == MoveState.DASH_ANTIC:
		if rage_antic_pending:
			rage_antic_pending = false
			_depart_for_air_attack(_arrive_for_playable_rage_dive)
		else:
			_start_hypercut_dash(boss_combo_dash_pending)
		return
	if state == MoveState.DASH:
		# The second hit at frame 12 must land BEFORE transitioning.
		_update_attack_frame()
		if _update_attack_hits():
			return
		if combo_next_attack != &"":
			_end_action()
		elif ai_phase_two and is_instance_valid(ai_opponent):
			# Carry the last dash hit directly into the next windup.
			if is_on_floor() and ai_clock >= float(ai_ready_at.get(&"large_wave", 0.0)):
				combo_next_attack = &"large_wave"
				ai_ready_at[&"large_wave"] = ai_clock + float(AI_REPEAT_DELAY[&"large_wave"])
				ai_recovery = 0.45
			_end_action()
		elif ai_enabled:
			_end_action()
			ai_next = &"large_wave" if ai_phase_two else &"estocada"
			ai_recovery = 0.48
		elif dash_random_finisher_enabled:
			var choice: int = randi_range(0, 2)
			match choice:
				0: _start_large_shockwave()
				1: _start_estocada()
				_: _start_hypercut()
		else:
			_end_action()
		return
	if state == MoveState.PARRY_WAIT:
		if not counter_holding:
			_end_action()
		return
	if state == MoveState.SLAM and ground_slam_was_in_air and not is_on_floor():
		# Wait for actual ground contact to fire both accelerating waves.
		return
	if state == MoveState.AIR_KICK and kick_chain_mode != 0:
		# M holds kick frame 7 to ground, B goes into airattack,
		# nail-retrieval mode 3 holds frame 7 WHILE CHASING THE ENEMY.
		_update_attack_frame()
		if _update_attack_hits():
			return
		if kick_chain_mode == 1:
			_hold_kick_on_last_frame()
		elif kick_chain_mode == 3:
			_hold_nail_kick_impact_frame()
		else:
			_start_airattack_after_kick()
		return
	if _is_aerial_attack_state() and not is_on_floor() and not aerial_strike_landed:
		# Last-frame hit can be missed if animation_finished fires this tick.
		if state == MoveState.AIR_KICK and zemer_sprite.frame >= kick_hit_frame and active_window < 0:
			_update_attack_frame()
			if _update_attack_hits():
				return
		aerial_waiting_for_landing = true
		active_window = -1
		current_attack_area = null
		_disable_all_attack_areas()
		return
	if state == MoveState.AIR_KICK and zemer_sprite.frame >= kick_hit_frame and active_window < 0:
		_update_attack_frame()
		if _update_attack_hits():
			return
	if state == MoveState.DASH and zemer_sprite.frame >= 12 and active_window < 1:
		_update_attack_frame()
		if _update_attack_hits():
			return
	if state == MoveState.AIR_KICK:
		if is_on_floor():
			_finish_air_kick()
		else:
			aerial_waiting_for_landing = true
		return
	_end_action()


func _enter_phase_two() -> void:
	heal_queued = false
	dash_vanish_buffered = false
	ai_phase_two = true
	health = max_health
	health_changed.emit(health, max_health)
	ai_ready_at.clear()
	ai_next = &""
	_clear_flying_nail()
	if state == MoveState.DISAPPEAR:
		_finish_disappear()
	_begin_action(MoveState.DISAPPEAR_SPRITE, ANIM_DISAPPEAR)
	velocity = Vector2.ZERO
	after_departure = _arrive_for_phase_two


func _arrive_for_phase_two() -> void:
	_arrive_for_wave_above_self(&"air_wave_landing", reentry_height)


func _arrive_for_wave_above_self(move: StringName, height: float) -> void:
	if not ai_enabled and move == &"kick_wave":
		var forward := facing
		var frontal := _held_horizontal_direction() == forward or _binding_held(-MOUSE_BUTTON_LEFT)
		var kick_spawn := global_position + Vector2.UP * height
		var travel := forward if frontal else -forward
		_arrive_for_reentry(move, ANIM_AIR_DESCENT, kick_spawn, kick_spawn.x + travel * WAVE_RETREAT_DISTANCE, -travel)
		manual_wave_facing = forward
		return
	var target_x := ai_target.global_position.x if ai_enabled and is_instance_valid(ai_target) else get_global_mouse_position().x
	var approach := signf(target_x - global_position.x)
	if approach == 0.0:
		approach = facing
	var separation := maxf(WAVE_SPAWN_DISTANCE, absf(target_x - global_position.x))
	var landing_x := target_x - approach * (separation + WAVE_RETREAT_DISTANCE)
	var spawn := Vector2(landing_x + approach * WAVE_RETREAT_DISTANCE, global_position.y - height)
	_arrive_for_reentry(move, ANIM_AIR_DESCENT, spawn, landing_x, approach)


func is_waiting_to_engage() -> bool:
	return state == MoveState.BOSS_CHILL


func is_counter_knocked_out() -> bool:
	return state == MoveState.BOSS_COUNTER_KNOCKOUT


func receive_dash_parry(amount: int, from_position: Vector2) -> bool:
	if register_as_player or not ai_enabled or dead or amount <= 0:
		return false
	if active_window < 0 or (state != MoveState.DASH and not _is_boss_hyper_dash()):
		return false
	var away := signf(global_position.x - from_position.x)
	if is_zero_approx(away):
		away = -facing
	var was_phase_two := ai_phase_two
	_apply_damage(amount, from_position)
	if not dead and was_phase_two == ai_phase_two:
		start_counter_knockout(away)
	return true


func start_counter_knockout(away: float) -> void:
	if register_as_player or not ai_enabled or dead or is_counter_knocked_out():
		return
	_reveal_from_disappearance()
	_begin_action(MoveState.BOSS_COUNTER_KNOCKOUT, _defeat_animation())
	boss_knockout_remaining = 3.0
	boss_knockout_provoked = false
	ai_next = &""
	combo_next_attack = &""
	velocity = Vector2(away * 350.0, -220.0)
	_align_defeat_frame()


func _return_from_counter_knockout() -> void:
	boss_cautious_after_knockout = not boss_knockout_provoked
	zemer_sprite.offset = sprite_original_offset
	if boss_knockout_provoked and _start_long_combo():
		ai_ready_at[&"long_combo"] = ai_clock + float(AI_REPEAT_DELAY[&"long_combo"])
		return
	ai_recovery = maxf(ai_recovery, 0.65)
	_reveal_from_disappearance()
	_play_locomotion()


func _is_attacking() -> bool:
	return state not in [MoveState.FREE, MoveState.DODGE, MoveState.MOVEMENT_DASH, MoveState.PARRY_WAIT]


func _update_chill_alignment() -> void:
	if is_zero_approx(boss_chill_turn_offset):
		return
	var offset := 0.0
	if is_waiting_to_engage() and zemer_sprite.animation == ANIM_CHILL and zemer_sprite.frame == 0:
		# Register the mirrored opening pose to the turn's pivot before playback.
		offset = boss_chill_turn_offset * (-1.0 if zemer_sprite.flip_h else 1.0)
	zemer_sprite.position.x = sprite_original_x + offset


func _process(delta: float) -> void:
	if combat_feedback == null or body_collision == null or body_collision.shape == null:
		return
	var guarded := parry_guard_remaining > 0.0
	if register_as_player:
		guarded = _protected_attack_phase() or state == MoveState.MOVEMENT_DASH
	guarded = guarded and not dead and not _is_vanished()
	if guarded or combat_feedback.guard_strength > 0.0:
		var bounds := body_collision.global_transform * body_collision.shape.get_rect()
		combat_feedback.update_guard(zemer_sprite, bounds.get_center(), clampf(bounds.size.y * 0.4, 28.0, 50.0), guarded, delta)


func _protected_attack_phase() -> bool:
	if parry_guard_remaining > 0.0 or attack_guard_time > 0.0 or rage_finisher or (rage_landed and state in [MoveState.AIR_CUT_QUICK, MoveState.LONG_WAVE, MoveState.LONG_COMBO, MoveState.DISAPPEAR]):
		return true
	match state:
		MoveState.POGO:
			var progress := _animation_progress()
			return progress >= pogo_guard_start and progress <= POGO_HIT_END
		MoveState.AERIAL:
			return not aerial_strike_launch_pending
		MoveState.AERIAL_RETURN_TURN:
			return true
		MoveState.HYPERCUT:
			return hypercut_hit_started
		MoveState.SHOCKWAVE:
			return shockwave_fired
		MoveState.AIR_WAVE_DASH:
			return r_air_wave_fired or is_on_floor()
		MoveState.AIR_DESCENT, MoveState.AIR_CUT_QUICK:
			return is_on_floor() and not airborne_hovering
		MoveState.NAIL_AIRATTACK, MoveState.AIR_CUT_ARRIVAL:
			return true
		MoveState.DISAPPEAR:
			return zemer_sprite.modulate.a <= 0.05
	return false


func body_contact_can_hurt() -> bool:
	# Use the blade hitboxes while the boss is in her low dash poses.
	return register_as_player or state not in [MoveState.BOSS_CHILL, MoveState.BOSS_COUNTER_KNOCKOUT, MoveState.DASH, MoveState.HYPER_DASH]


func _update_enemy_contact() -> void:
	if enemy_contact_damage <= 0 or (not register_as_player and _is_attacking()):
		return
	if parry_guard_remaining > 0.0 or invulnerability_time > 0.0 or state == MoveState.MOVEMENT_DASH or _is_vanished():
		return
	if register_as_player and _protected_attack_phase():
		return
	var contact_shape := _damage_shape(self)
	if contact_shape == null or contact_shape.shape == null or contact_shape.disabled:
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = contact_shape.shape
	query.transform = contact_shape.global_transform
	query.collision_mask = attack_collision_mask
	query.exclude = [get_rid()]
	query.margin = 1.0
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 32):
		var body := hit.get("collider") as PhysicsBody2D
		var enemy := _resolve_enemy(body) if body != null else null
		if enemy != null and not enemy is PracticeTarget and enemy.get("dead") != true:
			if enemy.has_method(&"body_contact_can_hurt") and not enemy.body_contact_can_hurt():
				continue
			if enemy.has_method(&"is_current_attack_parried_by") and enemy.is_current_attack_parried_by(self):
				continue
			if register_as_player and enemy.has_method(&"parry_strike_shapes") and try_weapon_clash(enemy.parry_strike_shapes(), enemy):
				return
			if enemy.has_method(&"block_parried_attack_against") and enemy._is_attacking() and try_parry_melee(enemy.global_position, enemy):
				enemy.block_parried_attack_against(self)
				return
			take_damage(enemy_contact_damage, enemy.global_position, "contact")
			return


func _start_hurt_flash() -> void:
	if zemer_sprite == null:
		return
	if hurt_flash_remaining <= 0.0:
		hurt_flash_original_color = zemer_sprite.self_modulate
	hurt_flash_duration = maxf(0.01, invulnerability_time)
	hurt_flash_remaining = hurt_flash_duration
	zemer_sprite.self_modulate = Color(Color.BLACK, zemer_sprite.self_modulate.a)


func _update_hurt_flash(delta: float) -> void:
	if hurt_flash_remaining <= 0.0 or zemer_sprite == null:
		return
	hurt_flash_remaining = maxf(0.0, hurt_flash_remaining - delta)
	var alpha := zemer_sprite.self_modulate.a
	if hurt_flash_remaining <= 0.0:
		zemer_sprite.self_modulate = Color(hurt_flash_original_color, alpha)
		return
	# Exactly three brief BLACK pulses across the full hit invulnerability.
	var elapsed: float = hurt_flash_duration - hurt_flash_remaining
	var period: float = hurt_flash_duration / 3.0
	var phase: float = fposmod(elapsed, period) / period
	var tint := Color.BLACK if phase < 0.25 else hurt_flash_original_color
	zemer_sprite.self_modulate = Color(tint, alpha)


func try_parry_melee(from_position: Vector2, source: Node) -> bool:
	var opening_counter := is_waiting_to_engage() and not dead
	if parry_guard_remaining > 0.0 or not (opening_counter or _can_parry()):
		return false
	var toward_attack := signf(from_position.x - global_position.x)
	if (register_as_player or opening_counter) and not is_zero_approx(toward_attack):
		facing = toward_attack
	_start_counter_retaliation(source, true, from_position)
	return true


func take_damage(amount: int, from_position: Vector2 = Vector2.ZERO, damage_tag: String = "") -> bool:
	if dead or amount <= 0 or parry_guard_remaining > 0.0 or _is_vanished():
		return false
	if register_as_player:
		if _protected_attack_phase():
			return false
	elif state == MoveState.DISAPPEAR or manual_vanish_wait or (_is_attacking() and damage_tag in ["contact", "hegemol_shockwave"]):
		return false
	if is_counter_knocked_out() and damage_tag != "contact":
		boss_knockout_provoked = true
	if try_parry_melee(from_position, get_tree().current_scene):
		return false
	if invulnerability_time > 0.0 or state == MoveState.MOVEMENT_DASH:
		return false
	if flow_echo_enabled or (rest_loadout != null and rest_loadout.companion == "echo"):
		if flow_echo_guard_frame == Engine.get_physics_frames():
			return false
		if body_collision != null and body_collision.shape != null and damage_tag in ["phantom", "zemer", "hegemol_strike", "hegemol_mace"]:
			var bounds := body_collision.global_transform * body_collision.shape.get_rect()
			if try_flow_echo_rescue(from_position.clamp(bounds.position, bounds.end), from_position, get_tree().current_scene):
				return false
	if register_as_player and state == MoveState.HYPERCUT and not hypercut_hit_started:
		combo_next_attack = &""
		queued_long_combo = false
		_begin_action(MoveState.FREE, ANIM_IDLE)
		amount *= 2
	return _apply_damage(amount, from_position)


func _apply_damage(amount: int, from_position: Vector2) -> bool:
	if state == MoveState.HEAL:
		_end_heal()
	if register_as_player and state == MoveState.DASH_ANTIC and rage_antic_pending:
		combo_next_attack = &""
		queued_long_combo = false
		long_combo_jump_queued = false
		_end_action()
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	invulnerability_time = maxf(0.01, damage_invulnerability)
	shake_camera(12.0, 0.22)
	_start_hurt_flash()
	if health <= 0 and ai_enabled and not ai_phase_two:
		_enter_phase_two()
		return true
	if health <= 0:
		dead = true
		player_long_combo_active = false
		long_combo_jump_queued = false
		_set_flow_echo_mode(false)
		heal_queued = false
		dash_jump_buffered = false
		_clear_flying_nail()
		_disable_all_attack_areas()
		_play_defeat(from_position)
		died.emit()
	elif not is_counter_knocked_out():
		var knock: float = signf(global_position.x - from_position.x)
		if knock != 0.0:
			velocity.x = knock * walk_speed * 0.75
	return true


func _play_defeat(source: Vector2) -> void:
	boss_windup_remaining = 0.0
	boss_windup_frame = -1
	_combat_cue(&"fall")
	state = MoveState.FREE
	_clear_pogo_orb()
	_sync_frame_body_collision()
	zemer_sprite.offset = sprite_original_offset
	zemer_sprite.visible = true
	zemer_sprite.rotation = 0.0
	var away := signf(global_position.x - source.x)
	if is_zero_approx(away):
		away = -facing
	velocity = Vector2(away * walk_speed, -walk_speed * 0.7)
	var clip := _defeat_animation()
	if not _has_animation(clip):
		return
	var frames := zemer_sprite.sprite_frames
	frames.set_animation_loop(clip, false)
	zemer_sprite.speed_scale = 1.0
	zemer_sprite.stop()
	zemer_sprite.play(clip, 12.0 / frames.get_animation_speed(clip))
	_align_defeat_frame()
	if clip == ANIM_DODGE:
		# Turn the dodge poses into a fall and leave the final pose down.
		create_tween().tween_property(zemer_sprite, "rotation", away * PI * 0.45,
			float(frames.get_frame_count(clip)) / 12.0)


func _defeat_animation() -> StringName:
	for candidate: StringName in [&"knockoff", &"knock_off", &"ZKnocked"]:
		if _has_animation(candidate):
			return candidate
	return ANIM_DODGE


func _align_defeat_frame() -> void:
	if zemer_sprite.animation not in [&"knockoff", &"knock_off", &"ZKnocked"]:
		return
	if body_collision == null or body_collision.shape == null:
		return
	var texture := zemer_sprite.sprite_frames.get_frame_texture(zemer_sprite.animation, zemer_sprite.frame)
	if texture == null:
		return
	var frame_image := texture.get_image()
	if frame_image == null or frame_image.is_empty():
		return
	# AtlasTexture.get_image() crops to the region, but the sprite draws it at the atlas margin.
	var pose_bottom := float(frame_image.get_used_rect().end.y)
	if texture is AtlasTexture:
		pose_bottom += texture.margin.position.y
	if zemer_sprite.centered:
		pose_bottom -= texture.get_height() * 0.5
	var body_bottom := body_collision.shape.get_rect().end.y
	var foot_position := zemer_sprite.to_local(body_collision.to_global(Vector2(0.0, body_bottom)))
	zemer_sprite.offset.y = foot_position.y - pose_bottom


func take_forced_damage(amount: int, from_position: Vector2 = Vector2.ZERO, damage_tag: String = "") -> bool:
	return take_damage(amount, from_position, damage_tag)


func heal(amount: int) -> void:
	if dead or amount <= 0:
		return
	health = mini(max_health, health + amount)
	health_changed.emit(health, max_health)
