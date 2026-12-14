extends Node2D

const PLAYER_SCRIPT := preload("res://movement_lab/player.gd")
const BATTERY := Vector2(164, 451)
const MODULE := Vector2(424, 451)
const BEAM := Rect2(687, 357, 18, 120)
const TALISMAN_EXPLOSION := &"talisman_explosion_fx"
const TALISMAN_HOLD_TIME := 0.12
const TALISMAN_REACH := 235.0
const TALISMAN_MARK := preload("res://movement_lab/talisman_mark.png")
const HEGEMOL_GATE := Vector2(54, 477)
const DUMMY := Vector2(821, 447)
const TELEPORT_PADS := [Vector2(227, 477), Vector2(768, 477)]

var coins: Array[Vector2] = [Vector2(113, 453), Vector2(395, 241), Vector2(852, 453)]
var coin_count := 0
var talisman_attached := false
var talisman_held := 0.0
var talisman_used_this_hold := false
var talisman_flash := 0.0
var talisman_overlay: Node2D
var talisman_mark_visual: Sprite2D

var blocks := [
	Rect2(12, 477, 905, 30), Rect2(12, 256, 18, 221),
	Rect2(278, 326, 32, 94), Rect2(358, 267, 105, 18),
	Rect2(506, 219, 100, 18), Rect2(565, 290, 27, 140),
	Rect2(899, 285, 18, 192),
]
var battery_taken := false
var dummy_hits := 0
var dummy_health := 8
var sparring := false
var dummy_clock := 0.0
var dummy_warning := false
var dummy_heavy := false
var dummy_kickable := false
var impact_left := 0.0
var impact_color := Color.WHITE
var seen_attack := 0
var message_left := 0.0

@onready var player: PLAYER_SCRIPT = $Player
@onready var message: Label = $Interface/Message
@onready var inspector: Label = $Interface/Inspector

func _enter_tree() -> void:
	# These names are local to this lesson. The project input map can stay as it is.
	bind_keys("lab_left", [KEY_A, KEY_LEFT])
	bind_keys("lab_right", [KEY_D, KEY_RIGHT])
	bind_keys("lab_jump", [KEY_W, KEY_SPACE])
	bind_keys("lab_down", [KEY_S, KEY_DOWN])
	for action in [&"lab_phase", &"lab_attack", &"lab_parry", &"lab_talisman", &"lab_reset", &"lab_heal"]:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
	bind_keys("lab_phase", [KEY_SHIFT])
	bind_keys("lab_attack", [KEY_J])
	bind_keys("lab_parry", [KEY_K])
	bind_mouse("lab_parry", MOUSE_BUTTON_RIGHT)
	bind_mouse("lab_attack", MOUSE_BUTTON_LEFT)
	bind_keys("lab_teleport", [KEY_T])
	bind_keys("lab_use", [KEY_E])
	bind_keys("lab_reset", [KEY_BACKSPACE])
	bind_keys("lab_heal", [KEY_R])
	bind_keys("lab_talisman", [KEY_F])
	bind_keys("lab_spar", [KEY_G])
	bind_keys("lab_boss_room", [KEY_B])
	bind_keys("lab_inspector", [KEY_F3])

