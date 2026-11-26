extends CharacterBody2D

signal health_changed(current: int, maximum: int, phase: int)
signal defeated
signal vanished
signal returned
signal impact_shake(strength: float, duration: float)

const GroundWave = preload("res://ground_wave.gd")
const DEBRIS_TEXTURES := [
	preload("res://hegemol/art/Debris0.png"),
	preload("res://hegemol/art/Debris1.png"),
	preload("res://hegemol/art/Debris2.png"),
	preload("res://hegemol/art/Debris3.png"),
	preload("res://hegemol/art/Debris4.png"),
	preload("res://hegemol/art/Debris5.png"),
]
const UNIT := 48.0
const FALLING_DEBRIS_HEIGHT := 10.5 * UNIT
const FALLING_DEBRIS_WEIGHTS := [1.0, 1.0, 7.0, 2.0, 1.0, 1.0]
const ROCK_DESCENT_RATE := 0.82
const ROCK_SPRITE_SCALE := 0.52
const DEBRIS_HIT_SCALE := 0.48
const DIG_ROCK_LANE_SPACING := 10.0 * UNIT
const BODY_UNIT := UNIT * 1.3
const BODY_CONTACT_WIDTH := 0.88
const BODY_CONTACT_HEIGHT := 0.92
const GRAVITY := 185.0 * UNIT
const FAST_GROUND_WAVE_SPEED := 35.0
const MIGHTY_WAVE_SCALE := 0.75
const CHARGE_REBOUND_RISE_GRAVITY := 3000.0
const CHARGE_REBOUND_FALL_START_GRAVITY := 1850.0
const CHARGE_REBOUND_FALL_MAX_GRAVITY := 4100.0
const PHASE_HP := [600, 700, 800]
const REMATCH_HP := 250
const MOVES := ["Jump","Slam","Dig","Charge","MightySlam","MightyDig"]
const REMATCH_MOVES := ["DoubleSlam", "ChargeDive", "RockVolley"]
@export var arena_center := 0.0
@export var arena_half_width := 825.0
@export var floor_y := 291.0
@export var hit_damage_override := 0
@export var heavy_hit_damage_override := 0
@export var rematch := false
@onready var art: AnimatedSprite2D = $Art
@onready var mace: Area2D = $Mace
@onready var poses: Dictionary = load("res://hegemol/poses.json").data
var target: CharacterBody2D
var target_shape: CollisionShape2D
var charge_rebounding := false
var phase := 0
var hp: int = PHASE_HP[0]
var facing := -1
var live := false
var dead := false
var staggered := false
var hit_active := false
var strike_parried := false
var body_contact_shape := CapsuleShape2D.new()
var mace_speed := 0.0
var mace_spin := 0.0
var queue: Array[Callable] = []
var clip := "Idle"
var elapsed := 0.0
var duration := 0.0
var condition := Callable()
var previous := ""
var penultimate := ""
var hazards: Array[Dictionary] = []
var mighty_dig_rocks: Array[Dictionary] = []
var mighty_dig_facing := 1
var regular_dig_aim_x := 0.0
var sounds := {}
var voices := {}
var last_effect_frame := {}
var impact_playback_id := -1
const VOICE_VARIANTS := {"HNeutral": 3, "HGrunt": 4, "HHeavy": 2, "HTired": 3}
const EFFECT_GAIN := {"HegAttackHit": -6.0, "HegShockwave": -8.0, "HegLand": -5.0, "HegDebris": -7.0}
const EFFECT_COOLDOWN_FRAMES := {"HegShockwave": 7, "HegDebris": 6, "HegDamage": 5}
var combat_audio: AudioStreamPlaybackPolyphonic
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	if rematch:
		hp = REMATCH_HP
	for sound_key in ["HegArrive","HegAttackCharge","HegAttackHit","HegAttackSwing","HegDamage","HegDamageFinal","HegDebris","HegJump","HegLand","HegShockwave"]:
		sounds[sound_key] = load("res://hegemol/sounds/" + sound_key + ".wav")
	for key: String in VOICE_VARIANTS:
		for number in range(1, VOICE_VARIANTS[key] + 1):
			var variant := key + str(number)
			voices[variant] = load("res://hegemol/sounds/" + variant + ".mp3")
	for key in ["HCharge", "HDeath"]:
		voices[key] = load("res://hegemol/sounds/" + key + ".mp3")
	var stream := AudioStreamPolyphonic.new()
	stream.polyphony = 20
	$Audio.stream = stream
	$Audio.play()
	combat_audio = $Audio.get_stream_playback() as AudioStreamPlaybackPolyphonic
	pose("Idle",0)
	call_deferred("begin")

