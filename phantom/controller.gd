extends Node2D

signal defeated
@export var hit_damage := 150
@export var pin_speed := 2350.0
@export var retrieval_speed := 2050.0
@export var idle_pause := 0.32
@export var leap_height := 510.0
const STAB_DASH_SPEED := 1530.0
const JUMP_RISE_TIME := 0.24
const MIN_WARNING_HEIGHT := 1200.0
const STANDING_FOOT_OFFSET := 48.0
const BLAST_DURATION := 0.36
const DIVE_SPEED := 4550.0
const PHASE_ONE_WARNING := 1.45
const PHASE_TWO_WARNING := 1.02
const PHASE_TWO_DIVE_WIDTH := 0.725
const DIVE_LEAP_SPEED := 4200.0
const PHASE_TWO_LEAP_SPEED := 5800.0
const VOICE_GAP := 0.12
const PHASE_TWO_MAX_DIVES := 5
const DIVE_REBOUND_TIME := 0.10
const DIVE_SERIES_COOLDOWN := 4.0
const NON_DIVE_MOVES_BETWEEN_SERIES := 2
const VOICE_PLAYERS := {
	"attack": [&"attack", &"attack2", &"attack3", &"attack4", &"attack5"],
	"throw": [&"pinthrow", &"pinthrow2"],
	"dive": [&"dive", &"dive2", &"dive3", &"dive4", &"dive5"],
	"jump": [&"jump", &"jump2"],
	"vanish": [&"dissapear", &"dissapear2"],
	"parry": [&"parry"],
	"stun": [&"stun", &"stun2", &"stunned"],
	"mock": [&"mock", &"mock2", &"mock3", &"mock4"],
	"roar": [&"roarphase2"],
}
const BLAST_FIRST_FRAME := 3
const BLAST_WIDEST_FRAME := 5
const DOWNED_DURATION := 3.0
const KNOCKDOWN_LAND_TIME := 0.49
const KNOCKDOWN_SPEED := 620.0
const KNOCKDOWN_DRAG := 1320.0
const KNOCKDOWN_LIFT := 68.0
const FINALE_FOG_PAIR_COUNT := 4
const FINALE_FIRST_PAIR_DELAY := 1.0
const FINALE_PAIR_INTERVAL := 0.75
const FINALE_FOG_HOLD := 2.55
const FINALE_FOG_FADE := 0.60
const FINALE_ORGAN_LOOK_TIME := 1.4
const FINALE_ORGAN_COVER_TIME := 1.0
const MIST_START_HEALTH_RATIO := 0.60
const PHASE_TWO_HEALTH_RATIO := 0.40
const PHASE_MIST_BLEND_TIME := 0.65
const ORGAN_LISTEN_TIME := 0.72
const ORGAN_APPROACH_DISTANCE := 335.0
const ORGAN_STRIKE_TEXTURE := "organ_final_note0004.png"
const INTRO_JET_WIDTH := 460.0
const INTRO_JET_EDGE_PADDING := 60.0
const TELEPORT_MIST_LIFETIME := 0.68
const TELEPORT_EXHAUST_SCALE := 0.90
const TELEPORT_EXHAUST_CORE_OPACITY := 1.0
const OrganPipeCues := preload("res://phantom/organ_pipe_cues.gd")
const PipeExhaust := preload("res://phantom/pipe_exhaust.gd")
const IdleThemeCues := preload("res://phantom/idle_themes/idle_theme_cues.gd")
const IDLE_THEMES: Array[AudioStream] = [
	preload("res://phantom/idle_themes/the_mist.mp3"),
	preload("res://phantom/idle_themes/phantom_of_the_opera_overture.mp3"),
]
const MAX_PIPES_PER_CUE := 6
const HIGHEST_PIPE_REGISTER := 3
const LAST_HALFPIPE_SLOT := 33
const LAST_BASS_PIPE_SLOT := 10
const RAPID_ORGAN_RUN_START := 12.0
const RAPID_ORGAN_RUN_END := 17.0
const ORGAN_REGISTER_WIDTH := [366.0, 278.0, 204.0, 130.0]
const ORGAN_PERFORMANCE_TIME := 10.0
const ORGAN_TRANSFER_SPEED := 1.85
const ORGAN_LANE_PATTERNS := [[-2, 0, 2], [-1, 1]]
const ORGAN_WARNING_LEAD := 1.02
const ORGAN_WAVE_SPACING := 0.72
const ORGAN_ACCENT_WINDOW := 0.40
const ORGAN_EXHAUST_RISE := 0.11
const ORGAN_EXHAUST_HIT_TIME := 0.32
const ORGAN_EXHAUST_COOLDOWN := 10.0

class ExhaustWave:
	var cue: float
	var lanes: Array
	var vents: Array[Area2D] = []
	var width: float
	var warning_lead := ORGAN_WARNING_LEAD
	var fired := false
	var hit := false

	func _init(note_time: float, pattern: Array, hazard_width: float) -> void:
		cue = note_time
		lanes = pattern
		width = hazard_width

const ROAR_WAVE_SHADER := preload("res://phantom/roar_wave.gdshader")
const SOFT_DUST := preload("res://phantom/mist/dust_mist_texture_fg.png")
const MIST_SHADER := preload("res://phantom/mist_drift.gdshader")
const BLAST_DAMAGE_FRACTION := 0.7
var blast_time := 0.0
var blast_origin := Vector2.ZERO
var dive_target := Vector2.ZERO
var dive_warning := Node2D.new()
var blast_hit := false
@export var health := 1800
@export var arena_center := 0.0
@export var arena_half_width := 780.0
@onready var pose: AnimatedSprite2D = $Visual/Pose
@onready var strike: Area2D = $Strike
@onready var strike_rest_y := strike.position.y
@onready var pin: Area2D = $Pin
@onready var boss_music := get_parent().get_node_or_null("BossMusic") as AudioStreamPlayer
@onready var exhaust_roof := get_parent().get_node_or_null("OrganExhaustRoof") as Marker2D
@onready var idle_organ := get_parent().get_node_or_null("IdleOrgan") as AudioStreamPlayer
@onready var boss_music_level := boss_music.volume_db if boss_music else 0.0
@onready var blast: AnimatedSprite2D = $Blast
@onready var impact: Area2D = $Blast/Impact
@onready var impact_base_scale := impact.scale
@onready var blast_base_height_scale := blast.scale.y
@onready var impact_shape: RectangleShape2D = $Blast/Impact/CollisionShape2D.shape
var player: Node2D
var floor_y: float
var floor_contact_y: float
@onready var combat_scale := scale.x
var organ_position: Vector2
var fog_transfer: Tween
var opening_organ_fog: Sprite2D
var opening_organ_fog_age := 0.0
var finale_fog_columns: Array[Sprite2D] = []
var finale_fog_pair := 0
var organ_performance_used := false
var skip_opening_organ_performance := false
var organ_exhaust_cooldown := 0.0
var organ_last_song_time := -1.0
var last_track_position := 0.0
var music_loop_offset := 0.0
var pipe_clock := -1.0
var organ_recital := false
var active_idle_theme := 0
var next_idle_theme := 0
var bass_pipes: Array[Marker2D] = []
var treble_pipes: Array[Marker2D] = []
var halfpipes: Array[Marker2D] = []
var pipe_exhausts: Dictionary[Marker2D, PipeExhaust] = {}
var bass_pipe_cursor := 0
var treble_banks: Array[Array] = [[], []]
var treble_cursors := Vector2i.ZERO
var preferred_pipe_bank := 0
var pipe_clock_is_idle := false
var organ_waves: Array[ExhaustWave] = []
var facing := -1
var action := ""
var elapsed := 0.0
var struck := false
var pin_active := false
var pin_hit := false
var pin_velocity := Vector2.ZERO
var previous_move := ""
var warning_duration := PHASE_ONE_WARNING
var phase_mist_progress := 0.0
var debug_full_phase_mist := false
var phase_two := false
var roar_pending := false
var roar_hold_until := 0.0
var voice_quiet_remaining := 0.0
var move_voice_used := false
var active_voice: AudioStreamPlayer
var last_voice_stream: AudioStream
var mock_cooldown := 0.0
var dives_remaining := 0
var dive_series_cooldown := 0.0
var non_dive_moves_required := 0
var plume_index := 0
var plumes: Array[Sprite2D] = []
var plume_tweens: Array[Tween] = []
var throw_jump_height := 265.0
var air_throw_target := Vector2.ZERO
var downed_until := 0.0
var knockdown_start_y := 0.0
var knockdown_speed := 0.0
var hurt_flash: Tween
var vanish_next_dive := false
var vanish_for_dive := false
@onready var dive_mist := get_parent().get_node_or_null("DiveMist") as Sprite2D
@onready var max_health := health
@onready var dive_threshold := floori(max_health * MIST_START_HEALTH_RATIO)
@onready var phase_threshold := floori(max_health * PHASE_TWO_HEALTH_RATIO)

