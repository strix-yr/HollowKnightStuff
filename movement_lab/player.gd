extends CharacterBody2D

signal parry_feedback(text: String, color: Color)
signal parry_landed
signal talisman_burst

enum State { IDLE, WALK, JUMP, FALL, WALL, PHASE, ATTACK, PICKUP, UNLOCK, DEAD, PARRY, COUNTER, HURT, GUARD_CHARGE, HEAVY_GUARD, TALISMAN_PASS, TALISMAN_DRAW, HEAL }

const GROUND_FINISHER := &"AttackD"
const GROUND_COMBO := [&"ground_slash_1", &"ground_slash_2", GROUND_FINISHER]
const AIR_COMBO := [&"air_slash_1", &"air_slash_2"]
const WALL_ATTACKS := [&"WallAttack", &"WallAttack_B"]
const GROUND_EFFECT_FRAMES := [4, 4, 4]
const AIR_EFFECT_FRAMES := [4, 5, 5]
const FINISHER_EFFECT := &"Effect_HoHoYee_AttackD"
const FINISHER_IMPACT_FRAME := 4
const FINISHER_EFFECT_SCALE := 0.85
const FINISHER_EFFECT_OFFSET := Vector2(22.0, -45.0)
const FINISHER_IMPACT_RECT := Rect2(-4.0, -88.0, 131.0, 153.0)
const COMBO_EFFECTS := [&"slash_arc_a", &"slash_arc_b", FINISHER_EFFECT]
const COMBO_REACH := [98.0, 110.0, 120.0]
const SLASH_OVERLAP := 46.0
const MAX_HEALTH := 3
const MAX_HEALS := 2
const GLANCING_PARRY_CUTOFF := 0.04
const TALISMAN_BURST_FRAME := 8
const TALISMAN_PASS_DURATION := 0.60
const GROUND_PARRY_POSES := [&"parry_pose_1", &"parry_pose_2", &"parry_pose_3"]

@export_group("Ground and air")
@export var walk_speed := 220.0
@export var gravity := 1480.0
@export var jump_speed := 655.0
@export var air_jump_speed := 452.0
@export var air_move_multiplier := 0.92
@export var jump_buffer_time := 0.11
@export var coyote_time := 0.09
@export_group("Dash and wall")
@export var phase_speed := 1010.0
@export var dash_cooldown := 0.35
@export var wall_jump_speed := 280.0
@export var wall_jump_lift := 480.0
@export var wall_jump_lock := 0.13
@export_group("Actions")
@export var attack_duration := 0.11
@export var pogo_speed := 390.0
@export var combo_reset_time := 0.65
@export var parry_window := 0.20
@export var parry_input_buffer := 0.20
@export var ground_parry_rearm := 0.10
@export var air_parry_rearm := 0.18
@export var parry_recovery := 0.075
@export var guard_charge_time := 0.34
@export var heavy_guard_window := 0.42
@export var heavy_guard_recovery := 0.23
@export var pickup_pause := 0.24
@export var respawn_delay := 0.90

@onready var visual: AnimatedSprite2D = $Visual
@onready var slash_effect: AnimatedSprite2D = $SlashEffect

var state := State.IDLE
var facing := 1
var training_module_active := false
var air_dash_used := false
var air_jump_used := false
var air_jump_pose := false
var previous_dash_frame := -1
var next_wall_slash := false
var action_left := 0.0
var cooldown_left := 0.0
var buffer_left := 0.0
var coyote_left := 0.0
var wall_lock_left := 0.0
var attack_count := 0
var strike_contact_count := 0
var contact_bounds := Rect2()
var contact_damage := 0
var item_waiting := false
var item_reversing := false
var item_pause_left := 0.0
var strike_contact_frame := -1
var qi := 0
var boss_hit_cooldown := 0.0
var boss_wave_scene: PackedScene
var parry_buffer_left := 0.0
var repeat_parry_lock := 0.0
var parry_rearm_left := 0.0
var ground_parry_pose := 0
var talisman_target := Rect2()
var talisman_limits := Vector2.ZERO
var talisman_contact_done := false
var talisman_pass_destination := 0.0
var talisman_hand: Sprite2D
var recoil_speed := 0.0
var dead: bool:
	get: return state == State.DEAD
var attack_damage := 0
var attack_range := 0.0
var pogo_pending := false
var combo_step := 0
var combo_airborne := false
var combo_left := 0.0
var combo_queued := false
var parry_strain_left := 0.0
var imprecise_parry := false
var queued_effect: StringName = &""
var queued_effect_frame := 0
var sparring_health := MAX_HEALTH
var heal_charges := MAX_HEALS
var parry_misses := 0
var parry_miss_decay := 0.0
var parry_hold_time := 0.0
var spawn_position: Vector2

