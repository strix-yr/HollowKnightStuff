extends Marker2D

const ORGAN := preload("res://phantom/idle_themes/the_mist.mp3")
const PassageLoader := preload("res://city_of_tears/phantom_passage_loader.gd")
const PASSAGE_META := &"phantom_passage"
const HEARING_DISTANCE := 5100.0
const FULL_DISTANCE := 150.0

@export_file("*.tscn") var destination: String
@export var player_path: NodePath
@export var city_music_path: NodePath
@export var prompt_text := "W  ·  Enter the organ chamber"

@onready var player: CharacterBody2D = get_node(player_path)
@onready var city_music := get_node_or_null(city_music_path) if not city_music_path.is_empty() else null

var organ: AudioStreamPlayer2D
var prompt: Label
var curtain: ColorRect
var organ_presence := 0.0
var crossing := false


func _ready() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 25
	add_child(canvas)

	prompt = Label.new()
	canvas.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -250.0
	prompt.offset_right = 250.0
	prompt.offset_top = -105.0
	prompt.offset_bottom = -70.0
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.text = prompt_text
	prompt.add_theme_color_override("font_color", Color("#fae7c5"))
	prompt.add_theme_color_override("font_outline_color", Color("#0a0d17"))
	prompt.add_theme_constant_override("outline_size", 7)
	prompt.hide()

	curtain = ColorRect.new()
	canvas.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.color = Color("#080a10")
	curtain.modulate.a = 0.0
	curtain.hide()

	if city_music != null:
		organ = AudioStreamPlayer2D.new()
		organ.name = "OrganThroughTheWalls"
		var looped := ORGAN.duplicate() as AudioStreamMP3
		looped.loop = true
		organ.stream = looped
		organ.attenuation = 0.0
		organ.max_distance = HEARING_DISTANCE + 650.0
		organ.panning_strength = 0.15
		organ.volume_db = -80.0
		organ.position.y = -130.0
		add_child(organ)

	_restore_arrival.call_deferred()


func _process(delta: float) -> void:
	prompt.visible = _can_cross()
	if organ == null:
		return
	var distance := global_position.distance_to(player.global_position)
	var target := audibility_at(distance)
	organ_presence = lerpf(organ_presence, target, 1.0 - exp(-3.8 * delta))
	if organ_presence <= 0.0005:
		if organ.playing:
			organ.stop()
	else:
		if not organ.playing:
			organ.play()
		var doorway_fade := 38.0 * curtain.modulate.a if crossing else 0.0
		organ.volume_db = -7.0 + linear_to_db(maxf(organ_presence, 0.0001)) - doorway_fade
	city_music.set_organ_presence(organ_presence)


static func audibility_at(distance: float) -> float:
	return pow(1.0 - smoothstep(FULL_DISTANCE, HEARING_DISTANCE, distance), 1.45)


func _can_cross() -> bool:
	if crossing or not is_instance_valid(player) or player.dead or player.ai_enabled or not player.controls_enabled:
		return false
	var feet: float = player.global_position.y + player._nail_body_bottom_extent()
	return player.is_on_floor() and absf(player.global_position.x - global_position.x) < 88.0 and absf(feet - global_position.y) < 55.0


func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key == KEY_W and _can_cross():
		get_viewport().set_input_as_handled()
		_cross()


func _cross() -> void:
	if not ResourceLoader.exists(destination, "PackedScene"):
		push_error("Missing scene for passage: " + destination)
		return
	crossing = true
	curtain.show()
	var fade := create_tween()
	fade.tween_property(curtain, "modulate:a", 1.0, 0.22)
	await fade.finished
	var tree := get_tree()
	var passage := {
		"destination": destination,
		"health": player.health,
		"focus": player.focus,
		"loadout": player.rest_loadout,
		"organ_time": organ.get_playback_position() if organ != null and organ.playing else 0.0,
	}
	var loader := PassageLoader.new()
	tree.root.add_child(loader)
	loader.travel.call_deferred(destination, tree.current_scene.scene_file_path, passage)


func _restore_arrival() -> void:
	var tree := get_tree()
	if not tree.has_meta(PASSAGE_META):
		return
	var passage: Dictionary = tree.get_meta(PASSAGE_META)
	if tree.current_scene == null or tree.current_scene.scene_file_path != passage.destination:
		return
	tree.remove_meta(PASSAGE_META)
	player.health = clampi(passage.health, 1, player.max_health)
	player.focus = passage.focus
	player.health_changed.emit(player.health, player.max_health)
	player.focus_changed.emit(player.focus, player.MAX_FOCUS)
	if passage.loadout != null:
		player.apply_rest_loadout(passage.loadout)
	if organ != null:
		player.global_position = global_position + Vector2(-128.0, -player._nail_body_bottom_extent() - 2.0)
		player.velocity = Vector2.ZERO
		var camera := get_viewport().get_camera_2d()
		if camera != null:
			camera.global_position = player.global_position
			camera.reset_smoothing()
		organ_presence = audibility_at(128.0)
	else:
		tree.current_scene.night_mode = true
		tree.current_scene.night_amount = 1.0
		var recital := tree.current_scene.get_node_or_null("IdleOrgan") as AudioStreamPlayer
		if recital != null and recital.playing and recital.stream == ORGAN and passage.organ_time > 0.0:
			recital.seek(passage.organ_time)
	curtain.show()
	curtain.modulate.a = 1.0
	var fade := create_tween()
	fade.tween_property(curtain, "modulate:a", 0.0, 0.28)
	fade.tween_callback(curtain.hide)
