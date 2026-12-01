extends CanvasLayer

@onready var arena = get_parent()
@onready var phantom = arena.get_node("Phantom")
@onready var arena_camera = arena.get_node("ArenaCamera")

var overlay: ColorRect
var phase_button: Button
var return_button: Button
var recital_button: Button
var camera_button: Button
var night_button: Button
var was_paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay = ColorRect.new()
	overlay.color = Color(0.018, 0.024, 0.044, 0.57)
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 360.0
	panel.add_theme_stylebox_override("panel", panel_style(Color("111622"), Color("665c50"), 13, 16))
	center.add_child(panel)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 7)
	panel.add_child(options)

	var header := HBoxContainer.new()
	options.add_child(header)
	var title := Label.new()
	title.text = "Arena controls"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("efe4ce"))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.tooltip_text = "Close arena controls"
	close_button.custom_minimum_size = Vector2(36.0, 36.0)
	style_button(close_button)
	header.add_child(close_button)
	close_button.pressed.connect(set_menu_open.bind(false))
	options.add_child(HSeparator.new())

	phase_button = add_action(options, "Start phase 2", phantom.start_debug_phase_two)
	return_button = add_action(options, "Return Phantom to the organ", phantom.return_to_organ)
	recital_button = add_action(options, "Start organ recital", phantom.toggle_organ_recital)
	camera_button = add_action(options, "Show the whole arena", arena_camera.toggle_full_arena_view)
	night_button = add_action(options, "Switch to night", arena.toggle_night_mode)
	overlay.hide()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_1, KEY_KP_1] or (overlay.visible and event.keycode == KEY_ESCAPE):
		set_menu_open(not overlay.visible)
		get_viewport().set_input_as_handled()

func set_menu_open(open: bool) -> void:
	if open == overlay.visible:
		return
	if open:
		was_paused = get_tree().paused
		refresh_actions()
		overlay.show()
		get_tree().paused = true
		night_button.grab_focus()
	else:
		overlay.hide()
		get_tree().paused = was_paused

func refresh_actions() -> void:
	var alive: bool = phantom.health > 0
	phase_button.disabled = not alive or phantom.organ_recital or phantom.phase_two
	phase_button.text = "Phase 2 active" if phantom.phase_two else "Start phase 2"
	return_button.disabled = not alive or phantom.organ_recital or phantom.action in ["Organ Playing", "Organ Return"]
	recital_button.disabled = not alive and phantom.action != "Organ Playing"
	recital_button.text = "End organ recital" if phantom.organ_recital else "Start organ recital"
	camera_button.text = "Return to combat camera" if arena_camera.full_arena_view else "Show the whole arena"
	night_button.text = "Switch to daytime" if arena.night_mode else "Switch to night"

func add_action(parent: VBoxContainer, label_text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 40.0
	style_button(button)
	parent.add_child(button)
	button.pressed.connect(func() -> void:
		set_menu_open(false)
		action.call())
	return button

func style_button(button: Button) -> void:
	button.add_theme_color_override("font_color", Color("e8e3db"))
	button.add_theme_color_override("font_disabled_color", Color("888a96"))
	button.add_theme_stylebox_override("normal", panel_style(Color("1c2534"), Color("3c4656"), 6, 12))
	button.add_theme_stylebox_override("hover", panel_style(Color("29374b"), Color("998674"), 6, 12))
	button.add_theme_stylebox_override("pressed", panel_style(Color("333c4e"), Color("cdb58c"), 6, 12))
	button.add_theme_stylebox_override("disabled", panel_style(Color("141b27"), Color("2a3444"), 6, 12))
	var focus := panel_style(Color.TRANSPARENT, Color("b8a17e"), 6, 12)
	button.add_theme_stylebox_override("focus", focus)

func panel_style(background: Color, border: Color, radius: int, padding: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding if side in [SIDE_LEFT, SIDE_RIGHT] or radius > 8 else 4.0)
	return style