func _ready() -> void:
	spawn_position = position
	talisman_hand = Sprite2D.new()
	talisman_hand.name = "TalismanHand"
	talisman_hand.texture = preload("res://movement_lab/talisman_mark.png")
	talisman_hand.scale = Vector2(0.21, 0.17)
	talisman_hand.material = preload("res://movement_lab/talisman_style.tres")
	talisman_hand.hide()
	add_child(talisman_hand)
	move_child(talisman_hand, visual.get_index())
	visual.play(&"idle")
	slash_effect.animation_finished.connect(slash_effect.hide)
	visual.frame_changed.connect(update_strike_effect)
	visual.frame_changed.connect(track_dash_frame)
	visual.frame_changed.connect(check_talisman_burst_frame)
	visual.animation_finished.connect(on_visual_animation_finished)

func _physics_process(delta: float) -> void:
	skip_dash_recovery_while_moving()
	cooldown_left = move_toward(cooldown_left, 0.0, delta)
	combo_left = move_toward(combo_left, 0.0, delta)
	boss_hit_cooldown = move_toward(boss_hit_cooldown, 0.0, delta)
	parry_strain_left = move_toward(parry_strain_left, 0.0, delta)
	parry_miss_decay = move_toward(parry_miss_decay, 0.0, delta)
	if parry_miss_decay == 0.0:
		parry_misses = 0
	parry_hold_time = parry_hold_time + delta if Input.is_action_pressed("lab_parry") else 0.0
	wall_lock_left = move_toward(wall_lock_left, 0.0, delta)
	buffer_left = move_toward(buffer_left, 0.0, delta)
	coyote_left = move_toward(coyote_left, 0.0, delta)
	parry_buffer_left = move_toward(parry_buffer_left, 0.0, delta)
	repeat_parry_lock = move_toward(repeat_parry_lock, 0.0, delta)
	parry_rearm_left = move_toward(parry_rearm_left, 0.0, delta)
	if Input.is_action_just_pressed("lab_parry"):
		if state != State.TALISMAN_PASS and state != State.TALISMAN_DRAW:
			parry_buffer_left = parry_input_buffer
	if Input.is_action_just_pressed("lab_reset"):
		respawn()
		return

	if state == State.TALISMAN_PASS or state == State.TALISMAN_DRAW:
		update_talisman_sequence(delta)
		return
	talisman_hand.hide()
	if state == State.HEAL:
		velocity.x = 0.0
		velocity.y += gravity * delta
		move_and_slide()
		return

	if state == State.GUARD_CHARGE:
		if Input.is_action_pressed("lab_parry") and is_on_floor():
			velocity.x = 0.0
			velocity.y += gravity * delta
			move_and_slide()
			return
		if is_on_floor():
			action_left = heavy_guard_window + heavy_guard_recovery
			play_action(State.HEAVY_GUARD, &"Parry_GroundA")
		else:
			set_state(State.IDLE)

	if item_waiting and (state == State.PICKUP or state == State.UNLOCK):
		item_pause_left = move_toward(item_pause_left, 0.0, delta)
		if item_pause_left == 0.0:
			item_waiting = false
			item_reversing = true
			visual.play_backwards(visual.animation)

	# The dash cancels the body pose while the committed strike remains in the room.
	if state == State.ATTACK and Input.is_action_just_pressed("lab_phase") and can_dash(is_on_floor()):
		preserve_cancelled_slash()
		var steer := Input.get_axis("lab_left", "lab_right")
		if absf(steer) > 0.1:
			facing = 1 if steer > 0.0 else -1
		start_dash(is_on_floor())

	# Actions with a fixed duration keep control until their timer ends.
	# A parry can cancel a slash once its contact frame has passed.
	if can_start_parry() and state == State.ATTACK and strike_contact_frame < 0 and not pogo_pending:
		start_parry(is_on_floor())
	if can_start_parry() and state == State.COUNTER and repeat_parry_lock == 0.0:
		start_parry(is_on_floor())
	if action_left > 0.0 or state in [State.PHASE, State.PICKUP, State.UNLOCK]:
		if state == State.PHASE and Input.is_action_just_pressed("lab_attack"):
			cooldown_left = dash_cooldown
			combo_step = 0
			begin_strike(&"Attack_Forward", 2, 96.0)
		action_left = move_toward(action_left, 0.0, delta)
		if state == State.PARRY:
			if is_on_floor() and parry_hold_time >= guard_charge_time:
				start_guard_charge()
			elif action_left == 0.0:
				parry_rearm_left = ground_parry_rearm if is_on_floor() else air_parry_rearm
				parry_misses = mini(parry_misses + 1, 3)
				parry_miss_decay = 1.1
		if state == State.DEAD:
			if action_left == 0.0:
				respawn()
			return
		if state == State.PHASE:
			velocity = Vector2(phase_speed * facing, 0.0)
		elif state == State.ATTACK:
			if combo_step > 0 and Input.is_action_just_pressed("lab_attack"):
				combo_queued = true
			var steer := Input.get_axis("lab_left", "lab_right")
			if action_left == 0.0 and combo_queued:
				combo_queued = false
				if absf(steer) > 0.1:
					facing = 1 if steer > 0.0 else -1
				start_normal_attack(is_on_floor())
			var clip := visual.animation
			var before_contact := strike_contact_frame >= 0 or (pogo_pending and queued_effect != &"")
			if before_contact and absf(steer) > 0.1 and clip != &"Attack_Forward" and clip not in WALL_ATTACKS:
				facing = 1 if steer > 0.0 else -1
				visual.flip_h = facing < 0
			if is_on_floor():
				air_jump_used = false
				air_jump_pose = false
			if clip in GROUND_COMBO or clip in AIR_COMBO or clip == &"JumpKick":
				velocity.x = steer * walk_speed * (1.0 if is_on_floor() else air_move_multiplier)
				if not is_on_floor() and Input.is_action_just_pressed("lab_jump"):
					try_air_jump()
				if Input.is_action_just_released("lab_jump") and velocity.y < -145.0:
					velocity.y = -145.0
			else:
				velocity.x = move_toward(velocity.x, 0.0, 1000.0 * delta)
			velocity.y += gravity * delta
		elif not is_on_floor() and (state == State.PARRY
				or (state == State.COUNTER and visual.animation in [&"Parry_Sky", &"WallParry", &"JumpKick"])
				or (state == State.HURT and visual.animation == &"ParriedKnockBack")):
			var steer := Input.get_axis("lab_left", "lab_right")
			if not is_zero_approx(steer):
				velocity.x = steer * walk_speed * air_move_multiplier
			if visual.animation == &"WallParry" and is_on_wall() and get_wall_normal().x * steer < 0.0:
				velocity.y = 0.0
			else:
				velocity.y += gravity * delta
		else:
			velocity.x = recoil_speed
			recoil_speed = move_toward(recoil_speed, 0.0, 920.0 * delta)
			velocity.y += gravity * delta
		move_and_slide()
		stop_dash_at_wall()
		return

	var direction := Input.get_axis("lab_left", "lab_right")
	var previous_facing := facing
	var grounded := is_on_floor()
	if combo_left == 0.0:
		combo_step = 0
	var wall := get_wall_normal().x if is_on_wall() else 0.0
	if grounded:
		coyote_left = coyote_time
		air_dash_used = false
		air_jump_used = false
		air_jump_pose = false
	if Input.is_action_just_pressed("lab_jump"):
		buffer_left = jump_buffer_time

	if wall_lock_left == 0.0:
		velocity.x = direction * walk_speed * (1.0 if grounded else air_move_multiplier)
		if absf(direction) > 0.1:
			facing = 1 if direction > 0.0 else -1
	velocity.y += gravity * delta
	var gripping_wall := not grounded and wall * direction < 0.0 and velocity.y >= 0.0
	if gripping_wall:
		velocity.y = 0.0
	if buffer_left > 0.0:
		if coyote_left > 0.0:
			jump()
			gripping_wall = false
		elif wall != 0.0:
			jump()
			velocity.y = -wall_jump_lift
			velocity.x = wall * wall_jump_speed
			facing = 1 if wall > 0.0 else -1
			wall_lock_left = wall_jump_lock
			gripping_wall = false
		elif try_air_jump():
			gripping_wall = false
	if Input.is_action_just_released("lab_jump") and velocity.y < -145.0:
		velocity.y = -145.0

	if Input.is_action_just_pressed("lab_phase") and can_dash(grounded):
		start_dash(grounded)
	elif grounded and Input.is_action_just_pressed("lab_heal") and heal_charges > 0 and sparring_health < MAX_HEALTH:
		play_action(State.HEAL, &"Smoke")
	elif grounded and parry_hold_time >= guard_charge_time:
		start_guard_charge()
	elif can_start_parry():
		start_parry(grounded)
	elif Input.is_action_just_pressed("lab_attack"):
		if not grounded and wall != 0.0 and wall * direction < 0.0:
			combo_step = 0
			facing = 1 if wall > 0.0 else -1
			begin_strike(WALL_ATTACKS[int(next_wall_slash)], 1, 70.0)
			# The wall attack frames face left before mirroring.
			visual.flip_h = facing > 0
			next_wall_slash = not next_wall_slash
		elif not grounded and Input.is_action_pressed("lab_down"):
			combo_step = 0
			begin_strike(&"JumpKick", 2, 55.0)
			pogo_pending = true
		else:
			start_normal_attack(grounded and velocity.y >= 0.0)
	elif gripping_wall:
		set_state(State.WALL)
	elif velocity.y < 0.0:
		set_state(State.JUMP)
	elif not grounded:
		set_state(State.FALL)
	elif absf(direction) > 0.1:
		update_run_pose(previous_facing != facing)
	else:
		set_state(State.IDLE)
	move_and_slide()
	stop_dash_at_wall()

