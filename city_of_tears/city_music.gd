extends Node2D

const CITY := 0
const FOUNTAIN := 1
const BATTLE := 2
const FOUNTAIN_FADE_IN_SECONDS := 5.6
const FOUNTAIN_FADE_OUT_SECONDS := 7.2

@export var city_theme: AudioStreamOggVorbis
@export var fountain_theme: AudioStreamOggVorbis
@export var battle_layer: AudioStreamOggVorbis
@export var extra_vocal_points: Array[NodePath]
@export var summit_vocal_point: NodePath
@export_range(0.0, 1200.0) var full_voice_distance := 680.0
@export_range(200.0, 3000.0) var voice_fade_distance := 1900.0

@onready var music: AudioStreamPlayer = $Player

var vocal_origins: Array[Node2D] = []
var listener: Node2D
var battle_active := false
var layers := AudioStreamSynchronized.new()
var fountain_mix := 0.0
var battle_gain := 0.0
var summit_origin: Node2D
var external_music_active := false
var external_mix := 0.0
var city_volume_db := 0.0
var organ_presence := 0.0


func _ready() -> void:
	city_volume_db = music.volume_db
	if not summit_vocal_point.is_empty():
		summit_origin = get_node_or_null(summit_vocal_point) as Node2D
	vocal_origins.append(self)
	for path in extra_vocal_points:
		var point := get_node_or_null(path) as Node2D
		if point != null:
			vocal_origins.append(point)
	set_process(false)


func start_for(player: Node2D) -> void:
	listener = player
	layers.stream_count = 3
	layers.set_sync_stream(CITY, _loop(city_theme))
	layers.set_sync_stream(FOUNTAIN, _loop(fountain_theme))
	layers.set_sync_stream(BATTLE, _loop(battle_layer))
	layers.set_sync_stream_volume(FOUNTAIN, -80.0)
	layers.set_sync_stream_volume(BATTLE, -60.0)
	music.stream = layers
	music.play()
	set_process(true)


func set_battle_active(active: bool) -> void:
	battle_active = active


func set_external_music_active(active: bool) -> void:
	external_music_active = active


func set_organ_presence(presence: float) -> void:
	organ_presence = clampf(presence, 0.0, 1.0)


func summit_vocal_mix(world_position: Vector2) -> float:
	if not is_instance_valid(summit_origin):
		return 0.0
	var climb := 1.0 - smoothstep(-1450.0, -170.0, world_position.y)
	var distance := world_position.distance_to(summit_origin.global_position)
	return climb * (1.0 - smoothstep(550.0, 18300.0, distance))


func nearest_vocal_distance(world_position: Vector2) -> float:
	var distance := INF
	for origin in vocal_origins:
		distance = minf(distance, world_position.distance_to(origin.global_position))
	return distance


func _process(delta: float) -> void:
	if not is_instance_valid(listener):
		music.stop()
		set_process(false)
		return
	var distance := nearest_vocal_distance(listener.global_position)
	var proximity := 1.0 - smoothstep(full_voice_distance, voice_fade_distance, distance)
	var target_mix := 0.0 if battle_active else maxf(proximity, summit_vocal_mix(listener.global_position))
	var fade_seconds := FOUNTAIN_FADE_IN_SECONDS if target_mix > fountain_mix else FOUNTAIN_FADE_OUT_SECONDS
	fountain_mix = move_toward(fountain_mix, target_mix, delta / fade_seconds)
	battle_gain = move_toward(battle_gain, 0.90 if battle_active else 0.0, delta / 0.30)
	var city_gain := (1.0 - fountain_mix) * (1.0 - 0.28 * battle_gain)
	layers.set_sync_stream_volume(CITY, linear_to_db(maxf(0.001, city_gain)))
	layers.set_sync_stream_volume(FOUNTAIN, linear_to_db(maxf(0.0001, fountain_mix)))
	layers.set_sync_stream_volume(BATTLE, linear_to_db(maxf(0.001, battle_gain)))
	external_mix = move_toward(external_mix, 1.0 if external_music_active else 0.0, delta / 0.8)
	var organ_duck := 1.0 - 0.84 * organ_presence
	music.volume_db = city_volume_db + linear_to_db(maxf(0.0001, (1.0 - external_mix) * organ_duck))


func _loop(source: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	if source == null:
		return null
	var stream := source.duplicate() as AudioStreamOggVorbis
	stream.loop = true
	stream.loop_offset = 0.0
	return stream