func begin() -> void:
	target = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if not target: return
	target_shape = target.get_node_or_null("Hurtbox/CollisionShape2D")
	if target_shape == null:
		target_shape = target.get_node_or_null("CollisionShape2D")
	add_collision_exception_with(target)
	target.add_collision_exception_with(self)
	face_player()
	art.hide()
	if rematch:
		_begin_rematch()
		return
	pause_for(1.0)
	queue.append(art.show)
	queue.append(sound.bind("HegArrive"))
	queue.append(voice.bind("HNeutral"))
	segment("Arrive", 0, 1)
	queue.append(shake.bind(8.0, 0.13))
	segment("Arrive", 1, poses["Arrive"].size())
	pause_for(0.6)
	queue.append(throw_mace.bind(-200.0,50.0))
	until(func(): return mace.position.y >= position.y-30*UNIT)
	play("IntroAttack",3.0/art.sprite_frames.get_animation_speed("IntroAttack"))
	queue.append(func(): pose("IntroAttack",3))
	until(func(): return mace.position.y >= position.y-3*UNIT)
	segment("IntroAttack",3,4)
	queue.append(hide_mace)
	segment("IntroAttack",4,6)
	queue.append(sound.bind("HegAttackSwing"))
	segment("IntroAttack",6,9)
	queue.append(sound.bind("HegAttackHit"))
	segment("IntroAttack",9,poses["IntroAttack"].size())
	queue.append(func():
		live = true
		health_changed.emit(hp,PHASE_HP[phase],phase+1)
		select_attack("Charge"))

func _begin_rematch() -> void:
	staggered = true
	pause_for(0.35)
	queue.append(face_player)
	queue.append(art.show)
	queue.append(returned.emit)
	queue.append(sound.bind("HegArrive"))
	queue.append(voice.bind("HHeavy"))
	segment("Arrive", 0, 1)
	queue.append(shake.bind(10.0, 0.16))
	segment("Arrive", 1, poses["Arrive"].size())
	pause_for(0.22)
	queue.append(func():
		staggered = false
		live = true
		health_changed.emit(hp, REMATCH_HP, 1)
		select_attack("DoubleSlam"))

func segment(anim: String, first: int, end: int) -> void:
	queue.append(func():
		var fps := art.sprite_frames.get_animation_speed(anim)
		start_clip(anim,(end-first)/fps)
		elapsed=first/fps)

func pause_for(seconds: float) -> void:
	queue.append(func():
		var timer := get_tree().create_timer(seconds,false,true)
		condition = func(): return timer.time_left<=0)

func sound(key: String) -> void:
	if combat_audio == null:
		return
	var frame := Engine.get_physics_frames()
	if frame - int(last_effect_frame.get(key, -100)) < int(EFFECT_COOLDOWN_FRAMES.get(key, 0)):
		return
	last_effect_frame[key] = frame
	if key == "HegAttackHit" and impact_playback_id >= 0 and combat_audio.is_stream_playing(impact_playback_id):
		combat_audio.stop_stream(impact_playback_id)
	var playback_id := combat_audio.play_stream(
		sounds[key], 0.0, EFFECT_GAIN.get(key, 0.0), 1.0, AudioServer.PLAYBACK_TYPE_STREAM
	)
	if key == "HegAttackHit":
		impact_playback_id = playback_id


func voice(key: String) -> void:
	if combat_audio == null:
		return
	var variant := key
	if VOICE_VARIANTS.has(key):
		variant += str(randi_range(1, VOICE_VARIANTS[key]))
	combat_audio.play_stream(voices[variant], 0.0, -1.0, 1.0, AudioServer.PLAYBACK_TYPE_STREAM)