func update_run_pose(turned: bool) -> void:
	var was_running := state == State.WALK
	if turned and was_running:
		visual.play(&"TurnAround")
		visual.set_frame_and_progress(0, 0.0)
	elif not was_running:
		visual.play(&"run_start")
	elif visual.animation not in [&"run_start", &"TurnAround"] or not visual.is_playing():
		set_state(State.WALK)
	state = State.WALK
	visual.flip_h = facing < 0

func start_normal_attack(grounded: bool) -> void:
	var airborne := not grounded
	if combo_airborne != airborne:
		combo_step = 0
	combo_airborne = airborne
	var clips := AIR_COMBO if airborne else GROUND_COMBO
	var clip: StringName = clips[combo_step]
	var damage := 2 if combo_step == clips.size() - 1 else 1
	var effect: StringName = COMBO_EFFECTS[combo_step]
	var reach: float = COMBO_REACH[combo_step]
	var effect_frame: int = AIR_EFFECT_FRAMES[combo_step] if airborne else GROUND_EFFECT_FRAMES[combo_step]
	combo_step = (combo_step + 1) % clips.size()
	combo_left = combo_reset_time
	begin_strike(clip, damage, reach)
	queue_strike_effect(effect, effect_frame)

func begin_strike(clip: StringName, damage: int, reach: float) -> void:
	pogo_pending = false
	attack_count += 1
	attack_damage = damage
	attack_range = reach
	action_left = maxf(attack_duration, animation_duration(clip))
	play_action(State.ATTACK, clip)
	strike_contact_frame = 2
	match clip:
		&"WallAttack", &"WallAttack_B":
			queue_strike_effect(&"slash_arc_b" if clip == &"WallAttack_B" else &"slash_arc_a", 3)
		&"Attack_Forward":
			queue_strike_effect(&"Effect_HoHoYee_AttackD", 3)
		&"JumpKick":
			strike_contact_frame = -1
			queue_strike_effect(&"JumpKickEFFECT", 2)