func _ready() -> void:
	organ_position = position
	var combat_floor := get_parent().get_node_or_null("PhantomCombatFloor") as Marker2D
	var unscaled_floor := combat_floor.position.y if combat_floor else position.y
	floor_contact_y = unscaled_floor + STANDING_FOOT_OFFSET
	floor_y = floor_contact_y - STANDING_FOOT_OFFSET * combat_scale
	pin.scale *= combat_scale
	impact.scale *= combat_scale
	dive_warning.name = "DiveWarning"
	dive_warning.z_as_relative = false
	dive_warning.z_index = 6
	add_child(dive_warning)
	dive_warning.draw.connect(draw_dive_warning)
	blast.scale *= combat_scale
	$Burst.scale *= combat_scale
	pose.frame_changed.connect(on_pose_frame_changed)
	$Pin/Art.sprite_frames = pose.sprite_frames
	$Burst.animation_finished.connect($Burst.hide)
	pin.hide()
	if dive_mist:
		plumes.append(dive_mist)
		var second := dive_mist.duplicate() as Sprite2D
		dive_mist.add_sibling.call_deferred(second)
		plumes.append(second)
		plume_tweens.resize(plumes.size())
	load_organ_pipes()
	if idle_organ:
		idle_organ.finished.connect(on_idle_theme_finished)
	begin("Organ Playing")

func load_organ_pipes() -> void:
	var spawners := get_parent().get_node_or_null("Exhaustspawners")
	if not spawners:
		return
	for node in spawners.get_children():
		var marker := node as Marker2D
		if not marker:
			continue
		var pipe_name := String(marker.name).to_lower()
		if pipe_name.begins_with("pedal16ftpipe") or pipe_name.begins_with("bigpipe"):
			bass_pipes.append(marker)
		elif pipe_name.begins_with("octave4ftpipe") or pipe_name.begins_with("halfpipe"):
			halfpipes.append(marker)
		elif pipe_name.begins_with("principal8ftpipe") or pipe_name.begins_with("smallpipe"):
			treble_pipes.append(marker)
			var bank := 0 if marker.position.x < 0.0 else 1
			treble_banks[bank].append(marker)
	# Lead with the highest-mounted big pipe for the deepest part of the bass register.
	bass_pipes.sort_custom(func(a: Marker2D, b: Marker2D) -> bool: return a.position.y < b.position.y)
	# Normal pipes are ordered from the center out. The halfpipes use their mounted heights.
	treble_pipes.sort_custom(func(a: Marker2D, b: Marker2D) -> bool: return absf(a.position.x) < absf(b.position.x))
	halfpipes.sort_custom(func(a: Marker2D, b: Marker2D) -> bool:
		if a.position.y == b.position.y:
			return a.position.x < b.position.x
		return a.position.y > b.position.y)

func begin(next: String) -> void:
	if next == "Organ Playing":
		play_organ_music()
	elif action == "Organ Playing" and idle_organ:
		idle_organ.stop()
	if action in ["Organ Exhaust", "Organ Vent"] and next != action:
		clear_organ_exhaust()
	if next not in ["Organ Hit", "Organ Exhaust", "Organ Exhaust Exit"]:
		stop_opening_organ_fog()
	if action == "Rage Roar" and next != "Rage Roar":
		roar_hold_until = 0.0
		var wave := get_node_or_null("RoarPressureWave")
		if wave:
			wave.queue_free()
	if next in ["Tele Out", "Tele In"]:
		release_teleport_mist(vanish_for_dive)
	if next == "Dragoon Dive":
		vanish_for_dive = false
	if next == "Air Throw Dash":
		aim_airborne(global_position.direction_to(pin.global_position))
	elif next not in ["Air Throw Antic", "Air Throw", "Air Throw Pull"]:
		pose.rotation = 0.0
		strike.rotation = 0.0
		strike.position = Vector2(facing * 74.0, strike_rest_y)
	if next in ["Throw Dash", "Air Throw Dash", "Dragoon Up", "Final Leap"]:
		$Burst.global_position = global_position
		$Burst.flip_h = facing < 0
		$Burst.rotation = pose.rotation
		$Burst.show()
		$Burst.play("Dash Effect")
		$Burst.set_frame_and_progress(0, 0)
	if action in ["Dragoon Down", "Dragoon Dive"]:
		dive_warning.queue_redraw()
	action = next
	elapsed = 0
	struck = false
	pose.speed_scale = 1.0
	var animation := next
	if next in ["Organ Exhaust", "Organ Exhaust Exit"]:
		animation = "Organ Playing"
	elif next in ["Organ Vent", "Organ Return", "Organ Exhaust Transfer"]:
		animation = "Idle"
	elif next == "Final Downed":
		animation = "Downed"
	elif next in ["Final Leap", "Final Hold"]:
		animation = "Dragoon Up"
	elif next in ["Final Rest", "Final Fog", "Final Look", "Final Organ Cover"]:
		animation = "Finale Idle"
	pose.play(animation)
	pose.set_frame_and_progress(0, 0)
	match next:
		"Stab 1":
			try_move_voice("attack", 0.92)
		"Throw", "Air Throw":
			try_move_voice("throw", 0.95)
		"Dragoon Dive":
			try_move_voice("dive", 0.92)
		"Jump":
			try_move_voice("jump", 0.22)
		"Tele Out":
			try_move_voice("vanish", 0.15)
		"Parry Hit":
			play_voice("parry")
		"Downed", "Final Downed":
			play_voice("stun")

func try_move_voice(category: String, chance: float) -> void:
	if not move_voice_used and randf() < chance:
		move_voice_used = play_voice(category)

func on_voice_finished() -> void:
	voice_quiet_remaining = VOICE_GAP

func play_voice(category: String, priority := false) -> bool:
	if not priority and ((active_voice and active_voice.playing) or voice_quiet_remaining > 0.0):
		return false
	var candidates: Array[AudioStreamPlayer] = []
	var streams: Array[AudioStream] = []
	for node_name: StringName in VOICE_PLAYERS.get(category, []):
		var candidate := get_node_or_null(NodePath(node_name)) as AudioStreamPlayer
		if candidate and candidate.stream and not streams.has(candidate.stream):
			candidates.append(candidate)
			streams.append(candidate.stream)
	if candidates.is_empty():
		return false
	if candidates.size() > 1 and streams.has(last_voice_stream):
		candidates.remove_at(streams.find(last_voice_stream))
	start_voice(candidates.pick_random())
	return true

func start_voice(selected: AudioStreamPlayer) -> void:
	if active_voice and active_voice.playing:
		active_voice.stop()
	active_voice = selected
	last_voice_stream = selected.stream
	if not selected.finished.is_connected(on_voice_finished):
		selected.finished.connect(on_voice_finished)
	selected.play()
	if boss_music and boss_music.playing:
		boss_music.volume_db = minf(boss_music.volume_db, boss_music_level - 8.0)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_4, KEY_KP_4] and (health > 0 or action == "Organ Playing"):
		toggle_organ_recital()
		get_viewport().set_input_as_handled()
		return
	if health <= 0 or organ_recital:
		return
	if event.keycode in [KEY_3, KEY_KP_3]:
		return_to_organ()
		get_viewport().set_input_as_handled()
	elif event.keycode in [KEY_2, KEY_KP_2] and not phase_two:
		if action == "Organ Playing":
			skip_opening_organ_performance = true
			start_organ_hit()
		debug_full_phase_mist = true
		enter_phase_two()
		get_viewport().set_input_as_handled()

func toggle_organ_recital() -> void:
	organ_recital = not organ_recital
	if action == "Organ Playing":
		elapsed = 0.0
		play_organ_music()
	elif organ_recital:
		if boss_music:
			boss_music.stop()
		return_to_organ()

func play_organ_music() -> void:
	if organ_recital:
		if idle_organ:
			idle_organ.stop()
		start_battle_theme()
		return
	if boss_music:
		boss_music.stop()
	if idle_organ and not idle_organ.playing:
		play_next_idle_theme()

func return_to_organ() -> void:
	if action in ["Organ Playing", "Organ Return"]:
		return
	clear_active_attacks()
	if dives_remaining > 0:
		finish_dive_series()
	skip_opening_organ_performance = false
	begin("Organ Return")
	play_fog_transfer(move_to_organ, reveal_organ_playing, ORGAN_TRANSFER_SPEED)

func clear_active_attacks() -> void:
	pin_active = false
	pin.hide()
	blast_time = 0.0
	blast.hide()
	$Burst.hide()
	vanish_for_dive = false

func start_finale(origin: Vector2) -> void:
	health = 0
	dives_remaining = 0
	roar_pending = false
	if fog_transfer and fog_transfer.is_running():
		fog_transfer.kill()
	pose.modulate.a = 1.0
	start_knockdown(origin, true)
	if boss_music and boss_music.playing:
		var music_fade := create_tween()
		music_fade.tween_property(boss_music, "volume_db", -45.0, 1.05)
		music_fade.tween_callback(boss_music.stop)

func start_finale_fog() -> void:
	# She moves to the organ while the columns obscure the arena.
	pose.hide()
	move_to_organ()
	begin("Final Fog")
	finale_fog_pair = 0
	spawn_finale_fog(0)

func spawn_finale_fog(lane: int) -> void:
	var chamber := get_parent() as Node2D
	var lane_step := arena_half_width * 0.23
	var x := organ_position.x + lane * lane_step
	var ground := chamber.to_global(Vector2(x, floor_contact_y))
	var column := start_teleport_exhaust(ground, false, 1.0, finale_fog_clear_time() + FINALE_FOG_FADE)
	column.name = "FinaleExhaust"
	finale_fog_columns.append(column)

func finale_fog_clear_time() -> float:
	return FINALE_FIRST_PAIR_DELAY + (FINALE_FOG_PAIR_COUNT - 1) * FINALE_PAIR_INTERVAL + FINALE_FOG_HOLD