func pose(anim: String, frame: int) -> void:
	var row: Array = poses[anim][frame]
	art.animation = anim
	art.frame = frame
	art.flip_h = facing < 0
	art.offset = Vector2(row[0][0]*facing,row[0][1])
	for i in [1,2]:
		var shape: CollisionShape2D = $Body if i == 1 else $Hitter/Shape
		var rect: Array = row[i]
		shape.position = Vector2(rect[0]*facing,-rect[1])*BODY_UNIT
		(shape.shape as RectangleShape2D).size = Vector2(maxf(rect[2],0.01),maxf(rect[3],0.01))*BODY_UNIT
	var body_size: Vector2 = $Body.shape.size
	var contact_height := body_size.y * BODY_CONTACT_HEIGHT
	body_contact_shape.radius = minf(body_size.x * BODY_CONTACT_WIDTH, contact_height) * 0.5
	body_contact_shape.height = contact_height
	hit_active = float(row[3]) > 0.5
	if not hit_active:
		strike_parried = false

func play(anim: String, seconds := -1.0) -> void:
	queue.append(start_clip.bind(anim,seconds))

func start_clip(anim: String, seconds: float) -> void:
	clip = anim
	elapsed = 0.0
	duration = seconds if seconds >= 0 else poses[anim].size()/art.sprite_frames.get_animation_speed(anim)
	strike_parried = false
	pose(anim,0)

func until(test: Callable) -> void:
	queue.append(func(): condition = test)

func face_player() -> void:
	if target: facing = 1 if target.global_position.x > global_position.x else -1

func _physics_process(dt: float) -> void:
	if not is_instance_valid(target): return
	if target.get("dead") == true: return
	if condition.is_valid() and condition.call(): condition = Callable()
	if duration <= 0 and not condition.is_valid():
		if queue.is_empty() and live: select_attack()
		while not queue.is_empty() and duration <= 0 and not condition.is_valid():
			queue.pop_front().call()
	if duration <= 0 and condition.is_valid() and clip=="Run":
		elapsed += dt*0.75
		pose(clip,int(elapsed*art.sprite_frames.get_animation_speed(clip)) % poses[clip].size())
	if duration > 0:
		var frame: int = int(elapsed * art.sprite_frames.get_animation_speed(clip)) % poses[clip].size()
		pose(clip,frame)
		elapsed += dt
		duration -= dt
	var vertical_gravity := GRAVITY
	if charge_rebounding:
		if velocity.y < 0.0:
			vertical_gravity = CHARGE_REBOUND_RISE_GRAVITY
		else:
			var fall_progress := smoothstep(0.0, 610.0, velocity.y)
			vertical_gravity = lerpf(CHARGE_REBOUND_FALL_START_GRAVITY, CHARGE_REBOUND_FALL_MAX_GRAVITY, fall_progress)
	velocity.y += vertical_gravity * dt
	move_and_slide()
	position.x = clampf(position.x,arena_center-arena_half_width+65,arena_center+arena_half_width-65)
	if mace.visible:
		mace.position.y += mace_speed*dt
		mace.rotation += mace_spin*dt
		if mace_speed > 0 and mace.position.y >= global_position.y-2*UNIT: hide_mace()
	if art.visible and not staggered:
		# Area2D overlap lists can lag behind the current pose or mace transform.
		if hit_active and not strike_parried and target.has_method(&"try_weapon_clash"):
			strike_parried = bool(target.call(&"try_weapon_clash", parry_strike_shapes(), self))
		if hit_active and overlaps_target($Hitter/Shape):
			if not strike_parried:
				hurt(125, "hegemol_strike", clip == "Run")
		elif mace.visible and (overlaps_target($Mace/Head) or overlaps_target($Mace/Handle)):
			hurt(125, "hegemol_mace", true)
		elif _overlaps_contact_body():
			hurt(85, "contact", clip == "Run")
	update_hazards(dt)


func parry_strike_shapes() -> Array[CollisionShape2D]:
	var shapes: Array[CollisionShape2D] = []
	if hit_active and art.visible and not dead and not staggered:
		shapes.append($Hitter/Shape)
	return shapes


func draw_extra_combat_hitboxes(debug: Node2D) -> void:
	if art.visible and not staggered:
		debug.draw_shape(body_contact_shape, $Body.global_transform, debug.CONTACT)
		if mace.visible:
			debug.draw_area_shapes(mace, debug.PROJECTILE)
	for hazard in hazards:
		if hazard.kind in ["rock", "falling"] and not hazard.hit:
			var rock := hazard.node as Sprite2D
			if is_instance_valid(rock) and not rock.is_queued_for_deletion():
				debug.draw_bounds(_debris_damage_bounds(rock, hazard.kind), Transform2D.IDENTITY, debug.PROJECTILE)


func overlaps_target(hitbox: CollisionShape2D) -> bool:
	if hitbox.disabled or not hitbox.shape:
		return false
	return _overlaps_hurtbox(hitbox.shape, hitbox.global_transform)