func queue_strike_effect(clip: StringName, trigger_frame: int) -> void:
	queued_effect = clip
	queued_effect_frame = trigger_frame
	if state == State.ATTACK and strike_contact_frame >= 0:
		strike_contact_frame = trigger_frame

func track_dash_frame() -> void:
	if state != State.PHASE or visual.animation != &"DashRoll_CatSmoke":
		return
	var frame := visual.frame
	if frame == previous_dash_frame:
		return
	if previous_dash_frame >= 0:
		leave_dash_afterimage(previous_dash_frame)
	previous_dash_frame = frame
	skip_dash_recovery_while_moving()

func skip_dash_recovery_while_moving() -> void:
	if visual.animation != &"DashRoll_CatSmoke" or visual.frame < 10:
		return
	if Input.is_action_pressed("lab_left") or Input.is_action_pressed("lab_right"):
		finish_dash()


func on_visual_animation_finished() -> void:
	if state == State.TALISMAN_PASS:
		if action_left == 0.0:
			finish_talisman_pass()
	elif state == State.TALISMAN_DRAW and visual.animation == &"DrawFoo":
		burst_talisman()
		if not is_on_floor():
			action_left = animation_duration(&"FooExplodeRecoveryInAir")
			play_action(State.TALISMAN_DRAW, &"FooExplodeRecoveryInAir")
		else:
			action_left = 0.0
			set_state(State.IDLE)
	elif state == State.TALISMAN_DRAW:
		talisman_hand.hide()
		action_left = 0.0
		set_state(State.IDLE if is_on_floor() else State.FALL)
	elif visual.animation == &"DashRoll_CatSmoke":
		if state == State.PHASE and previous_dash_frame >= 0:
			leave_dash_afterimage(previous_dash_frame)
		finish_dash()
	elif state == State.HEAL and visual.animation == &"Smoke":
		heal_charges -= 1
		sparring_health = mini(sparring_health + 1, MAX_HEALTH)
		set_state(State.IDLE if is_on_floor() else State.FALL)
		parry_feedback.emit("Healed", Color("#a7ffe3"))
	elif state == State.PICKUP or state == State.UNLOCK:
		if item_reversing:
			item_reversing = false
			action_left = 0.0
			set_state(State.IDLE if is_on_floor() else State.FALL)
		else:
			item_waiting = true
			item_pause_left = pickup_pause

func stop_dash_at_wall() -> void:
	if state != State.PHASE or not is_on_wall() or get_wall_normal().x * facing >= 0.0:
		return
	if previous_dash_frame >= 0:
		leave_dash_afterimage(previous_dash_frame)
	finish_dash()

func finish_dash() -> void:
	if state != State.PHASE:
		return
	action_left = 0.0
	cooldown_left = dash_cooldown
	velocity.x = 0.0
	set_state(State.IDLE if is_on_floor() else State.FALL)


func update_strike_effect() -> void:
	if strike_contact_frame >= 0 and visual.frame >= strike_contact_frame:
		strike_contact_frame = -1
		record_strike_contact()
	if queued_effect != &"" and visual.frame >= queued_effect_frame:
		var effect := queued_effect
		queued_effect = &""
		play_slash_effect(effect)

