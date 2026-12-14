extends "res://movement_lab/lab.gd"

const HEGEMOL := preload("res://hegemol/hegemol.tscn")
const HEGEMOL_WAVE := preload("res://movement_lab/hegemol_lab_wave.tscn")
const FLOOR_Y := 477.0
const RETURN_GATE := Vector2(141, FLOOR_Y)
const BOSS_DAMAGE_SCALE := 24

var boss
var boss_hp := 600
var boss_max_hp := 600
var boss_phase := 1
var defense_flash := 0.0
var defense_color := Color.WHITE
var last_defense := "No contact yet"

@onready var music: AudioStreamPlayer = $Music

func _ready() -> void:
	blocks = [Rect2(0, FLOOR_Y, 1440, 45), Rect2(0, -500, 24, 977), Rect2(1416, -500, 24, 977)]
	super._ready()
	player.position = Vector2(245, FLOOR_Y - 2)
	player.spawn_position = player.position
	var camera: Camera2D = player.get_node("Camera2D")
	camera.zoom = Vector2(1.425, 1.425)
	camera.limit_top = -250
	camera.limit_right = 1440
	camera.limit_bottom = 540
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.reset_smoothing()
	player.add_to_group("player")
	player.boss_wave_scene = HEGEMOL_WAVE
	player.parry_feedback.connect(show_defense_feedback)
	$Interface/Controls.text = "Hegemol test room   |   B: return to lab\nA/D: move   W: jump   Shift: dash   Left click: attack   Right click: parry\nHold F: talisman after parry   R: heal   Backspace: respawn"
	spawn_boss()

func spawn_boss() -> void:
	boss = HEGEMOL.instantiate()
	boss.position = Vector2(995, FLOOR_Y - 191.0)
	boss.floor_y = FLOOR_Y
	boss.arena_center = 720.0
	boss.arena_half_width = 685.0
	boss.hit_damage_override = 1
	boss.heavy_hit_damage_override = 2
	boss.health_changed.connect(update_boss_health)
	boss.defeated.connect(finish_round)
	add_child(boss)
	message.text = "Test the slash and parry against Hegemol. F3: toggle hitbox display."

func _physics_process(delta: float) -> void:
	defense_flash = move_toward(defense_flash, 0.0, delta)
	if Input.is_action_just_pressed("lab_boss_room") or uses_door(RETURN_GATE):
		get_tree().change_scene_to_file("res://movement_lab/lab.tscn")
		return
	if Input.is_action_just_pressed("lab_inspector"):
		inspector.visible = not inspector.visible
	if not is_instance_valid(boss):
		if Input.is_action_just_pressed("lab_spar"):
			spawn_boss()
		return
	var body: CollisionShape2D = boss.get_node("Body")
	if body.shape != null and not body.disabled:
		var boss_bounds: Rect2 = body.global_transform * body.shape.get_rect()
		if player.strike_contact_count != seen_attack:
			seen_attack = player.strike_contact_count
			if not player.dead and player.contact_bounds.intersects(boss_bounds):
				boss.take_damage(player.contact_damage * BOSS_DAMAGE_SCALE, player.contact_bounds.get_center(), "yi_slash")
		if player.pogo_pending and player.state == PLAYER_SCRIPT.State.ATTACK and player.action_left > 0.0:
			var down := Rect2(player.global_position - Vector2(18, 0), Vector2(36, 36))
			if down.intersects(boss_bounds) and player.global_position.y < boss_bounds.get_center().y:
				if boss.take_damage(player.attack_damage * BOSS_DAMAGE_SCALE, player.global_position, "yi_pogo"):
					player.pogo_bounce()
	update_talisman(delta)
	var weapon := "active" if boss.hit_active else "windup / recovery"
	inspector.text = "Hegemol %d/%d   phase %d\n%s [%d]  %s\nYi HP %d   heals %d   Qi %d/3\n%s\nLast: %s" % [
		boss_hp, boss_max_hp, boss_phase, boss.clip, boss.art.frame, weapon,
		player.sparring_health, player.heal_charges, player.qi, player.defense_debug_text(), last_defense,
	]
	queue_redraw()

func show_defense_feedback(text: String, color: Color) -> void:
	if talisman_attached:
		text += "   Hold F to dash through and detonate."
	show_message(text)
	last_defense = text
	defense_flash = 0.22
	defense_color = color

func update_boss_health(current: int, maximum: int, phase: int) -> void:
	boss_hp = current
	boss_max_hp = maximum
	boss_phase = phase
	if current > 0 and not music.playing and boss.live:
		music.play()

func finish_round() -> void:
	music.stop()
	clear_talisman_mark()
	show_message("Hegemol defeated. Press G for another round.")

func _draw() -> void:
	draw_rect(Rect2(-500, -1000, 2440, 1600), Color("#151d31"))
	for block in blocks:
		draw_rect(block, Color("#3e4d66"))
	draw_line(Vector2(24, FLOOR_Y), Vector2(1416, FLOOR_Y), Color("#8994a5"), 3.0)
	draw_room_door(RETURN_GATE, "E  Return to lab")
	if is_instance_valid(player) and inspector.visible and player.state == PLAYER_SCRIPT.State.ATTACK:
		draw_rect(player.slash_bounds(), Color(0.44, 1.0, 0.76, 0.14))

	if defense_flash > 0.0:
		var opacity := defense_flash / 0.22
		draw_arc(player.position - Vector2(0, 24), 43.0 - 12.0 * opacity, 0.0, TAU, 28, Color(defense_color, opacity), 2.0, true)
	if is_instance_valid(player) and inspector.visible and (player.state == PLAYER_SCRIPT.State.PARRY or player.state == PLAYER_SCRIPT.State.HEAVY_GUARD):
		var color := Color("#74ecca") if player.parry_active_time_left() > 0.0 else Color("#c9935d")
		draw_rect(player.guard_bounds(), color, false, 1.5)
func talisman_anchor() -> Vector2:
	if is_instance_valid(boss):
		var body: CollisionShape2D = boss.get_node("Body")
		return body.position + boss.position
	return RETURN_GATE

func talisman_target_bounds() -> Rect2:
	if not is_instance_valid(boss) or not boss.live or boss.dead:
		return Rect2()
	var body: CollisionShape2D = boss.get_node("Body")
	return body.global_transform * body.shape.get_rect()

func talisman_room_limits() -> Vector2:
	return Vector2(41, 1399)

func talisman_damage_target(damage: int, tag: String) -> void:
	if is_instance_valid(boss):
		boss.take_damage(damage * BOSS_DAMAGE_SCALE, player.global_position, tag)