func update_finale_fog() -> void:
	var pair_time := FINALE_FIRST_PAIR_DELAY + float(finale_fog_pair) * FINALE_PAIR_INTERVAL
	if finale_fog_pair < FINALE_FOG_PAIR_COUNT and elapsed >= pair_time:
		finale_fog_pair += 1
		spawn_finale_fog(-finale_fog_pair)
		spawn_finale_fog(finale_fog_pair)
	var clear_time := finale_fog_clear_time()
	if elapsed >= clear_time:
		if not pose.visible:
			face_player()
			pose.show()
		var fade := smoothstep(clear_time, clear_time + FINALE_FOG_FADE, elapsed)
		for column in finale_fog_columns:
			var fog := column.material as ShaderMaterial
			fog.set_shader_parameter("jet_settle", fade)
			column.modulate.a = 1.0 - fade
	if not finale_fog_columns.is_empty() and elapsed >= clear_time + FINALE_FOG_FADE:
		for column in finale_fog_columns:
			column.queue_free()
		finale_fog_columns.clear()
	if elapsed >= clear_time + FINALE_FOG_FADE:
		begin("Final Look")

func end_fight_at_organ() -> void:
	reveal_organ_playing()
	defeated.emit()

func reveal_organ_playing() -> void:
	begin("Organ Playing")
	pose.show()

func start_organ_hit() -> void:
	begin("Organ Hit")
	pose.show()

func on_pose_frame_changed() -> void:
	if action != "Organ Hit" or pose.animation != &"Organ Hit":
		return
	var texture := pose.sprite_frames.get_frame_texture(pose.animation, pose.frame)
	if texture.resource_path.get_file() != ORGAN_STRIKE_TEXTURE:
		return
	if not organ_performance_used and not skip_opening_organ_performance:
		start_opening_organ_fog()
	start_battle_theme()

func start_battle_theme() -> void:
	if boss_music and not boss_music.playing:
		boss_music.volume_db = boss_music_level
		last_track_position = 0.0
		music_loop_offset = 0.0
		pipe_clock = -1.0
		boss_music.play()

func start_opening_organ_fog() -> void:
	if is_instance_valid(opening_organ_fog):
		return
	var arena := get_parent() as Node2D
	var ground := arena.to_global(Vector2(organ_position.x, floor_contact_y))
	opening_organ_fog = create_fog_column(ground, INTRO_JET_WIDTH + 2.0 * INTRO_JET_EDGE_PADDING, true)
	opening_organ_fog.name = "OpeningOrganExhaust"
	opening_organ_fog.z_as_relative = false
	opening_organ_fog.z_index = -1
	opening_organ_fog_age = 0.0
	set_opening_organ_view(true)
	(opening_organ_fog.material as ShaderMaterial).set_shader_parameter("jet_core_opacity", TELEPORT_EXHAUST_CORE_OPACITY)

func update_opening_organ_fog(delta: float) -> void:
	if not is_instance_valid(opening_organ_fog):
		return
	opening_organ_fog_age += delta
	var fog := opening_organ_fog.material as ShaderMaterial
	var fill := 1.14 * minf(opening_organ_fog_age / 0.32, 1.0)
	fog.set_shader_parameter("jet_fill", fill)
	fog.set_shader_parameter("jet_scroll", opening_organ_fog_age * 4.3)
	opening_organ_fog.modulate.a = smoothstep(0.0, 0.12, opening_organ_fog_age)
	var height := opening_organ_fog.scale.y * 225.0
	var ground := opening_organ_fog.global_position + Vector2(0.0, height * 0.5)
	push_arena_mist(ground, INTRO_JET_WIDTH, height, true, fill, 0.52)

func stop_opening_organ_fog() -> void:
	if not is_instance_valid(opening_organ_fog):
		return
	var column := opening_organ_fog
	opening_organ_fog = null
	set_opening_organ_view(false)
	var fog := column.material as ShaderMaterial
	var scroll_start := opening_organ_fog_age * 4.3
	var recede := func(progress: float) -> void:
		fog.set_shader_parameter("jet_scroll", scroll_start + progress * 1.5)
		fog.set_shader_parameter("jet_settle", progress)
	var fade := column.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fade.tween_method(recede, 0.0, 1.0, 0.42)
	fade.parallel().tween_property(column, "modulate:a", 0.0, 0.42)
	fade.tween_callback(column.queue_free)

func set_opening_organ_view(active: bool) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera and camera.has_method("set_organ_overview"):
		camera.call("set_organ_overview", active)

func start_encounter() -> void:
	action = "Organ Mist"
	play_fog_transfer(move_intro_destination, reveal_from_intro_mist)

func play_fog_transfer(relocate: Callable, reveal: Callable, time_scale := 1.0) -> void:
	if fog_transfer and fog_transfer.is_running():
		fog_transfer.kill()
	if not is_instance_valid(opening_organ_fog):
		animate_fog_column(false, time_scale)
	fog_transfer = create_tween().set_speed_scale(time_scale)
	fog_transfer.tween_callback(release_teleport_mist.bind(true, TELEPORT_EXHAUST_SCALE)).set_delay(0.08)
	fog_transfer.tween_property(pose, "modulate:a", 0.0, 0.28)
	fog_transfer.tween_callback(hide_for_fog_transfer)
	fog_transfer.tween_callback(arrive_in_fog.bind(relocate, time_scale)).set_delay(0.59)
	fog_transfer.tween_callback(release_teleport_mist.bind(true, TELEPORT_EXHAUST_SCALE)).set_delay(0.57)
	fog_transfer.tween_callback(reveal).set_delay(0.25)
	fog_transfer.tween_property(pose, "modulate:a", 1.0, 0.36).set_trans(Tween.TRANS_SINE)

func arrive_in_fog(relocate: Callable, time_scale: float) -> void:
	relocate.call()
	animate_fog_column(true, time_scale)

func create_fog_column(ground: Vector2, padded_width: float, descending: bool, fixed_height := 0.0) -> Sprite2D:
	var column := Sprite2D.new()
	column.name = "ArrivalMistColumn" if descending else "OrganMistColumn"
	column.texture = SOFT_DUST
	column.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	column.region_enabled = true
	column.region_rect = Rect2(0, 0, 740, 225)
	column.top_level = true
	column.z_index = 3
	column.modulate.a = 0.0
	var view_top := get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO
	var height := fixed_height if fixed_height > 0.0 else maxf(MIN_WARNING_HEIGHT, ground.y - view_top.y + 96.0)
	column.scale = Vector2(padded_width / 740.0, height / 225.0)
	var fog := ShaderMaterial.new()
	fog.shader = MIST_SHADER
	fog.set_shader_parameter("intro_column", true)
	fog.set_shader_parameter("jet_descending", descending)
	column.material = fog
	add_child(column, true)
	column.global_position = ground - Vector2(0.0, height * 0.5)
	return column

func animate_fog_column(descending: bool, time_scale: float) -> void:
	var floor_origin := Vector2(global_position.x, global_position.y + floor_contact_y - position.y)
	start_teleport_exhaust(floor_origin, descending, time_scale)