func record_strike_contact() -> void:
	contact_damage = attack_damage
	contact_bounds = slash_bounds()
	if visual.animation == &"JumpKick":
		contact_bounds = Rect2(global_position - Vector2(18, 0), Vector2(36, 36))
	strike_contact_count += 1

func preserve_cancelled_slash() -> void:
	if queued_effect != &"":
		play_slash_effect(queued_effect)
	if strike_contact_frame >= 0 or pogo_pending:
		record_strike_contact()
	if not slash_effect.visible or not slash_effect.is_playing():
		return
	var effect := AnimatedSprite2D.new()
	effect.sprite_frames = slash_effect.sprite_frames
	effect.flip_h = slash_effect.flip_h
	effect.texture_filter = slash_effect.texture_filter
	effect.z_index = slash_effect.z_index
	effect.top_level = true
	add_child(effect)
	effect.global_transform = slash_effect.global_transform
	effect.animation_finished.connect(effect.queue_free)
	effect.play(slash_effect.animation)
	effect.set_frame_and_progress(slash_effect.frame, slash_effect.frame_progress)
	slash_effect.stop()
	slash_effect.hide()

func play_slash_effect(clip: StringName) -> void:
	slash_effect.stop()
	slash_effect.flip_h = facing < 0 if visual.animation in WALL_ATTACKS else visual.flip_h
	var is_finisher := clip == FINISHER_EFFECT and visual.animation == GROUND_FINISHER
	if is_finisher:
		slash_effect.scale = Vector2.ONE * FINISHER_EFFECT_SCALE
		slash_effect.position = Vector2(facing * FINISHER_EFFECT_OFFSET.x, FINISHER_EFFECT_OFFSET.y)
	elif clip in COMBO_EFFECTS and clip != FINISHER_EFFECT:
		var size := slash_effect.sprite_frames.get_frame_texture(clip, 0).get_size()
		var bounds := slash_bounds()
		slash_effect.scale = bounds.size / size
		slash_effect.position = bounds.get_center() - global_position
	elif clip == &"Effect_HoHoYee_Parry_Sky":
		slash_effect.scale = visual.scale * 0.95
		slash_effect.position = Vector2(0, -34.0)
	else:
		slash_effect.scale = visual.scale
		slash_effect.position = visual.position
	slash_effect.show()
	slash_effect.play(clip)
	if is_finisher:
		slash_effect.set_frame_and_progress(FINISHER_IMPACT_FRAME, 0.0)

func pogo_bounce() -> void:
	pogo_pending = false
	velocity.y = -pogo_speed
	air_dash_used = false
	cooldown_left = 0.0

func play_action(next: State, clip: StringName) -> void:
	strike_contact_frame = -1
	queued_effect = &""
	state = next
	visual.self_modulate = Color.WHITE
	repeat_parry_lock = 0.06 if next == State.COUNTER else 0.0
	if next != State.COUNTER:
		recoil_speed = 0.0
	visual.flip_h = facing < 0
	visual.stop()
	visual.play(clip)

func animation_duration(clip: StringName) -> float:
	var frames := visual.sprite_frames
	var total := 0.0
	for index in frames.get_frame_count(clip):
		total += frames.get_frame_duration(clip, index)
	return total / frames.get_animation_speed(clip)

func can_start_parry() -> bool:
	return parry_buffer_left > 0.0 and parry_rearm_left == 0.0

func start_parry(grounded: bool) -> void:
	parry_buffer_left = 0.0
	combo_step = 0
	combo_queued = false
	var pose := &"Parry_Sky"
	if grounded:
		pose = GROUND_PARRY_POSES[ground_parry_pose]
		ground_parry_pose = (ground_parry_pose + 1) % GROUND_PARRY_POSES.size()
	elif is_on_wall():
		pose = &"WallParry"
	var active_parry_window := maxf(0.035, parry_window - 0.0175 * parry_misses)
	action_left = active_parry_window + parry_recovery
	play_action(State.PARRY, pose)
	if pose == &"Parry_Sky":
		play_slash_effect(&"Effect_HoHoYee_Parry_Sky")

func start_guard_charge() -> void:
	combo_step = 0
	state = State.GUARD_CHARGE
	visual.flip_h = facing < 0
	visual.play(&"ParryCounterPrepare")

func can_kick_counter() -> bool:
	return state == State.PARRY and visual.animation == &"Parry_Sky" and not is_on_floor() and not is_on_wall() and parry_active_time_left() > 0.0

func kick_counter() -> void:
	pogo_bounce()
	action_left = 0.30
	play_action(State.COUNTER, &"JumpKick")
	queue_strike_effect(&"JumpKickEFFECT", 2)

func face_parried_attacker(attacker_x: float) -> void:
	if attacker_x != INF and absf(attacker_x - global_position.x) > 1.0:
		facing = 1 if attacker_x > global_position.x else -1
		visual.flip_h = facing < 0
		if slash_effect.visible and slash_effect.animation == &"Effect_HoHoYee_Parry_Sky":
			slash_effect.flip_h = visual.flip_h

