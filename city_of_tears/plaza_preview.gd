extends Node2D

const FountainRest := preload("res://city_of_tears/fountain_rest.gd")
const RestLoadout := preload("res://zemer_loadout.gd")

const CITY_EDGE := 57960
const MIST_FULL_DISTANCE := 300.0
const MIST_FADE_DISTANCE := 1750.0

@onready var city_music = $CityMusic
@onready var player = $zemer
@onready var camera := $zemer/Camera2D as Camera2D
@onready var nail_crossings := $SummitAscent/NailCrossings.get_children()

var wave_floor_y := 291.0
var exploration_zoom: Vector2


func _ready() -> void:
	if get_tree().current_scene != self:
		set_process(false)
		set_physics_process(false)
		return
	player.exploration_abilities_free = true
	if player.rest_loadout == null:
		player.apply_rest_loadout(RestLoadout.new())
	var rest := FountainRest.new()
	rest.name = "FountainRest"
	rest.player = player
	add_child(rest)
	city_music.start_for(player)
	$RainAmbience.play()
	exploration_zoom = camera.zoom
	camera.limit_left = -CITY_EDGE
	camera.limit_right = CITY_EDGE
	camera.enabled = true
	camera.make_current()


func _physics_process(_delta: float) -> void:
	if player.is_on_floor():
		var feet_y := roundf(player.global_position.y + player._nail_body_bottom_extent())
		if feet_y != wave_floor_y:
			wave_floor_y = feet_y
			player.set_wave_floor_height(wave_floor_y)


func _process(delta: float) -> void:
	var distance: float = city_music.nearest_vocal_distance(player.global_position)
	var local_mist := 1.0 - smoothstep(MIST_FULL_DISTANCE, MIST_FADE_DISTANCE, distance)
	player.set_lookout_mist(maxf(local_mist, city_music.summit_vocal_mix(player.global_position) * 0.66))
	if not camera.top_level:
		_frame_nail_crossings(delta)


func _frame_nail_crossings(delta: float) -> void:
	var player_position: Vector2 = player.global_position
	var camera_target := player_position
	var zoom_target := exploration_zoom
	for crossing: Marker2D in nail_crossings:
		var weight := 1.0 - smoothstep(120.0, 330.0, player_position.distance_to(crossing.global_position))
		if weight <= 0.0:
			continue
		var anchor := crossing.get_node("Anchor") as Marker2D
		var span := (anchor.global_position - player_position).abs() + Vector2(255.0, 200.0)
		var viewport_size := get_viewport_rect().size
		var wide_zoom := minf(viewport_size.x / span.x, viewport_size.y / span.y)
		camera_target = player_position.lerp(anchor.global_position, 0.5 * weight)
		zoom_target = exploration_zoom.lerp(Vector2.ONE * minf(exploration_zoom.x, wide_zoom), weight)
		break
	var blend := 1.0 - exp(-9.0 * delta)
	camera.global_position = camera.global_position.lerp(camera_target, blend)
	camera.zoom = camera.zoom.lerp(zoom_target, blend)
