extends Control

const FOCUS_COLOR := Color(0.63, 0.87, 1.0)
const HEALTH_COLOR := Color(1.0, 0.91, 0.79)
const MUTED_COLOR := Color(0.75, 0.81, 0.89)
const SHADE := Color(0.02, 0.03, 0.055, 0.64)
const CLEAR_SHADE := Color(0.02, 0.03, 0.055, 0.0)
const HEALTH_PETAL := [Vector2(0, -11), Vector2(9, -4), Vector2(8, 4), Vector2(0, 10), Vector2(-8, 4), Vector2(-9, -4)]
var health := 0
var max_health := 1
var focus := 0
var max_focus := 0
var focus_alpha := 1.0
var focus_target_alpha := 1.0
var required_focus := 0
var warning_remaining := 0.0
var mode_notice := ""
var mode_notice_remaining := 0.0
var damage_flash := 0.0
var motes: Array[Dictionary] = []


func _ready() -> void:
	position = Vector2(8, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func update_health(current: int, maximum: int) -> void:
	if current < health:
		damage_flash = 0.32
		set_process(true)
	health = current
	max_health = maxi(1, maximum)
	queue_redraw()


func update_focus(current: int, maximum: int) -> void:
	if max_focus > 0 and current != focus:
		var gaining := current > focus
		for slot in range(mini(current, focus), maxi(current, focus)):
			for index in 7:
				var angle := TAU * float(index) / 7.0
				var color := FOCUS_COLOR if gaining else Color(0.43, 0.60, 0.98)
				var speed := (22.0 if gaining else 38.0) + 8.0 * (index % 3)
				motes.append({"origin": _pip_position(slot), "velocity": Vector2.from_angle(angle) * speed, "age": 0.0, "color": color})
		set_process(true)
	focus = current
	max_focus = maximum
	if focus >= required_focus:
		warning_remaining = 0.0
	queue_redraw()


func show_focus_needed(required: int) -> void:
	required_focus = required
	warning_remaining = 0.8
	set_process(true)
	queue_redraw()


func show_low_health_mode(enabled: bool, bonus_percent: int) -> void:
	if not enabled:
		mode_notice = "Modo rápido desligado"
	elif bonus_percent > 0:
		mode_notice = "Modo rápido +%d%%" % bonus_percent
	else:
		mode_notice = "Modo rápido a partir de 5 máscaras"
	mode_notice_remaining = 1.6
	set_process(true)
	queue_redraw()


func show_flow_mode(enabled: bool) -> void:
	focus_target_alpha = 0.0 if enabled else 1.0
	if enabled:
		warning_remaining = 0.0
	mode_notice = "Modo fluxo ativado" if enabled else "Modo fluxo desligado"
	mode_notice_remaining = 1.6
	set_process(true)
	queue_redraw()


func show_flow_echo_mode(enabled: bool) -> void:
	mode_notice = "Eco de combate" if enabled else "Eco de combate desligado"
	mode_notice_remaining = 1.6
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	focus_alpha = move_toward(focus_alpha, focus_target_alpha, 5.5 * delta)
	damage_flash = maxf(0.0, damage_flash - delta)
	warning_remaining = maxf(0.0, warning_remaining - delta)
	mode_notice_remaining = maxf(0.0, mode_notice_remaining - delta)
	for index in range(motes.size() - 1, -1, -1):
		motes[index].age += delta
		if motes[index].age >= 0.38:
			motes.remove_at(index)
	if motes.is_empty() and damage_flash <= 0.0 and warning_remaining <= 0.0 and mode_notice_remaining <= 0.0 and focus_alpha == focus_target_alpha:
		set_process(false)
	queue_redraw()


func _pip_position(index: int) -> Vector2:
	return Vector2(95 + index * 37, 71)


func _draw_backdrop() -> void:
	var center_top_left := Vector2(37, 19)
	var center_top_right := Vector2(324, 19)
	var center_bottom_left := Vector2(37, 85)
	var center_bottom_right := Vector2(324, 85)
	var colors := PackedColorArray([CLEAR_SHADE, CLEAR_SHADE, SHADE, SHADE])
	draw_rect(Rect2(center_top_left, center_bottom_right - center_top_left), SHADE)
	draw_polygon(PackedVector2Array([Vector2(24, 0), Vector2(337, 0), center_top_right, center_top_left]), colors)
	draw_polygon(PackedVector2Array([Vector2(337, 103), Vector2(24, 103), center_bottom_left, center_bottom_right]), colors)
	draw_polygon(PackedVector2Array([Vector2(0, 52), Vector2(24, 0), center_top_left, center_bottom_left]), colors)
	draw_polygon(PackedVector2Array([Vector2(361, 52), Vector2(337, 103), center_bottom_right, center_top_right]), colors)
	draw_polygon(PackedVector2Array([Vector2(24, 103), Vector2(0, 52), center_bottom_left]), PackedColorArray([CLEAR_SHADE, CLEAR_SHADE, SHADE]))
	draw_polygon(PackedVector2Array([Vector2(337, 0), Vector2(361, 52), center_top_right]), PackedColorArray([CLEAR_SHADE, CLEAR_SHADE, SHADE]))


func _draw_health() -> void:
	var hp_color := HEALTH_COLOR.lerp(Color(1.0, 0.40, 0.43), damage_flash / 0.32)
	var slots := mini(max_health, 10)
	var filled_slots := float(health) / max_health * slots
	for index in slots:
		var center := Vector2(76 + index * 24, 32)
		var petal := PackedVector2Array()
		for point: Vector2 in HEALTH_PETAL:
			petal.append(center + point)
		var fill := clampf(filled_slots - index, 0.0, 1.0)
		draw_colored_polygon(petal, Color(0.16, 0.19, 0.25, 0.9).lerp(hp_color, fill))
		petal.append(petal[0])
		draw_polyline(petal, Color(0.70, 0.64, 0.59, 0.9), 1.2, true)


func _draw_focus(font: Font) -> void:
	if focus_alpha == 0.0:
		return
	draw_string(font, Vector2(24, 77), "Focus", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(MUTED_COLOR, focus_alpha))
	draw_string(font, Vector2(296, 77), "%d/%d" % [focus, max_focus], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(FOCUS_COLOR, focus_alpha))
	for index in max_focus:
		var center := _pip_position(index)
		var diamond := PackedVector2Array([center + Vector2.UP * 13, center + Vector2.RIGHT * 10, center + Vector2.DOWN * 13, center + Vector2.LEFT * 10])
		draw_colored_polygon(diamond, Color(FOCUS_COLOR, focus_alpha) if index < focus else Color(0.12, 0.19, 0.29, focus_alpha))
		if index < focus:
			draw_colored_polygon(PackedVector2Array([diamond[0], diamond[1], diamond[2], center + Vector2(2, 0)]), Color(0.28, 0.61, 0.87, focus_alpha))
		diamond.append(diamond[0])
		draw_polyline(diamond, Color(0.43, 0.60, 0.78, focus_alpha), 1.0, true)
	for mote in motes:
		var color: Color = mote.color
		color.a = (1.0 - float(mote.age) / 0.38) * focus_alpha
		draw_circle(mote.origin + mote.velocity * mote.age, 2.0, color, true, -1.0, true)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	_draw_backdrop()
	_draw_health()
	draw_string(font, Vector2(24, 38), "HP", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, MUTED_COLOR)
	_draw_focus(font)
	if warning_remaining > 0.0:
		draw_string_outline(font, Vector2(24, 118), "Need %d Focus" % required_focus, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0.02, 0.03, 0.06))
		draw_string(font, Vector2(24, 118), "Need %d Focus" % required_focus, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.76, 0.55))
	elif mode_notice_remaining > 0.0:
		draw_string_outline(font, Vector2(24, 118), mode_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0.02, 0.03, 0.06))
		draw_string(font, Vector2(24, 118), mode_notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, FOCUS_COLOR)