func receive_sparring_hit(heavy: bool = false, kickable: bool = false, attacker_x: float = INF) -> bool:
	imprecise_parry = false
	if kickable and can_kick_counter():
		face_parried_attacker(attacker_x)
		parry_rearm_left = ground_parry_rearm if is_on_floor() else 0.0
		parry_misses = 0
		qi = mini(qi + 1, 3)
		kick_counter()
		parry_landed.emit()
		parry_feedback.emit("Kick counter", Color("#76ffac"))
		return true
	var correct_guard := state == State.HEAVY_GUARD or (state == State.PARRY and not heavy)
	if correct_guard and parry_active_time_left() > 0.0:
		face_parried_attacker(attacker_x)
		parry_rearm_left = ground_parry_rearm if is_on_floor() else 0.0
		parry_misses = 0
		qi = mini(qi + 1, 3)
		if not is_on_floor():
			air_dash_used = false
			air_jump_used = false
			cooldown_left = 0.0
		action_left = 0.26
		var heavy_counter := state == State.HEAVY_GUARD
		var air_counter := not is_on_floor()
		if heavy_counter:
			play_action(State.COUNTER, &"ParryCounterAttack")
			play_slash_effect(&"heavy_parry_fx")
		elif visual.animation == &"WallParry" or (air_counter and is_on_wall()):
			action_left = 0.13
			play_action(State.COUNTER, &"WallParry")
			play_slash_effect(&"precise_parry_fx")
		elif air_counter:
			action_left = 0.13
			play_action(State.COUNTER, &"Parry_Sky")
			if not slash_effect.visible or slash_effect.animation != &"Effect_HoHoYee_Parry_Sky":
				play_slash_effect(&"Effect_HoHoYee_Parry_Sky")
		else:
			start_recoil_parry()
			play_slash_effect(&"precise_parry_fx")
		parry_landed.emit()
		parry_feedback.emit("Heavy counter" if heavy_counter else "Precise parry", Color("#a7ffe3"))
		return true
	if not heavy and state == State.PARRY and action_left > GLANCING_PARRY_CUTOFF and parry_strain_left == 0.0:
		face_parried_attacker(attacker_x)
		parry_rearm_left = 0.0
		parry_strain_left = 1.35
		qi = mini(qi + 1, 3)
		imprecise_parry = true
		if is_on_floor():
			start_recoil_parry()
		else:
			action_left = 0.10
			play_action(State.HURT, &"ParriedKnockBack")
		parry_landed.emit()
		parry_feedback.emit("Glancing parry", Color("#ffce7e"))
		return true
	sparring_health -= 1
	combo_step = 0
	combo_queued = false
	if sparring_health <= 0:
		die()
	else:
		action_left = 0.27
		play_action(State.HURT, &"Hurt")
	return false

func start_recoil_parry() -> void:
	recoil_speed = -facing * 235.0
	action_left = animation_duration(&"ParriedKnockBack")
	play_action(State.COUNTER, &"ParriedKnockBack")

func start_talisman_pass(target: Rect2, limits: Vector2) -> bool:
	if dead or not target.has_area() or state in [State.TALISMAN_PASS, State.TALISMAN_DRAW]:
		return false
	if (action_left > 0.0 and state != State.COUNTER) or qi == 0:
		return false
	qi -= 1
	var direction := target.get_center().x - global_position.x
	if absf(direction) > 1.0:
		facing = 1 if direction > 0.0 else -1
	talisman_target = target
	talisman_limits = limits
	talisman_contact_done = false
	parry_buffer_left = 0.0
	pogo_pending = false
	recoil_speed = 0.0
	action_left = TALISMAN_PASS_DURATION
	play_action(State.TALISMAN_PASS, &"FooAttackInitDash")
	talisman_hand.position = Vector2(-facing * 15.0, -35.0)
	talisman_hand.show()
	return true

func check_talisman_burst_frame() -> void:
	if state == State.TALISMAN_DRAW and visual.animation == &"DrawFoo" and visual.frame >= TALISMAN_BURST_FRAME:
		burst_talisman()

func burst_talisman() -> void:
	if talisman_contact_done:
		talisman_contact_done = false
		talisman_burst.emit()

func finish_talisman_pass() -> void:
	talisman_hand.hide()
	velocity.x = 0.0
	if talisman_contact_done:
		action_left = animation_duration(&"DrawFoo")
		play_action(State.TALISMAN_DRAW, &"DrawFoo")
	else:
		set_state(State.IDLE if is_on_floor() else State.FALL)