func _overlaps_contact_body() -> bool:
	return _overlaps_hurtbox(body_contact_shape, $Body.global_transform)


func _overlaps_hurtbox(shape: Shape2D, shape_transform: Transform2D) -> bool:
	if not target_shape or target_shape.disabled or not target_shape.shape:
		return false
	return shape.collide(shape_transform, target_shape.shape, target_shape.global_transform)


func hurt(amount: int, damage_tag := "hegemol", heavy := false) -> bool:
	var damage_override := heavy_hit_damage_override if heavy and heavy_hit_damage_override > 0 else hit_damage_override
	var damage := damage_override if damage_override > 0 else amount
	return bool(target.call("take_damage", damage, global_position, damage_tag))


func telegraph_threat(fighter: Node2D) -> StringName:
	if dead or staggered or not art.visible:
		return &""
	var offset := fighter.global_position - global_position
	if absf(offset.y) > 210.0 or offset.x * facing < -65.0:
		return &""
	if absf(offset.x) < 425.0:
		if clip == "RunAntic":
			return &"charge_windup"
		if clip == "Run":
			return &"charge"
	if (hit_active or clip in ["Attack", "Punch", "PunchAntic"]) and absf(offset.x) < 250.0:
		return &"strike"
	return &""

func select_attack(forced := "") -> void:
	var desired := 1 if target.position.x > position.x else -1
	if desired != facing: play("Turn")
	queue.append(face_player)
	if rematch:
		_select_rematch_attack(forced)
		return
	var room := arena_half_width - (position.x-arena_center)*desired
	var weights := [2,1,1,1,1,1]
	if room < arena_half_width*2.0/3.0+2*UNIT: weights = [2,0,0,4,2,2]
	elif room > arena_half_width*2.0: weights = [2,2,2,0,1,1]
	var choices: Array[String] = []
	for i in MOVES.size():
		var move: String = MOVES[i]
		if move == previous or (i==4 and phase<1) or (i==5 and phase<2): continue
		if previous=="Jump" and i>=4 or previous=="Dig" and move=="Slam": continue
		for j in maxi(0,weights[i]-int(move==penultimate)): choices.append(move)
	var chosen: String = choices.pick_random() if not choices.is_empty() else "Jump"
	if not forced.is_empty(): chosen = forced
	penultimate = previous
	previous = chosen
	match chosen:
		"Jump": jump("target")
		"Slam":
			queue.append(voice.bind("HNeutral"))
			play("AttackAntic")
			if phase>0 and rng.randf()<0.5:
				jump("slam")
			else:
				queue.append(sound.bind("HegAttackSwing"))
				play("Attack")
				impact(35,phase+1)
				play("AttackRecover")
		"Dig": dig(false)
		"Charge":
			queue.append(voice.bind("HCharge"))
			for i in phase+1:
				queue.append(face_player)
				play("RunAntic")
				if i==0: pause_for(0.3)
				queue.append(func(): velocity.x = facing*30*UNIT)
				play("Run",0.05)
				until(func(): return (position.x-arena_center)*facing>=arena_half_width-68 or is_on_wall())
				queue.append(sound.bind("HegShockwave"))
				queue.append(voice.bind("HHeavy" if i == phase else "HGrunt"))
				queue.append(start_charge_rebound)
				play("Jump",0.12)
				until(is_on_floor)
				queue.append(finish_charge_rebound)
				queue.append(land.bind(8.0))
				queue.append(debris.bind(2 if i==phase else 1))
			landing_waves(20)
			play("Land")
		"MightySlam":
			jump("back")
			play("AttackAntic")
			queue.append(voice.bind("HCharge"))
			queue.append(sound.bind("HegAttackCharge"))
			play("AttackAnticLoop", 1.05)
			queue.append(voice.bind("HGrunt"))
			queue.append(sound.bind("HegAttackSwing"))
			play("Attack")
			queue.append(mace_impact.bind(12.0, 0.17))
			queue.append(launch_mighty_wave)
			queue.append(debris.bind(3))
			play("AttackRecover")
		"MightyDig":
			jump("back")
			dig(true)
			jump("volley")
	play("Idle",0.0)