func bind_keys(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		if not InputMap.action_has_event(action, event):
			InputMap.action_add_event(action, event)

func bind_mouse(action: String, button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)

func _ready() -> void:
	talisman_overlay = Node2D.new()
	talisman_overlay.name = "TalismanOverlay"
	talisman_overlay.z_index = 40
	talisman_overlay.draw.connect(draw_talisman)
	add_child(talisman_overlay)
	talisman_mark_visual = Sprite2D.new()
	talisman_mark_visual.name = "TalismanMark"
	talisman_mark_visual.texture = TALISMAN_MARK
	talisman_mark_visual.scale = Vector2(38, 59) / TALISMAN_MARK.get_size()
	talisman_mark_visual.material = preload("res://movement_lab/talisman_style.tres")
	talisman_mark_visual.hide()
	talisman_overlay.add_child(talisman_mark_visual)
	player.parry_landed.connect(mark_talisman)
	player.talisman_burst.connect(detonate_talisman)
	for area in blocks:
		var block := StaticBody2D.new()
		block.position = area.get_center()
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = area.size
		collision.shape = shape
		block.add_child(collision)
		add_child(block)
	show_message("Hegemol: press B or use the marked door behind Yi.")

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("lab_boss_room") or uses_door(HEGEMOL_GATE):
		get_tree().change_scene_to_file("res://movement_lab/hegemol_lab.tscn")
		return
	if Input.is_action_just_pressed("lab_inspector"):
		inspector.visible = not inspector.visible
	if impact_left > 0.0:
		impact_left = move_toward(impact_left, 0.0, delta)
		queue_redraw()
	message_left -= delta
	if message_left <= 0.0:
		message.text = ""
	var chest: Vector2 = player.position - Vector2(0, 23)
	var dead: bool = player.state == PLAYER_SCRIPT.State.DEAD
	if not dead:
		collect_coins(chest)
		if Input.is_action_just_pressed("lab_teleport") and player.action_left == 0.0:
			use_teleport_pad()
			chest = player.position - Vector2(0, 23)
		if not battery_taken and chest.distance_to(BATTERY) < 25.0 and player.action_left == 0.0:
			battery_taken = true
			player.collect_item(false)
			show_message("Battery collected.")
			queue_redraw()
		if not player.training_module_active and chest.distance_to(MODULE) < 44.0:
			if Input.is_action_just_pressed("lab_use") and player.action_left == 0.0:
				player.collect_item(true)
				show_message("Training module activated. Shift to dash through the beam.")
			elif message_left < 0.2:
				show_message("Press E to activate the training module.")
		var body_box := player.body_bounds()
		if (BEAM.intersects(body_box) and not player.is_invulnerable()) or player.position.y > 555.0:
			player.die()
			show_message("Beam hit. Respawning at the start.")
	if Input.is_action_just_pressed("lab_spar"):
		sparring = not sparring
		dummy_clock = 1.0
		dummy_warning = false
		dummy_heavy = false
		dummy_kickable = false
		dummy_health = 8
		clear_talisman_mark()
		show_message("Orange: parry. Purple: hold parry. Green: air parry." if sparring else "Sparring off.")
		queue_redraw()
	if sparring and not dead:
		update_sparring(chest, delta)
	if player.strike_contact_count != seen_attack:
		seen_attack = player.strike_contact_count
		var dummy_body := Rect2(DUMMY - Vector2(13, 18), Vector2(26, 36))
		var in_reach := player.contact_bounds.intersects(dummy_body)
		if in_reach and not player.dead:
			dummy_hits += 1
			damage_dummy(player.contact_damage)
	if player.pogo_pending and player.state == PLAYER_SCRIPT.State.ATTACK and player.action_left > 0.0:
		var below_player := Rect2(player.position - Vector2(18, 0), Vector2(36, 36))
		var dummy_body := Rect2(DUMMY - Vector2(13, 18), Vector2(26, 36))
		if below_player.intersects(dummy_body) and player.position.y < DUMMY.y:
			player.pogo_bounce()
			dummy_hits += 1
			damage_dummy(player.attack_damage)
	update_talisman(delta)
	if inspector.visible:
		inspector.text = "state  %s\nframe  %d   vx %.0f   vy %.0f\nfloor  %s   wall  %s\naction %.2fs   cooldown %.2fs\nbuffer %.2fs   coyote %.2fs\nmodule  %s   coins %d/3\nHP %d   heals %d   combo %d   Qi %d/3" % [
			PLAYER_SCRIPT.State.keys()[player.state], player.visual.frame, player.velocity.x, player.velocity.y,
			player.is_on_floor(), player.is_on_wall(), player.action_left,
			player.cooldown_left, player.buffer_left, player.coyote_left, player.training_module_active, coin_count,
			player.sparring_health, player.heal_charges, player.combo_step, player.qi,
		]

func update_sparring(chest: Vector2, delta: float) -> void:
	dummy_clock -= delta
	var green_interrupt := dummy_warning and dummy_kickable and chest.y < DUMMY.y and chest.distance_to(DUMMY) < 65.0 and player.can_kick_counter()
	if dummy_clock > 0.0 and not green_interrupt:
		if dummy_warning:
			queue_redraw()
		return
	if not dummy_warning:
		dummy_warning = true
		dummy_clock = 0.85 if dummy_heavy else 0.42
	else:
		dummy_warning = false
		dummy_clock = 1.05
		if chest.distance_to(DUMMY) < 65.0 and not player.is_invulnerable():
			var blocked := player.receive_sparring_hit(dummy_heavy, dummy_kickable, DUMMY.x)
			if blocked and player.imprecise_parry:
				show_message("Glancing parry. Hold F to dash through and detonate.")
			elif blocked:
				if player.visual.animation == &"ParriedKnockBack":
					show_message("Parried. Hold F to dash through and detonate.")
				else:
					damage_dummy(3 if dummy_heavy else 2)
					impact_color = Color("#8cffc4")
			else:
				show_message("Dummy hit. HP: %d" % player.sparring_health)
		var next_kick := dummy_heavy and not dummy_kickable
		dummy_heavy = not dummy_heavy or next_kick
		dummy_kickable = next_kick
	queue_redraw()

func talisman_target_bounds() -> Rect2:
	return Rect2(DUMMY - Vector2(13, 18), Vector2(26, 36))

func talisman_room_limits() -> Vector2:
	return Vector2(47, 882)

func mark_talisman() -> void:
	if not talisman_target_bounds().has_area():
		return
	talisman_attached = true
	talisman_mark_visual.position = talisman_anchor() - Vector2(0, 10)
	talisman_mark_visual.show()
	show_message("Talisman attached. Hold F to dash through and detonate.")
	talisman_overlay.queue_redraw()

func clear_talisman_mark() -> void:
	talisman_attached = false
	talisman_mark_visual.hide()

func update_talisman(delta: float) -> void:
	talisman_overlay.queue_redraw()
	talisman_flash = move_toward(talisman_flash, 0.0, delta)
	var target := talisman_target_bounds()
	if not Input.is_action_pressed("lab_talisman"):
		talisman_held = 0.0
		talisman_used_this_hold = false
	else:
		talisman_held = minf(talisman_held + delta, TALISMAN_HOLD_TIME)
	if player.dead or Input.is_action_just_pressed("lab_reset") or not target.has_area():
		clear_talisman_mark()
		return
	if player.state == PLAYER_SCRIPT.State.TALISMAN_PASS:
		player.talisman_target = target
	if not talisman_attached:
		return
	talisman_mark_visual.position = talisman_anchor() - Vector2(0, 10)
	if talisman_held < TALISMAN_HOLD_TIME or talisman_used_this_hold:
		return
	var from := player.body_bounds().get_center()
	var nearest := from.clamp(target.position, target.end)
	if from.distance_to(nearest) <= TALISMAN_REACH and player.start_talisman_pass(target, talisman_room_limits()):
		talisman_used_this_hold = true

func detonate_talisman() -> void:
	if not talisman_attached:
		return
	clear_talisman_mark()
	talisman_flash = player.animation_duration(TALISMAN_EXPLOSION)
	talisman_damage_target(3, "yi_talisman_explosion")
	show_message("Talisman detonated.")

func talisman_damage_target(damage: int, _tag: String) -> void:
	damage_dummy(damage)
	impact_color = Color("#74ecca")

func damage_dummy(damage: int) -> void:
	impact_left = 0.13
	impact_color = Color("#fff0b5")
	dummy_health -= damage
	if dummy_health <= 0:
		dummy_health = 8
		clear_talisman_mark()
		show_message("Dummy defeated. Reset to 8 HP.")
	else:
		show_message("Dummy HP: %d/8" % dummy_health)
	queue_redraw()

func collect_coins(chest: Vector2) -> void:
	# Loop backward so removing a coin does not skip the next one.
	for i in range(coins.size() - 1, -1, -1):
		if chest.distance_to(coins[i]) < 19.0:
			coins.remove_at(i)
			coin_count += 1
			show_message("Coins: %d/3" % coin_count)
			queue_redraw()

func use_teleport_pad() -> void:
	for i in TELEPORT_PADS.size():
		var pad: Vector2 = TELEPORT_PADS[i]
		if player.position.distance_to(pad) < 27.0:
			player.position = TELEPORT_PADS[1 - i] - Vector2(0, 1)
			player.reset_physics_interpolation()
			player.velocity = Vector2.ZERO
			show_message("Teleported.")
			return

func show_message(text: String) -> void:
	message.text = text
	message_left = 2.4

func uses_door(door: Vector2) -> bool:
	return not player.dead and Input.is_action_just_pressed("lab_use") and player.position.distance_to(door) < 37.0

func draw_room_door(door: Vector2, caption: String) -> void:
	var frame := Rect2(door - Vector2(18, 68), Vector2(36, 68))
	draw_rect(frame, Color("#282d4a"))
	draw_rect(frame, Color("#bfa5ff"), false, 2.0)
	var font := ThemeDB.fallback_font
	var text_width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(font, door + Vector2(-text_width * 0.5, -77), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ddd1ff"))

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 530), Color("#172331"))
	draw_rect(Rect2(0, 0, 960, 135), Color("#202e40"))
	for area in blocks:
		draw_rect(area, Color("#3b5464"))
		draw_line(area.position, Vector2(area.end.x, area.position.y), Color("#65889a"), 2.0)
	if not battery_taken:
		draw_rect(Rect2(BATTERY - Vector2(7, 9), Vector2(14, 18)), Color("#f2bd68"))
	draw_rect(Rect2(MODULE - Vector2(12, 11), Vector2(24, 22)), Color("#70c9ba"))
	draw_rect(BEAM, Color("#d45c61"))
	draw_line(BEAM.position + Vector2(9, 0), BEAM.end - Vector2(9, 0), Color("#ffd2a2"), 2.0)
	var dummy_color := Color("#cca766")
	if dummy_warning:
		if dummy_kickable:
			dummy_color = Color("#7cf0aa")
		elif dummy_heavy:
			dummy_color = Color("#b18aff")
		else:
			dummy_color = Color("#ff815e")
		var time_to_swing := 0.85 if dummy_heavy else 0.42
		draw_rect(Rect2(DUMMY - Vector2(22, 28), Vector2(44.0 * dummy_clock / time_to_swing, 3)), dummy_color)
	draw_rect(Rect2(DUMMY - Vector2(13, 18), Vector2(26, 36)), dummy_color)
	for pad in TELEPORT_PADS:
		draw_rect(Rect2(pad - Vector2(19, 7), Vector2(38, 7)), Color("#8971e5"))
	for coin in coins:
		draw_circle(coin, 7.0, Color("#ffcc58"))
		draw_circle(coin, 3.0, Color("#895c32"))
	if impact_left > 0.0:
		var alpha := impact_left / 0.13
		var burst := Color(impact_color, alpha)
		for i in range(6):
			var direction := Vector2.from_angle(TAU * i / 6.0)
			draw_line(DUMMY + direction * (11.0 - alpha * 5.0), DUMMY + direction * (28.0 - alpha * 9.0), burst, 2.0, true)
	draw_room_door(HEGEMOL_GATE, "E  Hegemol")

func talisman_anchor() -> Vector2:
	return DUMMY

func draw_talisman() -> void:
	var target := talisman_anchor()
	if talisman_flash > 0.0:
		var frames := player.visual.sprite_frames
		var frame_count := frames.get_frame_count(TALISMAN_EXPLOSION)
		var elapsed := player.animation_duration(TALISMAN_EXPLOSION) - talisman_flash
		var frame_time := 1.0 / frames.get_animation_speed(TALISMAN_EXPLOSION)
		var index := 0
		while index < frame_count - 1:
			var duration := frames.get_frame_duration(TALISMAN_EXPLOSION, index) * frame_time
			if elapsed < duration:
				break
			elapsed -= duration
			index += 1
		var explosion := frames.get_frame_texture(TALISMAN_EXPLOSION, index)
		var size := explosion.get_size()
		size *= 256.0 / maxf(size.x, size.y)
		talisman_overlay.draw_texture_rect(explosion, Rect2(target - size * 0.5, size), false, Color.WHITE)