func update_talisman_sequence(delta: float) -> void:
	var previous_left := action_left
	action_left = move_toward(action_left, 0.0, delta)
	var carrying := state == State.TALISMAN_PASS and not talisman_contact_done
	talisman_hand.visible = carrying
	if carrying:
		var hand_offset := Vector2(-facing * (17.0 + float(visual.frame % 3) * 1.5), -35.0 - float(visual.frame % 3) * 1.5)
		talisman_hand.position = talisman_hand.position.lerp(hand_offset, minf(delta * 18.0, 1.0))
		talisman_hand.rotation = lerp_angle(talisman_hand.rotation, -facing * 0.28, minf(delta * 16.0, 1.0))
	velocity.x = 0.0
	var hold_height := state == State.TALISMAN_PASS or visual.animation == &"DrawFoo"
	if hold_height and not is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y += gravity * delta
	if state != State.TALISMAN_PASS or not talisman_target.has_area():
		move_and_slide()
		return
	var old_bounds := body_bounds()
	if not talisman_contact_done:
		var edge := talisman_target.end.x if facing > 0 else talisman_target.position.x
		talisman_pass_destination = clampf(edge + facing * (old_bounds.size.x * 0.5 + 14.0), talisman_limits.x, talisman_limits.y)
	if previous_left > 0.0 and delta > 0.0:
		var previous := smoothstep(0.0, TALISMAN_PASS_DURATION, TALISMAN_PASS_DURATION - previous_left)
		var progress := smoothstep(0.0, TALISMAN_PASS_DURATION, TALISMAN_PASS_DURATION - action_left)
		var fraction := (progress - previous) / maxf(1.0 - previous, 0.000001)
		var distance := maxf(0.0, (talisman_pass_destination - global_position.x) * facing)
		velocity.x = facing * distance * fraction / delta
	move_and_slide()
	if not talisman_contact_done and old_bounds.merge(body_bounds()).intersects(talisman_target):
		talisman_contact_done = true
		talisman_hand.hide()
		visual.play(&"FooAttacHit")
	if action_left == 0.0:
		velocity.x = 0.0
		if not visual.is_playing():
			finish_talisman_pass()

func body_bounds() -> Rect2:
	var collider: CollisionShape2D = $CollisionShape2D
	return collider.global_transform * collider.shape.get_rect()

func guard_bounds() -> Rect2:
	var bounds := body_bounds().grow_individual(16.0, 10.0, 16.0, 3.0)
	return bounds

func parry_active_time_left() -> float:
	if state == State.HEAVY_GUARD:
		return maxf(action_left - heavy_guard_recovery, 0.0)
	if state == State.PARRY:
		return maxf(action_left - parry_recovery, 0.0)
	return 0.0

func defense_debug_text() -> String:
	return "%s  %s [%d]\nParry %.2fs   buffer %.2fs\nParry held %.2fs   strain %.2fs" % [
		State.keys()[state], visual.animation, visual.frame, parry_active_time_left(), parry_buffer_left,
		parry_hold_time, parry_strain_left,
	]

func slash_bounds() -> Rect2:
	if visual.animation == GROUND_FINISHER:
		# The D arc's impact frame has a transparent margin on the left.
		var bounds := Rect2(FINISHER_EFFECT_OFFSET + FINISHER_IMPACT_RECT.position * FINISHER_EFFECT_SCALE,
			FINISHER_IMPACT_RECT.size * FINISHER_EFFECT_SCALE)
		if facing < 0:
			bounds.position.x = -bounds.end.x
		bounds.position += global_position
		return bounds
	var combo := visual.animation in GROUND_COMBO or visual.animation in AIR_COMBO
	var overlap := SLASH_OVERLAP if combo else 0.0
	var left := global_position.x - overlap if facing > 0 else global_position.x - attack_range
	var height := 98.0 if combo else 70.0
	var bottom := 20.0 if combo else 4.0
	return Rect2(left, global_position.y + bottom - height, attack_range + overlap, height)

func try_weapon_clash(shapes: Array[CollisionShape2D], _attacker: Node2D) -> bool:
	if dead or (state != State.PARRY and state != State.HEAVY_GUARD):
		return false
	var heavy: bool = _attacker.get("clip") == "Run"
	if heavy and state != State.HEAVY_GUARD:
		return false
	var guard := guard_bounds()
	for hitbox in shapes:
		if hitbox.disabled or hitbox.shape == null:
			continue
		var weapon: Rect2 = hitbox.global_transform * hitbox.shape.get_rect()
		if guard.intersects(weapon) and can_block_boss_hit(heavy):
			var blocked := receive_sparring_hit(heavy, false, _attacker.global_position.x)
			if blocked:
				boss_hit_cooldown = 0.25
			return blocked
	return false

func can_block_boss_hit(heavy: bool) -> bool:
	if state == State.HEAVY_GUARD:
		return parry_active_time_left() > 0.0
	if state != State.PARRY or heavy:
		return false
	return parry_active_time_left() > 0.0 or (action_left > GLANCING_PARRY_CUTOFF and parry_strain_left == 0.0)

func make_big_shockwave(parent_node: Node, _direction: float) -> Area2D:
	if boss_wave_scene == null:
		return null
	var wave := boss_wave_scene.instantiate() as Area2D
	parent_node.add_child(wave)
	return wave

