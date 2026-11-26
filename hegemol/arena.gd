extends Node2D

const BOSS_SCENE := preload("res://hegemol/hegemol.tscn")
const FLOOR_SCREEN_FRACTION := 0.87
const WORLD_VIEW_HEIGHT := 550.0
const ARENA_WIDTH := 1700.0
const GATE_TRAVEL := 532.0
const BATTLE_HEALTH := 10
const MUSIC_MUFFLE_HEALTH := 0.18
const REMATCH_FOG := 1.38

static var retry_at_summit := false

@onready var city := get_node("../..")
@onready var player := city.get_node("zemer")
@onready var city_music := city.get_node("CityMusic")
@onready var camera := player.get_node("Camera2D") as Camera2D
@onready var gate_shape := $Gate/CollisionShape2D as CollisionShape2D
@onready var gate_art := $Gate/Art as Node2D
@onready var hud := $FightHUD as CanvasLayer
@onready var music := $Music as AudioStreamPlayer
@onready var health_fog := $HealthFog as Node2D
@onready var fog_material := $HealthFog/Mist.material as ShaderMaterial

var boss: Node2D
var fight_active := false
var rematch_active := false
var ended := false
var retry_available := false
var camera_before: Dictionary
var previous_max_health: int
var previous_contact_damage: int
var fog_strength := 0.0
var atmosphere_tween: Tween
var music_bus_name: StringName = &""
var music_filter: AudioEffectLowPassFilter


func _ready() -> void:
	if get_tree().current_scene != city:
		set_process(false)
		set_process_unhandled_key_input(false)
		return
	$EntryTrigger.body_entered.connect(_start_fight, CONNECT_DEFERRED)
	player.died.connect(_on_player_died)
	get_viewport().size_changed.connect(_fit_camera)
	set_process(false)
	if retry_at_summit:
		retry_at_summit = false
		player.global_position = to_global(Vector2(ARENA_WIDTH + 200.0, -130.0))
		camera.reset_smoothing()


func _start_fight(body: Node2D) -> void:
	if body != player or fight_active or ended or player.dead:
		return
	fight_active = true
	_create_music_bus()
	_slide_gate(true)
	previous_max_health = player.max_health
	previous_contact_damage = player.enemy_contact_damage
	var health_ratio := float(player.health) / maxi(1, previous_max_health)
	player.max_health = BATTLE_HEALTH
	player.health = clampi(roundi(health_ratio * BATTLE_HEALTH), 1, BATTLE_HEALTH)
	player.health_changed.emit(player.health, player.max_health)
	player.enemy_contact_damage = 0
	player.exploration_abilities_free = false
	player.set_wave_floor_height(global_position.y)

	_spawn_boss(380.0)
	hud.show()

	camera_before = {
		"position": camera.position, "zoom": camera.zoom, "top_level": camera.top_level,
		"left": camera.limit_left, "right": camera.limit_right,
		"smoothing": camera.position_smoothing_enabled, "smoothing_speed": camera.position_smoothing_speed,
	}
	camera.limit_left = roundi(global_position.x + 25.0)
	camera.limit_right = roundi(global_position.x + ARENA_WIDTH - 25.0)
	camera.top_level = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	_fit_camera()
	_update_camera_target()
	camera.reset_smoothing()
	set_process(true)

	city_music.set_external_music_active(true)
	var track := music.stream.duplicate() as AudioStreamMP3
	track.loop = true
	music.stream = track
	music.volume_db = -60.0
	music.play()
	create_tween().tween_property(music, "volume_db", -7.0, 0.6)


func _spawn_boss(spawn_x: float) -> void:
	boss = BOSS_SCENE.instantiate()
	boss.rematch = rematch_active
	boss.position = city.to_local(to_global(Vector2(spawn_x, -191.0)))
	boss.floor_y = global_position.y
	boss.arena_center = global_position.x + ARENA_WIDTH * 0.5
	boss.arena_half_width = 825.0
	boss.hit_damage_override = 1
	boss.heavy_hit_damage_override = 2
	boss.health_changed.connect(_update_health)
	boss.impact_shake.connect(player.shake_camera)
	if rematch_active:
		boss.returned.connect(_resume_theme)
		boss.defeated.connect(_finish_fight.bind(true))
	else:
		boss.vanished.connect(_on_first_vanish)
		boss.defeated.connect(_spawn_rematch, CONNECT_DEFERRED)
	city.add_child(boss)
	_update_health(boss.hp, boss.hp, 1)


func _on_first_vanish() -> void:
	if fight_active:
		music.stream_paused = true


func _spawn_rematch() -> void:
	if not fight_active or player.dead:
		return
	rematch_active = true
	var spawn_x := 380.0 if to_local(player.global_position).x >= ARENA_WIDTH * 0.5 else ARENA_WIDTH - 380.0
	_spawn_boss(spawn_x)


func _resume_theme() -> void:
	if not fight_active:
		return
	var bus := AudioServer.get_bus_index(music_bus_name)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	AudioServer.set_bus_volume_db(bus, 0.0)
	music.volume_db = -18.0
	music.stream_paused = false
	create_tween().tween_property(music, "volume_db", -7.0, 0.25)


func _slide_gate(closed: bool) -> void:
	gate_shape.set_deferred("disabled", not closed)
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(gate_art, "position:y", 0.0 if closed else -GATE_TRAVEL, 0.55)