func _select_rematch_attack(forced: String) -> void:
	var choices := REMATCH_MOVES.duplicate()
	choices.erase(previous)
	var chosen: String = choices.pick_random() if forced.is_empty() else forced
	previous = chosen
	match chosen:
		"DoubleSlam":
			queue.append(voice.bind("HCharge"))
			play("AttackAntic")
			queue.append(sound.bind("HegAttackSwing"))
			play("Attack")
			queue.append(mace_impact.bind(9.0, 0.13))
			queue.append(forward_wave.bind(34.0, true))
			segment("AttackRecover", 0, 3)
			play("AttackAntic")
			queue.append(sound.bind("HegAttackSwing"))
			play("Attack")
			queue.append(mace_impact.bind(12.0, 0.17))
			queue.append(launch_mighty_wave)
			queue.append(func(): wave(-facing, 43.0, false, 0.0))
			queue.append(debris.bind(2))
			play("AttackRecover")
		"ChargeDive":
			queue.append(voice.bind("HCharge"))
			for pass_index in 2:
				play("RunAntic")
				queue.append(func(): velocity.x = facing * 36.0 * UNIT)
				play("Run", 0.05)
				until(func(): return (position.x - arena_center) * facing >= arena_half_width - 68.0 or is_on_wall())
				queue.append(start_charge_rebound)
				play("Jump", 0.12)
				until(is_on_floor)
				queue.append(finish_charge_rebound)
				queue.append(land.bind(9.0))
				if pass_index == 0:
					queue.append(func(): wave(-facing, 25.0, false, 0.0))
				segment("Land", 0, 3)
				play("Turn")
				queue.append(func(): facing *= -1)
			queue.append(face_player)
			jump("slam")
		"RockVolley":
			dig(true)
			jump("volley")
			queue.append(face_player)
			dig(false)
	play("Idle", 0.0)
	pause_for(0.14)

func start_charge_rebound() -> void:
	charge_rebounding = true
	velocity = Vector2(-facing * 210.0, -750.0)


func finish_charge_rebound() -> void:
	charge_rebounding = false
	stop_horizontal()


func stop_horizontal() -> void: velocity.x = 0

func jump(mode: String) -> void:
	if mode in ["center", "volley"]:
		queue.append(voice.bind("HCharge"))
	play("JumpAntic")
	queue.append(func():
		var dest := target.position.x
		if mode=="back": dest = (position.x+arena_center-facing*arena_half_width)*0.5
		elif mode=="center": dest = arena_center
		elif mode=="volley": dest = position.x
		velocity = Vector2((dest-position.x)*(1.5 if mode=="center" else 1.0),-60*UNIT)
		sound("HegJump"))
	play("JumpAttackUp" if mode in ["slam","volley"] else "Jump",0.2)
	if mode in ["slam","volley"]:
		until(func(): return velocity.y>=0)
		if mode=="slam":
			until(func(): return position.y>=floor_y-8*UNIT)
			queue.append(sound.bind("HegAttackSwing"))
			segment("JumpAttackHit",0,2)
			until(is_on_floor)
			queue.append(stop_horizontal)
			impact(35,phase+1)
			segment("JumpAttackHit",2,poses["JumpAttackHit"].size())
			return
		queue.append(voice.bind("HHeavy"))
		queue.append(sound.bind("HegAttackSwing"))
		segment("JumpAttackHit",0,2)
		queue.append(aim_rocks)
		segment("JumpAttackHit",2,3)
		play("Jump",0.02)
	until(is_on_floor)
	queue.append(stop_horizontal)
	queue.append(land.bind(10.0 if mode == "volley" else 6.0))
	if mode == "volley":
		landing_waves(40)
	play("Land")

func dig(mighty: bool) -> void:
	queue.append(voice.bind("HGrunt"))
	queue.append(sound.bind("HegAttackSwing"))
	if not mighty:
		queue.append(func(): regular_dig_aim_x = target.global_position.x)
	play("DigAntic")
	queue.append(mace_impact.bind(8.0, 0.12))
	queue.append(func(): velocity.x = facing*2*UNIT)
	play("Dig",0.2 if mighty else 0.4)
	queue.append(stop_horizontal)
	queue.append(sound.bind("HegAttackSwing"))
	if mighty:
		queue.append(loft_debris.bind(true))
	else:
		queue.append(func(): loft_debris(false, regular_dig_aim_x))
	if not mighty: queue.append(forward_wave.bind(15))
	play("DigEnd")

func shake(strength: float, shake_time: float) -> void:
	impact_shake.emit(strength, shake_time)