func try_reflect_shockwave(wave: Node2D, _incoming_speed: float, _sender: Node2D) -> bool:
	if dead or not can_block_boss_hit(false) or parry_active_time_left() <= 0.0:
		return false
	if not receive_sparring_hit(false, false, wave.global_position.x):
		return false
	boss_hit_cooldown = 0.25
	if boss_wave_scene != null and wave.scene_file_path == boss_wave_scene.resource_path:
		wave.scale.x *= -1.0
	parry_feedback.emit("Wave reflected", Color("#95dfff"))
	return true

func is_invulnerable() -> bool:
	return state == State.PHASE or state == State.TALISMAN_PASS

func take_damage(amount: int, source: Vector2, tag: String) -> bool:
	if dead or boss_hit_cooldown > 0.0 or is_invulnerable() or tag == "contact":
		return false
	var blocked := receive_sparring_hit(amount > 1, false, source.x)
	boss_hit_cooldown = 0.25 if blocked else 0.75
	if not blocked:
		parry_feedback.emit("Heavy hit" if amount > 1 else "Hit", Color("#ff826a"))
	return true

func try_air_jump() -> bool:
	if air_jump_used:
		return false
	air_jump_used = true
	air_jump_pose = true
	buffer_left = 0.0
	coyote_left = 0.0
	velocity.y = -air_jump_speed
	return true

func jump() -> void:
	air_jump_pose = false
	velocity.y = -jump_speed
	buffer_left = 0.0
	coyote_left = 0.0

func can_dash(grounded: bool) -> bool:
	return cooldown_left == 0.0 and (grounded or not air_dash_used)

func start_dash(grounded: bool) -> void:
	if not grounded:
		air_dash_used = true
	action_left = animation_duration(&"DashRoll_CatSmoke")
	velocity = Vector2(phase_speed * facing, 0.0)
	previous_dash_frame = -1
	play_action(State.PHASE, &"DashRoll_CatSmoke")
	previous_dash_frame = visual.frame

func leave_dash_afterimage(frame: int) -> void:
	var ghost := Sprite2D.new()
	ghost.name = "DashAfterimage"
	ghost.texture = visual.sprite_frames.get_frame_texture(&"DashRoll_CatSmoke", frame)
	ghost.material = preload("res://movement_lab/dash_afterimage.tres")
	ghost.texture_filter = visual.texture_filter
	ghost.flip_h = visual.flip_h
	ghost.modulate.a = 0.57
	add_child(ghost)
	move_child(ghost, 0)
	ghost.top_level = true
	ghost.global_transform = visual.global_transform
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, 0.22)
	fade.tween_callback(ghost.queue_free)

func collect_item(unlock: bool) -> void:
	training_module_active = training_module_active or unlock
	velocity = Vector2.ZERO
	var clip := &"unlock" if unlock else &"pickup"
	item_waiting = false
	item_reversing = false
	action_left = 2.0 * animation_duration(clip) + pickup_pause
	play_action(State.UNLOCK if unlock else State.PICKUP, clip)

func die() -> void:
	visual.self_modulate = Color.WHITE
	talisman_hand.hide()
	recoil_speed = 0.0
	queued_effect = &""
	pogo_pending = false
	slash_effect.stop()
	slash_effect.hide()
	velocity = Vector2.ZERO
	action_left = respawn_delay
	set_state(State.DEAD)

func respawn() -> void:
	talisman_hand.hide()
	recoil_speed = 0.0
	boss_hit_cooldown = 0.0
	parry_rearm_left = 0.0
	parry_buffer_left = 0.0
	qi = 0
	queued_effect = &""
	parry_strain_left = 0.0
	pogo_pending = false
	slash_effect.stop()
	slash_effect.hide()
	position = spawn_position
	velocity = Vector2.ZERO
	action_left = 0.0
	cooldown_left = 0.0
	buffer_left = 0.0
	coyote_left = 0.0
	wall_lock_left = 0.0
	air_dash_used = false
	air_jump_used = false
	air_jump_pose = false
	facing = 1
	combo_step = 0
	combo_left = 0.0
	combo_queued = false
	next_wall_slash = false
	sparring_health = MAX_HEALTH
	heal_charges = MAX_HEALS
	parry_hold_time = 0.0
	parry_misses = 0
	parry_miss_decay = 0.0
	visual.self_modulate = Color.WHITE
	set_state(State.IDLE)

func set_state(next: State) -> void:
	strike_contact_frame = -1
	queued_effect = &""
	pogo_pending = false
	state = next
	var animation := String(State.keys()[state]).to_lower()
	visual.flip_h = facing < 0
	if next == State.JUMP:
		animation = "AirJump" if air_jump_pose else "lab_jump"
	elif next == State.WALK:
		animation = "lab_walk"
	# Calling play only when the animation changes lets a walk cycle advance.
	if visual.animation != StringName(animation):
		visual.play(StringName(animation))