func _process(_delta: float) -> void:
	_update_camera_target()


func _fit_camera() -> void:
	if fight_active:
		camera.zoom = Vector2.ONE * (get_viewport_rect().size.y / WORLD_VIEW_HEIGHT)


func _update_camera_target() -> void:
	var player_x: float = player.global_position.x
	var target_x := player_x
	if is_instance_valid(boss):
		var boss_x: float = boss.global_position.x
		target_x = lerpf(player_x, boss_x, 0.35)
		var half_width := get_viewport_rect().size.x / (2.0 * camera.zoom.x)
		var min_center := maxf(player_x + 55.0, boss_x + 140.0) - half_width
		var max_center := minf(player_x - 55.0, boss_x - 140.0) + half_width
		if min_center <= max_center:
			target_x = clampf(target_x, min_center, max_center)
	camera.global_position = Vector2(target_x, global_position.y - WORLD_VIEW_HEIGHT * (FLOOR_SCREEN_FRACTION - 0.5))


func _restore_city_camera() -> void:
	set_process(false)
	camera.top_level = camera_before.top_level
	camera.position = camera_before.position
	camera.zoom = camera_before.zoom
	camera.limit_left = camera_before.left
	camera.limit_right = camera_before.right
	camera.position_smoothing_enabled = camera_before.smoothing
	camera.position_smoothing_speed = camera_before.smoothing_speed
	camera.reset_smoothing()


func _update_health(hp: int, maximum: int, phase: int) -> void:
	$FightHUD/Bar.max_value = maximum
	$FightHUD/Bar.value = hp
	if not fight_active:
		return
	if rematch_active:
		$FightHUD/Title.text = "Hegemol   ·   Último fôlego"
		var lost_health := 1.0 - float(hp) / maximum
		_tween_atmosphere(_set_fog_strength, REMATCH_FOG + lost_health * 0.20)
		return
	$FightHUD/Title.text = "Hegemol   ·   %d / 3" % phase
	# The HUD is per phase, but the atmosphere follows the entire fight.
	var total_health := 0
	var remaining_health := hp
	for index in boss.PHASE_HP.size():
		var phase_health: int = boss.PHASE_HP[index]
		total_health += phase_health
		if index >= phase:
			remaining_health += phase_health
	var target := 1.0 - float(remaining_health) / total_health
	_tween_atmosphere(_blend_atmosphere, target)


func _tween_atmosphere(blend: Callable, target: float) -> void:
	if atmosphere_tween != null:
		atmosphere_tween.kill()
	atmosphere_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	atmosphere_tween.tween_method(blend, fog_strength, target, 1.1)


func _set_fog_strength(value: float) -> void:
	fog_strength = value
	fog_material.set_shader_parameter(&"strength", value)
	health_fog.visible = value > 0.001


func _blend_atmosphere(value: float) -> void:
	_set_fog_strength(value)
	var muffling := smoothstep(1.0 - MUSIC_MUFFLE_HEALTH, 1.0, value)
	var bus := AudioServer.get_bus_index(music_bus_name)
	AudioServer.set_bus_effect_enabled(bus, 0, muffling > 0.0)
	music_filter.cutoff_hz = exp(lerpf(log(20500.0), log(480.0), muffling))
	AudioServer.set_bus_volume_db(bus, -10.0 * muffling)


func _create_music_bus() -> void:
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	music_bus_name = StringName("HegemolTheme_%d" % get_instance_id())
	AudioServer.set_bus_name(bus, music_bus_name)
	AudioServer.set_bus_send(bus, music.bus)
	music_filter = AudioEffectLowPassFilter.new()
	AudioServer.add_bus_effect(bus, music_filter)
	AudioServer.set_bus_effect_enabled(bus, 0, false)
	music.bus = music_bus_name


func _exit_tree() -> void:
	if music_bus_name != &"":
		AudioServer.remove_bus(AudioServer.get_bus_index(music_bus_name))


func _on_player_died() -> void:
	if fight_active:
		_finish_fight(false)


func _finish_fight(won: bool) -> void:
	if ended:
		return
	ended = true
	fight_active = false
	if atmosphere_tween != null:
		atmosphere_tween.kill()
	create_tween().tween_method(_set_fog_strength, fog_strength, 0.0, 1.4)
	city_music.set_external_music_active(false)
	var fade := create_tween()
	fade.tween_property(music, "volume_db", -60.0, 0.8)
	fade.tween_callback(music.stop)
	if won:
		_slide_gate(false)
		_restore_city_camera()
		var remaining_health := float(player.health) / BATTLE_HEALTH
		player.max_health = previous_max_health
		player.health = maxi(1, roundi(previous_max_health * remaining_health))
		player.health_changed.emit(player.health, player.max_health)
		player.enemy_contact_damage = previous_contact_damage
		player.exploration_abilities_free = true
		$FightHUD/Title.text = "Vitória"
		await get_tree().create_timer(1.8).timeout
		hud.hide()
	else:
		$FightHUD/Title.text = "Derrota"
		await get_tree().create_timer(0.6).timeout
		retry_available = true
		$FightHUD/Title.text = "Derrota   ·   Enter para recomeçar"


func _unhandled_key_input(event: InputEvent) -> void:
	if retry_available and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ENTER:
		retry_at_summit = true
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()