func land(strength: float) -> void:
	sound("HegLand")
	shake(strength, 0.12)


func mace_impact(strength: float, shake_time: float) -> void:
	sound("HegAttackHit")
	shake(strength, shake_time)


func impact(speed: float,count: int) -> void:
	queue.append(mace_impact.bind(10.0, 0.14))
	queue.append(forward_wave.bind(speed, true))
	queue.append(debris.bind(count))

func forward_wave(speed: float, heavy := false) -> void:
	wave(facing, speed, heavy)
func landing_waves(speed: float) -> void:
	queue.append(wave.bind(-1, speed, false, 0.0))
	queue.append(wave.bind(1, speed, false, 0.0))

func throw_mace(speed: float,height: float) -> void:
	mace.position = global_position + Vector2(-0.75*facing,-height)*UNIT
	mace.rotation = 0
	mace_speed = -speed*UNIT
	mace_spin = deg_to_rad(-560.0*facing)
	mace.show()

func hide_mace() -> void: mace.hide()

func punches() -> void:
	jump("center")
	queue.append(face_player)
	play("PunchAntic")
	queue.append(sound.bind("HegAttackSwing"))
	queue.append(throw_mace.bind(45,6))
	var fps := art.sprite_frames.get_animation_speed("Punch")
	for i in 8:
		if i==7: queue.append(throw_mace.bind(-69,70))
		play("Punch",3.0/fps)
		queue.append(voice.bind("HGrunt"))
		impact(35,2 if phase==2 and i%2==1 else 1)
		queue.append(func(): duration=4.0/fps)
		queue.append(func(): facing *= -1)
		if i==0: queue.append(hide_mace)
	until(func(): return not mace.visible)
	play("Idle",0.0)

func take_damage(amount: int,_source := Vector2.ZERO,_tag := "") -> bool:
	if dead or not live or amount<=0: return false
	if staggered:
		if clip!="Stagger" or art.frame!=4 or not condition.is_valid(): return false
		condition=Callable()
	hp=maxi(0,hp-amount)
	health_changed.emit(hp, REMATCH_HP if rematch else PHASE_HP[phase], phase + 1)
	sound("HegDamage" if hp else "HegDamageFinal")
	if hp: return true
	shake(9.0, 0.13)
	voice("HHeavy")
	queue.clear()
	mighty_dig_rocks.clear()
	condition=Callable()
	duration=0
	hide_mace()
	charge_rebounding = false
	staggered=true
	velocity=Vector2(-facing*7.5,-25)*UNIT
	play("Stagger",0.15)
	until(is_on_floor)
	queue.append(stop_horizontal)
	queue.append(land.bind(8.0))
	queue.append(start_hold)
	if phase==2 or rematch:
		live=false
		dead=true
		queue.append(voice.bind("HTired"))
		pause_for(1.0)
		queue.append(voice.bind("HDeath"))
		segment("Stagger",5,poses["Stagger"].size())
		queue.append(art.hide)
		queue.append(vanished.emit)
		pause_for(1.0)
		queue.append(func(): defeated.emit(); queue_free())
	else:
		phase+=1
		hp=PHASE_HP[phase]
		health_changed.emit(hp,PHASE_HP[phase],phase+1)
		queue.append(voice.bind("HNeutral"))
		segment("Stagger",5,10)
		queue.append(func(): staggered=false)
		punches()
	return true

func start_hold() -> void:
	pose("Stagger",4)
	var timer := get_tree().create_timer(1.0,false,true)
	condition = func(): return timer.time_left<=0

func wave(direction: int, speed: float, heavy := false, spawn_offset := 4.0 * UNIT) -> void:
	var effect := GroundWave.new()
	effect.heavy = heavy
	effect.spread_time_multiplier = maxf(1.0, FAST_GROUND_WAVE_SPEED / maxf(1.0, speed))
	effect.scale.x = direction
	add_child(effect)
	effect.top_level = true
	effect.global_position = Vector2(global_position.x + direction * spawn_offset, floor_y)
	var top_speed := direction * speed * UNIT
	GroundWave.track(effect, self, top_speed)
	hazards.append({
		"node": effect,
		"kind": "wave",
		"motion": Vector2(top_speed * 0.18, 0.0),
		"top_speed": top_speed,
		"wave_age": 0.0,
		"life": 3.4,
		"hit": false,
	})
	sound("HegShockwave")