func start_teleport_exhaust(floor_origin: Vector2, descending: bool, time_scale: float, sustain := 0.0) -> Sprite2D:
	var column := create_fog_column(floor_origin, (INTRO_JET_WIDTH + 2.0 * INTRO_JET_EDGE_PADDING) * TELEPORT_EXHAUST_SCALE, descending)
	var fog := column.material as ShaderMaterial
	fog.set_shader_parameter("jet_core_opacity", TELEPORT_EXHAUST_CORE_OPACITY)

	var set_fill := func(value: float) -> void: fog.set_shader_parameter("jet_fill", value)
	var set_scroll := func(value: float) -> void: fog.set_shader_parameter("jet_scroll", value)
	var drive_air := func(progress: float) -> void:
		var height := column.scale.y * 225.0
		var fill := float(fog.get_shader_parameter("jet_fill"))
		push_arena_mist(floor_origin, INTRO_JET_WIDTH * TELEPORT_EXHAUST_SCALE, height, descending, fill,
			1.0 - smoothstep(0.70, 1.0, progress))
	var fill_time := 0.59 if descending else 0.36
	var hold_time := 0.93 if descending else 0.68
	var fade_time := 1.25 if descending else 1.16
	var sequence := column.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_speed_scale(time_scale)
	sequence.tween_method(set_fill, 0.0, 1.14, fill_time)
	sequence.parallel().tween_property(column, "modulate:a", 1.0, 0.13)
	sequence.parallel().tween_method(set_scroll, 0.0, 2.8, hold_time)
	sequence.parallel().tween_method(drive_air, 0.0, 1.0, hold_time)
	sequence.parallel().tween_callback(release_floor_steam.bind(floor_origin, descending, time_scale, TELEPORT_EXHAUST_SCALE)).set_delay(fill_time - 0.04 if descending else 0.20)
	if sustain > 0.0:
		sequence.tween_method(set_scroll, 2.8, 2.8 + sustain * 4.1, sustain)
		return column
	var set_settle := func(value: float) -> void: fog.set_shader_parameter("jet_settle", value)
	sequence.tween_method(set_settle, 0.0, 1.0, fade_time)
	sequence.parallel().tween_property(column, "modulate:a", 0.0, fade_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sequence.parallel().tween_method(set_scroll, 2.8, 6.2, fade_time)
	sequence.tween_callback(column.queue_free)
	return column

func push_arena_mist(ground: Vector2, width: float, height: float, descending: bool, fill: float, strength: float) -> void:
	var arena := get_parent()
	if arena.has_method("push_mist_jet"):
		arena.call("push_mist_jet", ground, width, height, descending, fill, strength, get_physics_process_delta_time())

func release_floor_steam(origin: Vector2, arrival: bool, time_scale: float, effect_scale: float) -> void:
	var fog := ShaderMaterial.new()
	fog.shader = MIST_SHADER
	fog.set_shader_parameter("local_plume", true)
	fog.set_shader_parameter("plume_grey_scale", 0.94 if arrival else 1.18)
	for side: int in [-1, 1]:
		for i in 4:
			var cloud := Sprite2D.new()
			cloud.name = "ArrivalFloorSteam" if arrival else "DepartureFloorSteam"
			cloud.texture = SOFT_DUST
			cloud.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			cloud.region_enabled = true
			cloud.region_rect = Rect2(0, (i + side + 1) * 179, 740, 225)
			cloud.top_level = true
			cloud.z_index = 1
			cloud.material = fog
			cloud.modulate.a = 0.0
			cloud.scale = Vector2(0.24, 0.57) * effect_scale
			add_child(cloud, true)
			var start := origin + Vector2(side * (20.0 + i * 11.0), -26.0)
			cloud.global_position = start
			var spread := side * (96.0 + i * 46.0)
			var lift := 46.0 + i * 13.0 if arrival else 18.0 + i * 7.0
			var lifespan := 1.40 + i * 0.11
			var animate_cloud := func(progress: float) -> void:
				var drift := spread * (1.0 - pow(1.0 - progress, 2.4))
				var curl := -lift * sin(progress * PI) - 14.0 * progress
				cloud.global_position = start + Vector2(drift, curl)
				cloud.scale = Vector2(0.24, 0.57).lerp(Vector2(0.59, 0.40), progress) * effect_scale
				cloud.modulate.a = smoothstep(0.0, 0.09, progress) * (1.0 - smoothstep(0.26, 1.0, progress)) * 0.76
			var life := cloud.create_tween().set_speed_scale(time_scale)
			life.tween_method(animate_cloud, 0.0, 1.0, lifespan).set_delay(i * 0.047)
			life.tween_callback(cloud.queue_free)

func hide_for_fog_transfer() -> void:
	if action == "Attack Mist Transfer":
		release_teleport_mist()
		try_move_voice("vanish", 0.15)
	pose.hide()

func move_intro_destination() -> void:
	var far_side := 1.0 if not is_instance_valid(player) or player.position.x < arena_center else -1.0
	position = Vector2(arena_center + far_side * arena_half_width * 0.80, floor_y)

func reveal_from_intro_mist() -> void:
	if is_instance_valid(player):
		face_player()
	begin("Idle")
	pose.show()

func enter_phase_two() -> void:
	phase_two = true
	roar_pending = true
	dives_remaining = PHASE_TWO_MAX_DIVES

func release_roar() -> void:
	var duration := 1.65
	if play_voice("roar", true):
		duration = active_voice.stream.get_length()
	roar_hold_until = elapsed + duration
	var camera := get_viewport().get_camera_2d()
	if camera and camera.has_method("shake"):
		camera.call("shake", duration, 15.0)

	var wave := ColorRect.new()
	wave.name = "RoarPressureWave"
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.size = Vector2(4480.0, 4480.0) * combat_scale
	wave.top_level = true
	wave.z_index = 3
	var wave_material := ShaderMaterial.new()
	wave_material.shader = ROAR_WAVE_SHADER
	wave_material.set_shader_parameter("duration", duration)
	wave.material = wave_material
	add_child(wave)
	wave.global_position = global_position - wave.size * 0.5 + Vector2(0.0, -22.0 * combat_scale)
	var animate_wave := func(value: float) -> void: wave_material.set_shader_parameter("age", value)
	var tween := wave.create_tween()
	tween.tween_method(animate_wave, 0.0, duration, duration)
	tween.tween_callback(wave.queue_free)

func release_teleport_mist(cover := false, size_override := 0.0) -> void:
	var puff_size := size_override if size_override > 0.0 else combat_scale
	var mist_material := ShaderMaterial.new()
	mist_material.shader = MIST_SHADER
	mist_material.set_shader_parameter("local_plume", true)
	var origin := global_position - Vector2(0.0, 8.0)
	for i in 3:
		var puff := Sprite2D.new()
		puff.name = "TeleportPuff"
		puff.texture = SOFT_DUST
		puff.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		puff.region_enabled = true
		puff.region_rect = Rect2(0, i * 140, 740, 225)
		puff.top_level = true
		puff.z_index = 5 if cover else 1
		puff.scale = (Vector2(0.20, 0.76) if i == 0 else Vector2(0.13, 0.53)) * puff_size
		puff.modulate.a = 1.0 if cover else (0.86 if i == 0 else 0.67)
		puff.material = mist_material
		add_child(puff, true)
		puff.global_position = origin
		var drift := Vector2(0.0, -29.0) if i == 0 else Vector2((-103.0 if i == 1 else 94.0), -16.0 - i * 8.0)
		var tween := puff.create_tween().set_parallel()
		tween.tween_property(puff, "global_position", origin + drift, TELEPORT_MIST_LIFETIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "scale", puff.scale * 2.06, TELEPORT_MIST_LIFETIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "modulate:a", 0.0, TELEPORT_MIST_LIFETIME - 0.08).set_delay(0.08)
		tween.chain().tween_callback(puff.queue_free)

func face_player() -> void:
	facing = 1 if player.global_position.x > global_position.x else -1
	pose.flip_h = facing > 0
	strike.position.x = facing * 74

func aim_airborne(direction: Vector2) -> void:
	if direction.is_zero_approx():
		return
	if absf(direction.x) > 0.001:
		facing = 1 if direction.x > 0.0 else -1
	pose.flip_h = facing > 0
	var tilt := (direction * facing).angle()
	pose.rotation = tilt
	strike.rotation = tilt
	strike.position.x = direction.x * 74.0
	strike.position.y = direction.y * 74.0 + strike_rest_y

func choose_move(song_time: float) -> void:
	move_voice_used = false
	face_player()
	if phase_two:
		if dives_remaining > 0:
			start_phase_dive(false)
			return
		if dive_series_cooldown <= 0.0 and non_dive_moves_required == 0 and randf() < 0.55:
			dives_remaining = randi_range(2, PHASE_TWO_MAX_DIVES)
			start_phase_dive(false)
			return
		non_dive_moves_required = maxi(0, non_dive_moves_required - 1)
		if try_organ_exhaust(song_time):
			return
	if not phase_two and health > dive_threshold and previous_move != "Attack Mist Transfer" and randf() < 0.48:
		previous_move = "Attack Mist Transfer"
		start_fog_attack()
		return
	var options := ["Throw Antic", "Jump Antic", "Tele Out"]
	if absf(player.global_position.x - global_position.x) < 320:
		options = ["Stab Antic", "Parry Antic", "Evade Antic"]
	if not phase_two and health <= dive_threshold:
		options.append("Dragoon Antic")
	options.erase(previous_move)
	previous_move = options.pick_random()
	if previous_move == "Tele Out" and randf() < 0.45:
		previous_move = "Attack Mist Transfer"
		start_fog_attack()
	else:
		begin(previous_move)

func start_phase_dive(rebound: bool) -> void:
	dives_remaining -= 1
	move_voice_used = false
	previous_move = "Dragoon Antic"
	if rebound:
		face_player()
		vanish_for_dive = false
		begin("Dragoon Up")
	else:
		begin("Dragoon Antic")

func finish_dive_series() -> void:
	dives_remaining = 0
	dive_series_cooldown = DIVE_SERIES_COOLDOWN
	non_dive_moves_required = NON_DIVE_MOVES_BETWEEN_SERIES

func music_position() -> float:
	if not is_instance_valid(boss_music) or not boss_music.playing or boss_music.stream_paused:
		return -1.0
	var track_length := boss_music.stream.get_length()
	var track_position := clampf(boss_music.get_playback_position() + AudioServer.get_time_since_last_mix()
		- AudioServer.get_output_latency(), 0.0, track_length)
	if last_track_position > track_length - 0.42 and track_position < 0.42:
		music_loop_offset += track_length
	last_track_position = track_position
	return music_loop_offset + track_position

func organ_accents_between(song_time: float, min_lead: float, max_lead: float) -> Array[Vector3]:
	var accents: Array[Vector3] = []
	if not boss_music or not boss_music.stream:
		return accents
	var length := boss_music.stream.get_length()
	if length <= 0.0:
		return accents
	var song_start := floorf(song_time / length) * length
	for cycle in 2:
		for note in OrganPipeCues.NOTES:
			var cue := song_start + cycle * length + note.x
			if cue > song_time + max_lead:
				return accents
			if cue < song_time + min_lead:
				continue
			var registers := int(note.y)
			var register := HIGHEST_PIPE_REGISTER
			var voices := 0
			for index in range(HIGHEST_PIPE_REGISTER, -1, -1):
				if registers & (1 << index):
					register = index
					voices += 1
			var emphasis := note.z + 0.06 * (voices - 1)
			if register == 0:
				emphasis += 0.10
			accents.append(Vector3(cue, register, emphasis))
	return accents

func pick_organ_accent(accents: Array[Vector3], earliest: float) -> Vector3:
	var selected := Vector3(-1.0, 0.0, 0.0)
	var first_time := -1.0
	var best_score := -INF
	for accent in accents:
		if accent.x < earliest:
			continue
		if first_time < 0.0:
			first_time = accent.x
		if accent.x > first_time + ORGAN_ACCENT_WINDOW:
			break
		var score := accent.z - 0.52 * (accent.x - first_time)
		if score > best_score:
			best_score = score
			selected = accent
	return selected

func play_next_idle_theme() -> void:
	active_idle_theme = next_idle_theme
	next_idle_theme = (next_idle_theme + 1) % IDLE_THEMES.size()
	pipe_clock = -1.0
	idle_organ.stream = IDLE_THEMES[active_idle_theme]
	idle_organ.play()

func on_idle_theme_finished() -> void:
	if action == "Organ Playing" and not organ_recital:
		play_next_idle_theme()

func update_pipe_exhaust(song_time: float, idle := false) -> void:
	if idle != pipe_clock_is_idle:
		pipe_clock = -1.0
		pipe_clock_is_idle = idle
	if song_time < 0.0:
		pipe_clock = -1.0
		return
	# Ignore mixer jitter and avoid firing a stack of notes after a seek.
	if song_time < pipe_clock - 0.16:
		pipe_clock = song_time
		return
	if song_time <= pipe_clock:
		return
	# A short frame hitch should preserve crossed cues. A longer jump is treated as a seek.
	var elapsed_audio := song_time - pipe_clock
	var cue_lookback := 0.35 if pipe_clock < 0.0 or elapsed_audio <= 0.35 else 0.12
	var from_time := maxf(maxf(0.0, pipe_clock), song_time - cue_lookback)
	play_pipe_notes(from_time, song_time, idle)
	pipe_clock = song_time

func play_pipe_notes(from_time: float, song_time: float, idle := false) -> void:
	var track := idle_organ if idle else boss_music
	var notes: Array[Vector3] = IdleThemeCues.NOTES[active_idle_theme] if idle else OrganPipeCues.NOTES
	var holds: Dictionary = IdleThemeCues.SUSTAIN[active_idle_theme] if idle else OrganPipeCues.SUSTAIN_BY_MILLISECOND
	var track_length := track.stream.get_length()
	var cycle_start := floorf(from_time / track_length) * track_length
	for cycle in 2:
		for note in notes:
			var cue_time := cycle_start + cycle * track_length + note.x
			if cue_time > song_time:
				return
			if cue_time > from_time:
				var cue_ms := roundi(note.x * 1000.0)
				var sustain: Vector4 = holds.get(cue_ms, Vector4.ZERO)
				if idle:
					var halfpipe_slot: int = IdleThemeCues.HALFPIPE_SLOTS[active_idle_theme].get(cue_ms, -1)
					fire_pipe_registers(int(note.y), note.z, sustain, halfpipe_slot)
				else:
					var rapid_run := note.x >= RAPID_ORGAN_RUN_START and note.x < RAPID_ORGAN_RUN_END
					fire_battle_pipes(OrganPipeCues.PIPE_SLOTS_BY_MILLISECOND[cue_ms], note.z, sustain, rapid_run)

func fire_battle_pipes(slots: Vector4i, strength: float, sustain: Vector4, rapid_run: bool) -> void:
	if slots.x >= 0 and not bass_pipes.is_empty():
		var index := roundi(float(slots.x) * (bass_pipes.size() - 1) / LAST_BASS_PIPE_SLOT)
		fire_bass_pipe(bass_pipes[index], strength, sustain.x)
	for register in range(1, 4):
		var slot := slots[register]
		if slot < 0:
			continue
		if register == HIGHEST_PIPE_REGISTER:
			if fire_halfpipe(slot, strength, sustain[register], rapid_run):
				continue
			slot = roundi(lerpf(26.0, 38.0, float(slot) / LAST_HALFPIPE_SLOT))
		if not treble_pipes.is_empty():
			var index := mini(slot, treble_pipes.size() - 1)
			spawn_pipe_exhaust(treble_pipes[index], register, false, strength, sustain[register], rapid_run)

func fire_halfpipe(slot: int, strength: float, sustain: float, rapid_run := false) -> bool:
	if slot < 0 or halfpipes.is_empty():
		return false
	var index := roundi(float(slot) * (halfpipes.size() - 1) / LAST_HALFPIPE_SLOT)
	spawn_pipe_exhaust(halfpipes[index], HIGHEST_PIPE_REGISTER, false, strength, sustain, rapid_run)
	return true

func fire_bass_pipe(marker: Marker2D, strength: float, sustain: float) -> void:
	spawn_pipe_exhaust(marker, 0, true, strength, sustain)
	var camera := get_viewport().get_camera_2d()
	if camera and camera.has_method("rumble_organ"):
		camera.call("rumble_organ", maxf(0.18, sustain))

func fire_pipe_registers(registers: int, strength: float, sustain: Vector4, halfpipe_slot: int) -> void:
	var used := 0
	if (registers & 1) != 0 and not bass_pipes.is_empty():
		fire_bass_pipe(bass_pipes[bass_pipe_cursor], strength, sustain.x)
		bass_pipe_cursor = (bass_pipe_cursor + 1) % bass_pipes.size()
		used += 1
	var side := preferred_pipe_bank
	preferred_pipe_bank = 1 - preferred_pipe_bank
	var sounded: Array[Vector2i] = []
	for register in range(1, 4):
		if (registers & (1 << register)) == 0:
			continue
		if register == HIGHEST_PIPE_REGISTER and fire_halfpipe(halfpipe_slot, strength, sustain[register]):
			used += 1
		elif fire_small_pipe(side, register, strength, sustain[register]):
			sounded.append(Vector2i(register, side))
			used += 1
			side = 1 - side
	if strength < 0.63:
		return
	for voice in sounded:
		if used >= MAX_PIPES_PER_CUE:
			break
		if fire_small_pipe(1 - voice.y, voice.x, strength * 0.83, sustain[voice.x]):
			used += 1

func fire_small_pipe(side: int, register: int, strength: float, sustain: float) -> bool:
	if treble_banks[side].is_empty():
		side = 1 - side
	var bank := treble_banks[side]
	if bank.is_empty():
		return false
	var marker := bank[treble_cursors[side]] as Marker2D
	treble_cursors[side] = (treble_cursors[side] + 1) % bank.size()
	spawn_pipe_exhaust(marker, register, false, strength, sustain)
	return true

func spawn_pipe_exhaust(marker: Marker2D, register: int, large: bool, strength := 0.7, note_length := 0.0,
		rapid_run := false) -> void:
	var exhaust := pipe_exhausts.get(marker) as PipeExhaust
	if exhaust and is_instance_valid(exhaust.column):
		exhaust.blow(strength, note_length, rapid_run)
		return
	var pitch := float(register) / 3.0
	var width := 156.0 if large else lerpf(21.0, 9.0, pitch)
	if rapid_run:
		width *= 1.17
	var origin := marker.global_position
	var chamber := get_parent() as Node2D
	var roof_y := exhaust_roof.global_position.y if exhaust_roof else chamber.to_global(Vector2(0.0, -830.0)).y
	var height := 252.0 if large else maxf(80.0, origin.y - roof_y)
	var column := create_fog_column(origin, width / 0.59, false, height)
	var pipe_art := chamber.get_node_or_null("Organparts")
	column.z_as_relative = false
	column.z_index = -10 if large else -9
	if halfpipes.has(marker):
		column.z_index = -7
	if pipe_art:
		column.reparent(pipe_art)
		var pipe := pipe_art.get_node_or_null(NodePath(String(marker.name))) as Sprite2D
		if pipe:
			column.z_as_relative = pipe.z_as_relative
			column.z_index = pipe.z_index - 1
	column.name = str(marker.name) + "Exhaust"
	var fog := column.material as ShaderMaterial
	fog.set_shader_parameter("jet_core_opacity", TELEPORT_EXHAUST_CORE_OPACITY)
	if not large:
		fog.set_shader_parameter("jet_roof_fade", 0.40)
	exhaust = PipeExhaust.new(column, origin, width, height, large)
	pipe_exhausts[marker] = exhaust
	exhaust.blow(strength, note_length, rapid_run)

func update_pipe_airflow(delta: float) -> void:
	for marker in pipe_exhausts.keys():
		var exhaust := pipe_exhausts[marker]
		if not is_instance_valid(exhaust.column):
			pipe_exhausts.erase(marker)
			continue
		if not exhaust.step(delta):
			exhaust.column.queue_free()
			pipe_exhausts.erase(marker)
			continue
		if exhaust.pressure > 0.05:
			push_arena_mist(exhaust.origin, exhaust.width * 1.55, exhaust.height, false, exhaust.reach,
				exhaust.ambient_strength * exhaust.pressure)

func try_organ_exhaust(song_time: float) -> bool:
	if song_time < 0.0 or organ_exhaust_cooldown > 0.0:
		return false
	if not organ_performance_used:
		return try_organ_performance(song_time)
	var earliest := song_time + ORGAN_WARNING_LEAD
	var note := pick_organ_accent(organ_accents_between(song_time, ORGAN_WARNING_LEAD, 2.3), earliest)
	if note.x < 0.0:
		return false
	var lane_step := arena_half_width * 0.43
	var target_lane := clampi(roundi((player.position.x - arena_center) / lane_step), -2, 2)
	var other_lane := -2 if target_lane > 0 else 2
	organ_waves.append(ExhaustWave.new(note.x, [target_lane, other_lane], ORGAN_REGISTER_WIDTH[int(note.y)] * 0.82))
	organ_last_song_time = song_time
	organ_exhaust_cooldown = ORGAN_EXHAUST_COOLDOWN
	previous_move = "Organ Vent"
	begin("Organ Vent")
	return true

func try_organ_performance(song_time: float) -> bool:
	if song_time < 0.0:
		return false
	previous_move = "Organ Exhaust"
	begin("Organ Exhaust Transfer")
	play_fog_transfer(move_to_organ, start_organ_hit, ORGAN_TRANSFER_SPEED)
	return true

func schedule_organ_performance(song_time: float) -> void:
	organ_performance_used = true
	organ_last_song_time = song_time
	organ_exhaust_cooldown = ORGAN_EXHAUST_COOLDOWN
	begin("Organ Exhaust")
	if song_time < 0.0:
		finish_organ_exhaust()
		return
	var lane_step := arena_half_width * 0.43
	var player_lane := roundi((player.position.x - arena_center) / lane_step)
	var starting_pattern := posmod(player_lane, ORGAN_LANE_PATTERNS.size())
	var lead := ORGAN_WARNING_LEAD + 0.04
	var accents := organ_accents_between(song_time, lead, ORGAN_PERFORMANCE_TIME - 0.64)
	var earliest := song_time + lead
	while true:
		var note := pick_organ_accent(accents, earliest)
		if note.x < 0.0:
			break
		var pattern_index := (starting_pattern + organ_waves.size()) % ORGAN_LANE_PATTERNS.size()
		var lanes: Array = ORGAN_LANE_PATTERNS[pattern_index]
		var width := minf(ORGAN_REGISTER_WIDTH[int(note.y)] * 0.86, lane_step * 1.5 / combat_scale)
		organ_waves.append(ExhaustWave.new(note.x, lanes, width))
		earliest = note.x + ORGAN_WAVE_SPACING
	if organ_waves.is_empty():
		finish_organ_exhaust()
		return
	# Show the first tell immediately, then keep every eruption on its music cue.
	organ_waves[0].warning_lead = organ_waves[0].cue - song_time
	create_organ_vents(organ_waves[0])

func move_to_organ() -> void:
	position = organ_position
	facing = -1
	pose.flip_h = true

func create_organ_vents(wave: ExhaustWave) -> void:
	var lane_step := arena_half_width * 0.43
	var width := wave.width * combat_scale
	for lane: int in wave.lanes:
		var ground := (get_parent() as Node2D).to_global(Vector2(arena_center + lane * lane_step, floor_contact_y))
		var column := create_fog_column(ground, width / 0.75, false)
		var fog := column.material as ShaderMaterial
		fog.set_shader_parameter("jet_floor_glow", 0.35)
		var vent := Area2D.new()
		vent.collision_layer = 0
		vent.collision_mask = 8
		vent.monitorable = false
		vent.top_level = true
		var hitbox := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(width, column.scale.y * 225.0)
		hitbox.shape = shape
		vent.add_child(hitbox)
		column.add_child(vent)
		vent.global_position = column.global_position
		wave.vents.append(vent)

func update_organ_exhaust(song_time: float) -> void:
	if song_time < 0.0 or song_time < organ_last_song_time - 0.1 or (action == "Organ Exhaust" and elapsed >= ORGAN_PERFORMANCE_TIME):
		finish_organ_exhaust()
		return
	organ_last_song_time = song_time
	for i in range(organ_waves.size() - 1, -1, -1):
		var wave := organ_waves[i]
		var beat_age := song_time - wave.cue
		if beat_age >= 0.64 or (not wave.fired and beat_age > ORGAN_EXHAUST_RISE):
			clear_organ_wave(wave)
			organ_waves.remove_at(i)
			continue
		if wave.vents.is_empty():
			if beat_age < -wave.warning_lead:
				continue
			if beat_age > -0.74:
				organ_waves.remove_at(i)
				continue
			create_organ_vents(wave)
		update_organ_wave(wave, beat_age)
	if organ_waves.is_empty() and action == "Organ Vent":
		finish_organ_exhaust()

func update_organ_wave(wave: ExhaustWave, beat_age: float) -> void:
	if beat_age >= 0.0 and not wave.fired:
		wave.fired = true
		for vent in wave.vents:
			var column := vent.get_parent() as Sprite2D
			var ground := column.global_position + Vector2(0.0, column.scale.y * 112.5)
			release_floor_steam(ground, false, 1.3, combat_scale)
	for vent in wave.vents:
		var column := vent.get_parent() as Sprite2D
		var fog := column.material as ShaderMaterial
		if beat_age < 0.0:
			var warning := clampf(1.0 + beat_age / wave.warning_lead, 0.0, 1.0)
			column.modulate.a = smoothstep(0.0, 0.67, warning) * 0.47
			fog.set_shader_parameter("jet_fill", lerpf(0.10, 1.14, warning))
			fog.set_shader_parameter("jet_scroll", (beat_age + wave.warning_lead) * 0.34)
		else:
			var rise := smoothstep(0.0, ORGAN_EXHAUST_RISE, beat_age)
			var settle := smoothstep(0.19, 0.64, beat_age)
			column.modulate.a = 1.0 - settle
			fog.set_shader_parameter("jet_surge", rise * 1.2)
			fog.set_shader_parameter("jet_floor_glow", lerpf(0.35, 1.0, rise))
			fog.set_shader_parameter("jet_scroll", wave.warning_lead * 0.34 + beat_age * 4.9)
			fog.set_shader_parameter("jet_settle", settle)
			var height := column.scale.y * 225.0
			var ground := column.global_position + Vector2(0.0, height * 0.5)
			push_arena_mist(ground, wave.width * combat_scale, height, false, rise, 1.0 - settle)
			if not wave.hit and beat_age >= 0.04 and beat_age < ORGAN_EXHAUST_HIT_TIME:
				wave.hit = damage(vent)

func finish_organ_exhaust() -> void:
	if action == "Organ Vent":
		begin("Idle")
		return
	begin("Organ Exhaust Exit")
	play_fog_transfer(move_intro_destination, reveal_from_intro_mist, ORGAN_TRANSFER_SPEED)

func clear_organ_exhaust() -> void:
	for wave in organ_waves:
		clear_organ_wave(wave)
	organ_waves.clear()

func clear_organ_wave(wave: ExhaustWave) -> void:
	for vent in wave.vents:
		var column := vent.get_parent() as Sprite2D
		var fade := column.create_tween()
		fade.tween_property(column, "modulate:a", 0.0, 0.24)
		fade.tween_callback(column.queue_free)

func start_fog_attack(follow_up: String = "") -> void:
	if follow_up.is_empty():
		follow_up = ["Stab Antic", "Throw Antic", "Air Throw"].pick_random()
	air_throw_target = player.global_position
	action = "Attack Mist Transfer"
	play_fog_transfer(move_attack_fog_destination.bind(follow_up), release_fog_attack.bind(follow_up), 1.75)

func move_attack_fog_destination(follow_up: String) -> void:
	var chamber := get_parent() as Node2D
	var locked_x := chamber.to_local(air_throw_target).x
	var side := 1.0 if position.x >= locked_x else -1.0
	var distance := 205.0 if follow_up == "Stab Antic" else 290.0
	var target_x := locked_x + side * distance
	if absf(target_x - arena_center) > arena_half_width - 80.0:
		target_x = locked_x - side * distance
	position.x = clampf(target_x, arena_center - arena_half_width, arena_center + arena_half_width)
	position.y = floor_y - 370.0 if follow_up == "Air Throw" else floor_y

func release_fog_attack(follow_up: String) -> void:
	if follow_up == "Air Throw":
		aim_airborne(global_position.direction_to(air_throw_target))
	else:
		face_player()
	begin(follow_up)
	pose.show()
	if follow_up == "Air Throw":
		launch_pin(true)

func take_damage(amount: int, origin := Vector2.ZERO, _tag := "") -> bool:
	if amount <= 0 or health <= 0 or action in ["Organ Playing", "Organ Hit", "Organ Return", "Organ Mist", "Organ Exhaust Transfer", "Organ Exhaust Exit", "Attack Mist Transfer", "Tele Out", "Tele In"]:
		return false
	if amount >= health:
		start_finale(origin)
		return true
	if action == "Parry Stance":
		begin("Parry Hit")
		return false
	var previous_health := health
	health -= amount
	if hurt_flash:
		hurt_flash.kill()
	pose.self_modulate = Color(2.0, 1.35, 1.35)
	hurt_flash = create_tween()
	hurt_flash.tween_property(pose, "self_modulate", Color.WHITE, 0.17)
	if not phase_two and health <= phase_threshold:
		enter_phase_two()
	var previous_quarter := floori((max_health - previous_health) * 4.0 / max_health)
	var current_quarter := floori((max_health - health) * 4.0 / max_health)
	if current_quarter > previous_quarter:
		start_knockdown(origin)
	return true

func receive_dash_parry(amount: int, from_position: Vector2) -> bool:
	if action != "Dragoon Dive" or not take_damage(amount, from_position, "dive_parry"):
		return false
	if health > 0:
		start_knockdown(from_position)
	return true

func start_knockdown(origin: Vector2, finale := false) -> void:
	if action == "Downed" and not finale:
		downed_until = elapsed + DOWNED_DURATION
		return
	downed_until = DOWNED_DURATION
	clear_active_attacks()
	if phase_two and not roar_pending and previous_move == "Dragoon Antic":
		finish_dive_series()
	knockdown_start_y = position.y
	var away := signf(global_position.x - origin.x)
	var launch_direction := away if not is_zero_approx(away) else -float(facing)
	knockdown_speed = launch_direction * KNOCKDOWN_SPEED
	pose.flip_h = launch_direction > 0.0
	pose.show()
	begin("Final Downed" if finale else "Downed")

func advance_knockdown(delta: float) -> bool:
	knockdown_speed = move_toward(knockdown_speed, 0.0, KNOCKDOWN_DRAG * delta)
	position.x += knockdown_speed * delta
	var fall := minf(elapsed / KNOCKDOWN_LAND_TIME, 1.0)
	position.y = lerpf(knockdown_start_y, floor_y, fall * fall) - KNOCKDOWN_LIFT * sin(fall * PI)
	return fall >= 1.0

func damage(area: Area2D) -> bool:
	for target in area.get_overlapping_areas():
		if target.name == &"Hurtbox" and player.is_ancestor_of(target):
			if area == $DiveStrike and player.has_method("try_parry_melee"):
				if player.call("try_parry_melee", global_position, self):
					return true
			var hit = player.call("take_damage", hit_damage, global_position, "phantom")
			if hit == true and mock_cooldown <= 0.0 and randf() < 0.30 and play_voice("mock"):
				mock_cooldown = 3.5
			return true
	return false

func launch_pin(air: bool) -> void:
	pin.global_position = to_global(Vector2(facing * 42, -12))
	var direction := Vector2(facing, 0)
	if air:
		direction = pin.global_position.direction_to(air_throw_target)
		aim_airborne(direction)
	pin_velocity = direction * pin_speed
	pin.rotation = direction.angle() + PI
	pin.show()
	$Pin/Art.play("Pin Fly")
	pin_active = true
	pin_hit = false

func on_last_frame() -> bool:
	return pose.frame == pose.sprite_frames.get_frame_count(pose.animation) - 1

func dash_stab(delta: float, speed_fraction: float) -> void:
	position.x += facing * STAB_DASH_SPEED * speed_fraction * delta

func prepare_dive() -> void:
	warning_duration = PHASE_TWO_WARNING if phase_two else PHASE_ONE_WARNING
	var arena := get_parent() as Node2D
	var target_x := clampf(arena.to_local(player.global_position).x, arena_center - arena_half_width, arena_center + arena_half_width)
	var shifted := absf(target_x - position.x) > 50.0
	if shifted and not vanish_for_dive:
		release_teleport_mist(true)
	pose.hide()
	dive_target = arena.to_global(Vector2(target_x, floor_contact_y))
	position = Vector2(target_x, floor_y - leap_height)
	if vanish_for_dive or shifted:
		release_teleport_mist(true)
	begin("Dragoon Down")

func dive_width_factor() -> float:
	return PHASE_TWO_DIVE_WIDTH if phase_two else 1.0

func draw_dive_warning() -> void:
	if action not in ["Dragoon Down", "Dragoon Dive"]:
		return
	var ground := to_local(dive_target)
	var view_top := get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO
	var height := maxf(MIN_WARNING_HEIGHT, (dive_target.y - view_top.y + 80.0) / combat_scale)
	var cue_elapsed := warning_duration + elapsed if action == "Dragoon Dive" else elapsed
	var progress := clampf(cue_elapsed / warning_duration, 0.0, 1.0)
	var strength := smoothstep(0.38, 0.86, progress)
	var cue_strength := smoothstep(0.0, 0.07, cue_elapsed)
	var width := impact_shape.size.x * dive_width_factor()
	var half_width := width * 0.5
	var top := ground - Vector2(0.0, height)
	# Feather the warning into the floor so its base does not leave a hard edge.
	var transparent := Color(1.0, 1.0, 1.0, 0.0)
	var white := Color(1.0, 1.0, 1.0, 0.058 * strength)
	var feather_start := ground - Vector2(0.0, 72.0)
	var inner_width := half_width - 18.0
	var edges := PackedFloat32Array([-half_width, -inner_width, inner_width, half_width])
	var colors := PackedColorArray([transparent, white, white, transparent])
	for i in 3:
		var left := Vector2(edges[i], 0.0)
		var right := Vector2(edges[i + 1], 0.0)
		dive_warning.draw_polygon(PackedVector2Array([
			top + left, top + right, feather_start + right, feather_start + left]),
			PackedColorArray([colors[i], colors[i + 1], colors[i + 1], colors[i]]))
		dive_warning.draw_polygon(PackedVector2Array([
			feather_start + left, feather_start + right, ground + right, ground + left]),
			PackedColorArray([colors[i], colors[i + 1], transparent, transparent]))
	for i in 32:
		var speed_factor := 0.78 + (i % 5) * 0.11
		# Integrate an accelerating speed so existing particles keep moving continuously.
		var travel := speed_factor * cue_elapsed * (30.0 + 91.0 * progress * progress)
		var rise := fposmod(i * 0.41421 * height + travel, height)
		var x := (fposmod(i * 0.61803, 1.0) * 2.0 - 1.0) * (half_width - 13.0)
		var opacity := 0.26 * strength * smoothstep(0.0, 72.0, rise)
		var streak_height := minf(rise, 12.0 + (i % 6) * 4.0)
		dive_warning.draw_rect(Rect2(ground + Vector2(x, -rise), Vector2(1.5 + i % 2, streak_height)),
			Color(1.0, 1.0, 1.0, opacity))
	var prism := PackedVector2Array([
		Vector2(0, -24), Vector2(2, -9), Vector2(5, -4), Vector2(16, 0),
		Vector2(6, 3), Vector2(3, 6), Vector2(0, 14),
		Vector2(-3, 6), Vector2(-6, 3), Vector2(-16, 0),
		Vector2(-5, -4), Vector2(-2, -9)])
	var prism_scale := lerpf(1.45, 2.80, pow(progress, 1.35))
	for i in prism.size():
		prism[i] = ground + prism[i] * prism_scale
	var center_light := Color(0.85, 0.93, 1.0, (0.28 + 0.24 * strength) * cue_strength)
	for side: float in [-1.0, 1.0]:
		var edge := ground + Vector2(side * half_width, 0.0)
		dive_warning.draw_polygon(PackedVector2Array([
			ground - Vector2(0.0, 2.0), edge, ground + Vector2(0.0, 2.0)]),
			PackedColorArray([center_light, transparent, center_light]))
		if phase_two:
			# Mark the two ends of the danger zone without enclosing the warning.
			var edge_light := Color(0.80, 0.92, 1.0, (0.44 + 0.32 * strength) * cue_strength)
			dive_warning.draw_polygon(PackedVector2Array([
				edge, edge - Vector2(side * 4.0, 39.0), edge - Vector2(side * 42.0, 0.0)]),
				PackedColorArray([edge_light, transparent, transparent]))
	dive_warning.draw_colored_polygon(prism, Color(0.92, 0.97, 1.0, (0.85 + 0.15 * strength) * cue_strength))

func blast_frame(index: int, progress: float = 0.0) -> void:
	blast.frame = index
	var texture := blast.sprite_frames.get_frame_texture("blast", index)
	blast.offset.y = -texture.get_height() * 0.5
	blast.modulate.a = 1.0 - smoothstep(0.72, 1.0, progress)

func land_dive() -> void:
	blast_origin = dive_target
	blast.global_position = blast_origin
	var impact_size := combat_scale * dive_width_factor()
	impact.scale = impact_base_scale * impact_size
	impact.global_position = blast_origin - Vector2(0.0, impact_shape.size.y * 0.5 * impact.scale.y)
	var widest := blast.sprite_frames.get_frame_texture("blast", BLAST_WIDEST_FRAME)
	blast.scale = Vector2(impact_shape.size.x / widest.get_width(), blast_base_height_scale) * impact_size
	blast_frame(BLAST_FIRST_FRAME)
	blast.show()
	blast_time = BLAST_DURATION
	blast_hit = struck
	release_impact_mist()
	var camera := get_viewport().get_camera_2d()
	if camera and camera.has_method("shake_on_impact"):
		camera.call("shake_on_impact")
	begin("Dragoon Land")

func release_impact_mist() -> void:
	if plumes.is_empty():
		return
	var cloud := plumes[plume_index]
	var previous := plume_tweens[plume_index]
	if previous:
		previous.kill()
	cloud.position = blast_origin - Vector2(0.0, 65.0)
	cloud.scale = Vector2(0.80 * dive_width_factor(), 0.84) * combat_scale
	cloud.modulate.a = 0.24
	var tween := create_tween().bind_node(self).set_parallel()
	plume_tweens[plume_index] = tween
	plume_index = (plume_index + 1) % plumes.size()
	tween.tween_property(cloud, "modulate:a", 0.67 if phase_two else 0.52, 0.12)
	tween.tween_property(cloud, "scale", Vector2(1.23 * dive_width_factor(), 2.10) * combat_scale, 0.27).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var drift := -68.0 if blast_origin.x > arena_center else 68.0
	tween.tween_property(cloud, "position:y", blast_origin.y - 217.0, 0.27).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(cloud, "position:x", blast_origin.x + drift, 1.35)
	tween.tween_property(cloud, "modulate:a", 0.0, 1.25).set_delay(0.35)

func update_phase_mist(delta: float) -> void:
	var target := 0.0
	if health > 0:
		var remaining := float(health) / float(max_health)
		target = clampf(inverse_lerp(MIST_START_HEALTH_RATIO, PHASE_TWO_HEALTH_RATIO, remaining), 0.0, 1.0)
		if debug_full_phase_mist:
			target = 1.0
	if is_equal_approx(phase_mist_progress, target):
		return
	phase_mist_progress = move_toward(phase_mist_progress, target, delta / PHASE_MIST_BLEND_TIME)
	var arena := get_parent()
	if arena.has_method("set_phase_mist"):
		arena.call("set_phase_mist", phase_mist_progress)

func _physics_process(delta: float) -> void:
	update_pipe_airflow(delta)
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Node2D
		if player == null:
			return
	elapsed += delta
	update_opening_organ_fog(delta)
	var song_time := music_position()
	if not bass_pipes.is_empty() or not treble_pipes.is_empty() or not halfpipes.is_empty():
		var idle := idle_organ != null and idle_organ.playing
		var pipe_time := song_time
		if idle:
			pipe_time = maxf(0.0, idle_organ.get_playback_position() + AudioServer.get_time_since_last_mix()
				- AudioServer.get_output_latency())
		update_pipe_exhaust(pipe_time, idle)
	voice_quiet_remaining = maxf(0.0, voice_quiet_remaining - delta)
	dive_series_cooldown = maxf(0.0, dive_series_cooldown - delta)
	organ_exhaust_cooldown = maxf(0.0, organ_exhaust_cooldown - delta)
	if boss_music and health > 0:
		var target_volume := boss_music_level - 8.0 if active_voice and active_voice.playing else boss_music_level
		boss_music.volume_db = move_toward(boss_music.volume_db, target_volume, 25.0 * delta)
	mock_cooldown = maxf(0.0, mock_cooldown - delta)
	update_phase_mist(delta)
	if blast_time > 0.0:
		blast_time = maxf(blast_time - delta, 0.0)
		var progress := 1.0 - blast_time / BLAST_DURATION
		var tail_frame := blast.sprite_frames.get_frame_count("blast") - 1
		var frame_count := tail_frame - BLAST_FIRST_FRAME + 1
		blast_frame(mini(tail_frame, BLAST_FIRST_FRAME + int(progress * frame_count)), progress)
		if action == "Dragoon Land" and not blast_hit and progress < BLAST_DAMAGE_FRACTION:
			blast_hit = damage(impact)
		if blast_time <= 0.0:
			$Blast.hide()
	if pin_active:
		pin.global_position += pin_velocity * delta
		if not pin_hit:
			pin_hit = damage(pin)
		if absf(pin.global_position.x - arena_center) > arena_half_width or pin.global_position.y > floor_y + 62:
			pin_active = false
			pin.global_position.x = clampf(pin.global_position.x, arena_center-arena_half_width, arena_center+arena_half_width)
			pin.global_position.y = minf(pin.global_position.y, floor_y)
			$Pin/Art.play("Pin Thunk")
	var done := not pose.is_playing()
	match action:
		"Organ Exhaust", "Organ Vent":
			update_organ_exhaust(song_time)
		"Organ Playing":
			if not organ_recital and health > 0 and elapsed >= ORGAN_LISTEN_TIME and absf(player.global_position.x - global_position.x) < ORGAN_APPROACH_DISTANCE:
				start_organ_hit()
		"Organ Hit":
			if done:
				if skip_opening_organ_performance:
					skip_opening_organ_performance = false
					start_encounter()
				else:
					schedule_organ_performance(song_time)
		"Recover", "Stun Recover", "Stab Recover", "Parry End", "Evade Recover", "Tele In", "Land":
			if done: begin("Idle")
		"Idle":
			if roar_pending:
				roar_pending = false
				begin("Rage Roar")
				pose.speed_scale = 0.67
			elif elapsed >= (0.20 if dives_remaining > 0 else idle_pause):
				choose_move(song_time)
		"Rage Roar":
			if pose.animation == &"Rage Roar" and done:
				pose.speed_scale = 1.0
				pose.play("Rage Roar Loop")
				pose.set_frame_and_progress(0, 0.0)
				release_roar()
			elif roar_hold_until > 0.0 and elapsed >= roar_hold_until:
				begin("Idle")
		"Stab Antic", "Stab 2", "Parry Hit":
			if not done and on_last_frame():
				dash_stab(delta, smoothstep(0.25, 0.95, pose.frame_progress))
			if done:
				var next := {"Stab Antic": "Stab 1", "Stab 2": "Stab 3", "Parry Hit": "Parry Stab"}
				begin(next[action])
		"Stab 1", "Stab 3", "Parry Stab":
			if not done:
				var speed := 1.0 if pose.frame == 0 else 1.0 - smoothstep(0.0, 0.54, pose.frame_progress)
				dash_stab(delta, speed)
			if pose.frame == 0 and not struck:
				struck = damage(strike)
			if done:
				var next := {"Stab 1": "Stab 2", "Stab 3": "Stab Recover", "Parry Stab": "Parry Stab FollowThru"}
				begin(next[action])
		"Parry Stab FollowThru":
			if not done and pose.frame == 0:
				dash_stab(delta, 1.0 - smoothstep(0.0, 0.54, pose.frame_progress))
			if done: begin("Stab Recover")
		"Parry Antic":
			if done: begin("Parry Stance")
		"Parry Stance":
			if elapsed >= 0.6: begin("Parry End")
		"Throw Antic", "Air Throw Antic":
			if done:
				var air := action == "Air Throw Antic"
				launch_pin(air)
				begin("Air Throw" if air else "Throw")
		"Throw", "Air Throw":
			if done and not pin_active: begin("Air Throw Pull" if action == "Air Throw" else "Throw Pull")
		"Throw Pull", "Air Throw Pull":
			if elapsed >= 0.10: begin("Air Throw Dash" if action == "Air Throw Pull" else "Throw Dash")
		"Throw Dash", "Air Throw Dash":
			global_position = global_position.move_toward(pin.global_position, retrieval_speed * delta)
			if not struck: struck = damage(strike)
			if global_position.distance_to(pin.global_position) < 2:
				pin.hide()
				position.y = minf(position.y, floor_y)
				begin("Jump Fall" if position.y < floor_y else "Recover")
		"Jump Antic":
			if done:
				throw_jump_height = 435.0 if randf() < 0.40 else 265.0
				begin("Jump")
		"Jump":
			position.y = floor_y - throw_jump_height * sin(minf(elapsed / JUMP_RISE_TIME, 1.0) * PI / 2.0)
			if elapsed >= JUMP_RISE_TIME:
				air_throw_target = player.global_position
				begin("Air Throw Antic")
				aim_airborne(global_position.direction_to(air_throw_target))
		"Jump Fall":
			position.y = minf(floor_y, position.y + 920 * delta)
			if position.y >= floor_y: begin("Land")
		"Dragoon Antic":
			if elapsed >= 0.10:
				vanish_for_dive = vanish_next_dive
				vanish_next_dive = not vanish_next_dive
				begin("Tele Out" if vanish_for_dive else "Dragoon Up")
		"Dragoon Land":
			if phase_two and not roar_pending and dives_remaining > 0:
				if elapsed >= DIVE_REBOUND_TIME:
					start_phase_dive(true)
			elif done:
				if phase_two and not roar_pending:
					finish_dive_series()
				begin("Idle")
		"Dragoon Up":
			var leap_speed := PHASE_TWO_LEAP_SPEED if phase_two else DIVE_LEAP_SPEED
			position.y = maxf(floor_y - leap_height, position.y - leap_speed * delta)
			if position.y <= floor_y - leap_height:
				prepare_dive()
		"Dragoon Down":
			dive_warning.queue_redraw()
			if elapsed >= warning_duration:
				pose.show()
				begin("Dragoon Dive")
				pose.modulate.a = 0.0
				create_tween().tween_property(pose, "modulate:a", 1.0, 0.055)
		"Dragoon Dive":
			dive_warning.queue_redraw()
			position.y = minf(floor_y, position.y + DIVE_SPEED * delta)
			if not struck: struck = damage($DiveStrike)
			if action == "Dragoon Dive" and position.y >= floor_y:
				land_dive()
		"Evade Antic":
			if done: begin("Evade")
		"Evade":
			position.x -= facing * 850 * delta
			if done: begin("Evade Recover")
		"Tele Out":
			if done and vanish_for_dive:
				prepare_dive()
			elif done:
				position.x = clampf(player.global_position.x + facing * 175, arena_center-arena_half_width, arena_center+arena_half_width)
				face_player()
				begin("Tele In")
		"Final Downed":
			if advance_knockdown(delta):
				face_player()
				begin("Final Rest")
		"Final Rest":
			if elapsed >= 1.0:
				begin("Final Leap")
		"Final Leap":
			position.y = maxf(floor_y - leap_height, position.y - PHASE_TWO_LEAP_SPEED * delta)
			if position.y <= floor_y - leap_height:
				begin("Final Hold")
				pose.hide()
		"Final Hold":
			if elapsed >= 1.0:
				start_finale_fog()
		"Final Fog":
			update_finale_fog()
		"Final Look":
			if elapsed >= FINALE_ORGAN_LOOK_TIME:
				begin("Final Organ Cover")
				var ground := Vector2(global_position.x, global_position.y + floor_contact_y - position.y)
				var cover := start_teleport_exhaust(ground, false, 1.84 / FINALE_ORGAN_COVER_TIME)
				cover.name = "FinalOrganExhaust"
		"Final Organ Cover":
			if elapsed >= FINALE_ORGAN_COVER_TIME:
				end_fight_at_organ()
			elif elapsed >= 0.30 and pose.animation == &"Finale Idle":
				move_to_organ()
				pose.play("Organ Playing")
				pose.set_frame_and_progress(0, 0.0)
		"Downed":
			advance_knockdown(delta)
			if done and pose.animation == &"Downed":
				pose.play("Downed Loop")
				pose.set_frame_and_progress(0, 0.0)
			elif elapsed >= downed_until and on_last_frame():
				begin("Stun Recover")
	position.x = clampf(position.x, arena_center-arena_half_width, arena_center+arena_half_width)

func _exit_tree() -> void:
	for exhaust in pipe_exhausts.values():
		if is_instance_valid(exhaust.column):
			exhaust.column.queue_free()
	pipe_exhausts.clear()
	for cloud in plumes:
		if is_instance_valid(cloud):
			cloud.modulate.a = 0.0
	var arena := get_parent()
	if is_instance_valid(arena) and arena.is_inside_tree() and arena.has_method("set_phase_mist"):
		arena.call("set_phase_mist", 0.0)
