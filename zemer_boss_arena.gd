extends Node2D

const GroundWave = preload("res://ground_wave.gd")
const FLOOR_Y := 291.0
const WEST_LIMIT := -2525
const EAST_LIMIT := -875

@onready var player = $City/zemer
@onready var boss = $Boss
@onready var player_camera: Camera2D = $City/zemer/Camera2D
@onready var boss_health: ProgressBar = $FightHUD/BossHealth
@onready var title: Label = $FightHUD/Title

var waves: Array[Dictionary] = []
var ended := false


func _ready() -> void:
	if player.position.x < WEST_LIMIT or player.position.x > EAST_LIMIT:
		player.position = Vector2(-2075, 100)
	boss.ai_opponent = player
	boss.add_collision_exception_with(player)
	player.add_collision_exception_with(boss)
	$Boss/Camera2D.enabled = false
	player_camera.limit_left = WEST_LIMIT
	player_camera.limit_right = EAST_LIMIT
	player_camera.make_current()
	boss.ground_stab_impact.connect(_spawn_ground_waves)
	boss.health_changed.connect(_update_health.bind(boss_health))
	boss.died.connect(_finish.bind(true))
	player.died.connect(_finish.bind(false))
	_update_health(boss.health, boss.max_health, boss_health)


func _update_health(current: int, maximum: int, bar: ProgressBar) -> void:
	bar.max_value = maximum
	bar.value = current


func _spawn_ground_waves(origin: Vector2) -> void:
	if ended:
		return
	if boss.slam_camera_shake_enabled:
		player.shake_camera(boss.slam_camera_shake_strength, boss.slam_camera_shake_duration)
	for direction in [-1.0, 1.0]:
		var wave := GroundWave.new()
		wave.configure_zemer_stab(direction)
		wave.acceleration_time = GroundWave.DEFAULT_ACCELERATION_TIME
		wave.z_index = 1
		add_child(wave)
		wave.global_position = Vector2(origin.x, FLOOR_Y)
		var speed: float = direction * GroundWave.ZEMER_SPEED
		GroundWave.track(wave, boss, speed)
		waves.append({"wave": wave, "speed": speed, "age": 0.0, "hit": false})


func _physics_process(delta: float) -> void:
	if waves.is_empty():
		return
	var shape: CollisionShape2D = player.damage_hurtbox
	var player_bounds := Rect2()
	if not shape.disabled:
		player_bounds = shape.global_transform * shape.shape.get_rect()
	for index in range(waves.size() - 1, -1, -1):
		var entry := waves[index]
		var wave: GroundWave = entry.wave
		entry.age += delta
		wave.expand(entry.age)
		wave.position.x += GroundWave.travel_speed(entry.speed, entry.age - delta * 0.5, wave.acceleration_time) * delta
		if entry.get("reflected", false):
			if GroundWave.reflected_hit(wave, boss, boss.slam_wave_damage):
				if ended:
					return
				wave.queue_free()
				waves.remove_at(index)
				continue
		elif not entry.hit and wave.overlaps_player(player_bounds):
			if player.try_reflect_shockwave(wave, entry.speed, boss):
				if ended:
					return
				entry.reflected = true
				wave.acceleration_time = GroundWave.ZEMER_ACCELERATION_TIME
				entry.speed = GroundWave.reflected_speed(entry.speed)
				entry.expires_at = maxf(GroundWave.ZEMER_LIFETIME, float(entry.age) + 2.5)
			else:
				entry.hit = player.take_damage(boss.slam_wave_damage, wave.global_position, "zemer")
			if ended:
				return
		var margin := wave.width * 0.5
		if entry.age >= float(entry.get("expires_at", GroundWave.ZEMER_LIFETIME)) or wave.position.x < WEST_LIMIT - margin or wave.position.x > EAST_LIMIT + margin:
			wave.queue_free()
			waves.remove_at(index)


func _finish(won: bool) -> void:
	if ended:
		return
	ended = true
	for entry in waves:
		entry.wave.queue_free()
	waves.clear()
	var result := "Vitória" if won else "Derrota"
	title.text = result + "   ·   Enter para recomeçar"


func _unhandled_key_input(event: InputEvent) -> void:
	if ended and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ENTER:
		get_tree().reload_current_scene()