func launch_mighty_wave() -> void:
	if not target.has_method(&"make_big_shockwave"):
		return
	var projectile := target.call(&"make_big_shockwave", self, float(facing)) as Area2D
	if projectile == null:
		return
	projectile.top_level = true
	projectile.scale = Vector2(facing * MIGHTY_WAVE_SCALE, MIGHTY_WAVE_SCALE)
	projectile.monitoring = false
	projectile.monitorable = false
	projectile.collision_layer = 0
	projectile.collision_mask = 0
	var shape := projectile.get_node("CollisionShape2D") as CollisionShape2D
	var hit_bounds: Rect2 = shape.global_transform * shape.shape.get_rect()
	var floor_offset := hit_bounds.end.y - projectile.global_position.y
	projectile.global_position = Vector2(global_position.x + facing * 125.0, floor_y - floor_offset)
	GroundWave.track(projectile, self, facing * 590.0)
	hazards.append({
		"node": projectile,
		"shape": shape,
		"kind": "mighty_wave",
		"motion": Vector2(facing * 590.0, 0.0),
		"life": 4.0,
		"hit": false,
	})
	sound("HegShockwave")


func debris(count: int) -> void:
	var spread_across_arena := clip=="Punch"
	var side := signf(position.x-arena_center)
	if clip=="Jump": side *= -1
	for i in count:
		if i>0:
			await get_tree().create_timer(0.5,false,true).timeout
		if dead: return
		var x := arena_center+rng.randf_range(-arena_half_width+2*UNIT,arena_half_width-2*UNIT) if spread_across_arena else arena_center+side*rng.randf_range(0,arena_half_width)
		add_hazard("falling",Vector2(x,floor_y-FALLING_DEBRIS_HEIGHT),Vector2.DOWN*10*UNIT,2.0)

func loft_debris(mighty: bool, aim_x := NAN) -> void:
	if mighty:
		mighty_dig_rocks.clear()
		mighty_dig_facing = facing
	else:
		if is_nan(aim_x):
			aim_x = target.global_position.x
		# Even with aim locked, the wide fan can put its rear lanes behind the mace.
		var front := global_position.x * facing + 1.5 * UNIT
		aim_x = maxf(aim_x * facing, front + 2.0 * DIG_ROCK_LANE_SPACING) * facing
	var origin := global_position+Vector2(facing*5.5,2.6)*UNIT
	for i in range(-2,3):
		var flight := 0.8 if mighty else 1.0
		var dest := Vector2(origin.x+facing*i*UNIT,global_position.y-10*UNIT) if mighty else Vector2(aim_x + facing * DIG_ROCK_LANE_SPACING * i, floor_y)
		var motion := (dest-origin)/flight-Vector2.DOWN*45*UNIT*flight
		var rock := add_hazard("rock",origin,motion,4.0,mighty)
		if mighty:
			rock.mighty_dig_landing_x = arena_center + facing * (arena_half_width * 0.5 + 4.0 * UNIT * i)
			mighty_dig_rocks.append(rock)

func aim_rocks() -> void:
	var active_rocks: Array[Dictionary] = []
	var advance := 0.0
	for rock in mighty_dig_rocks:
		if not is_instance_valid(rock.node):
			continue
		var visual := rock.node as Node2D
		if visual.is_queued_for_deletion():
			continue
		active_rocks.append(rock)
		var front_x := maxf(global_position.x * mighty_dig_facing, visual.global_position.x * mighty_dig_facing)
		advance = maxf(advance, front_x + 1.0 - float(rock.mighty_dig_landing_x) * mighty_dig_facing)
	for rock in active_rocks:
		rock.suspend = false
		rock.aimed = true
		var destination := Vector2(float(rock.mighty_dig_landing_x) + advance * mighty_dig_facing, floor_y)
		rock.motion = rock.node.global_position.direction_to(destination) * 50.0 * UNIT
	mighty_dig_rocks.clear()

func add_hazard(kind: String, pos: Vector2, motion: Vector2, life: float, suspend := false) -> Dictionary:
	var rock := Sprite2D.new()
	var texture_index := rng.rand_weighted(FALLING_DEBRIS_WEIGHTS) if kind == "falling" else rng.randi_range(0, DEBRIS_TEXTURES.size() - 1)
	rock.texture = DEBRIS_TEXTURES[texture_index]
	rock.scale = Vector2.ONE * (ROCK_SPRITE_SCALE if kind == "rock" else DEBRIS_HIT_SCALE)
	add_child(rock)
	rock.top_level = true
	rock.global_position = pos
	var hazard := {"node": rock, "kind": kind, "motion": motion, "life": life,
		"hit": false, "suspend": suspend, "aimed": false}
	if kind == "falling":
		hazard.spin = rng.randf_range(1.6, 2.8) * (-1.0 if rng.randf() < 0.5 else 1.0)
	hazards.append(hazard)
	return hazard


func _debris_damage_bounds(rock: Sprite2D, kind: String) -> Rect2:
	var hit_rect := rock.get_rect()
	if kind == "falling":
		# Keep the contact area stable while the falling sprite rotates.
		return Rect2(rock.global_position + hit_rect.position * rock.scale, hit_rect.size * rock.scale)
	if kind == "rock":
		var hit_size := hit_rect.size * DEBRIS_HIT_SCALE / ROCK_SPRITE_SCALE
		hit_rect = Rect2(hit_rect.get_center() - hit_size * 0.5, hit_size)
	return rock.global_transform * hit_rect


func update_hazards(dt: float) -> void:
	if hazards.is_empty():
		return
	var has_target_shape := is_instance_valid(target_shape) and not target_shape.disabled and target_shape.shape != null
	var target_bounds := Rect2()
	if has_target_shape:
		target_bounds = target_shape.global_transform * target_shape.shape.get_rect()
	for i in range(hazards.size()-1,-1,-1):
		var h: Dictionary=hazards[i]
		var visual: Node2D=h.node
		h.life-=dt
		# Slow the whole trajectory step on descent so the rocks keep the same landing spread.
		var motion_step := dt * ROCK_DESCENT_RATE if h.kind == "rock" and h.motion.y > 0.0 else dt
		if h.kind=="rock" and not h.aimed:
			h.motion.y+=90*UNIT*motion_step
			if h.suspend: h.motion.y=minf(h.motion.y,0.0)
			visual.rotation+=dt*3
		elif h.kind == "falling":
			visual.rotation += h.spin * dt
		if h.kind == "wave":
			h.wave_age += dt
			h.motion.x = GroundWave.travel_speed(float(h.top_speed), float(h.wave_age))
			(visual as GroundWave).expand(float(h.wave_age))
		visual.position+=h.motion*motion_step
		var is_shockwave: bool = h.kind in ["wave", "mighty_wave"]
		if h.get("reflected", false):
			if GroundWave.reflected_hit(visual, self, 95 if h.kind == "mighty_wave" else 65):
				h.life = 0.0
		elif not h.hit and not dead:
			var hit := false
			if h.kind == "wave" and has_target_shape:
				var ground_wave := visual as GroundWave
				hit = ground_wave.overlaps_player(target_bounds)
			elif h.kind == "mighty_wave" and has_target_shape:
				var shape: CollisionShape2D = h.shape
				hit = shape.shape.collide(shape.global_transform, target_shape.shape, target_shape.global_transform)
			elif h.kind in ["rock", "falling"] and has_target_shape:
				var rock := visual as Sprite2D
				hit = target_bounds.intersects(_debris_damage_bounds(rock, h.kind))
			if hit:
				var incoming_speed: float = h.top_speed if h.kind == "wave" else h.motion.x
				if is_shockwave and target.has_method(&"try_reflect_shockwave") and target.try_reflect_shockwave(visual, incoming_speed, self):
					var outgoing_speed := GroundWave.reflected_speed(incoming_speed)
					h.reflected = true
					h.motion.x = outgoing_speed
					if h.kind == "wave":
						h.top_speed = outgoing_speed
					h.life = maxf(float(h.life), 2.5)
				else:
					var damage_tag := "hegemol_shockwave" if is_shockwave else "hegemol_debris"
					h.hit = hurt(65, damage_tag, h.kind == "mighty_wave")
		if h.kind in ["rock","falling"] and visual.position.y>floor_y: sound("HegDebris")
		var exit_margin := 110.0
		if h.kind == "wave":
			var ground_wave := visual as GroundWave
			exit_margin = maxf(exit_margin, ground_wave.width * 0.5)
		var beyond_arena: bool = h.kind != "rock" and absf(visual.position.x - arena_center) > arena_half_width + exit_margin
		if h.life <= 0 or (h.kind != "mighty_wave" and visual.position.y > floor_y) or beyond_arena:
			visual.queue_free()
			hazards.remove_at(i)

