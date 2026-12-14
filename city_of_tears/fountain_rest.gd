extends CanvasLayer

const Loadout := preload("res://zemer_loadout.gd")
const ATTACK_EDGE_FADE := preload("res://zemer_attack_fade.gdshader")
const INK := Color("#f2e8da")
const GOLD := Color("#e1bb80")
const DIM := Color("#b1b5c9")
const NIGHT := Color("#141824")
const FOUNTAIN := Vector2(33, 291)

var player: CharacterBody2D
var prompt: Label
var overlay: Control
var body: VBoxContainer
var status: Label
var tabs: HBoxContainer
var draft
var active_tab := 0
var rebinding := 0
var was_paused := false
var preview_sprite: TextureRect
var preview_title: Label
var preview_details: Label
var preview_frames: SpriteFrames
var preview_clip: StringName
var preview_frame := 0
var preview_time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 35
	prompt = Label.new()
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.text = "W   ·   Rest at the fountain"
	prompt.add_theme_color_override("font_color", INK)
	prompt.add_theme_color_override("font_outline_color", Color("#11131c"))
	prompt.add_theme_constant_override("outline_size", 7)
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -200
	prompt.offset_right = 200
	prompt.offset_top = -100
	prompt.offset_bottom = -70
	prompt.hide()

	overlay = Control.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.024, 0.031, 0.055, 0.87)
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.custom_minimum_size = Vector2(720, 495)
	card.add_theme_stylebox_override("panel", box(NIGHT, Color("#55536a"), 24))
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	card.add_child(layout)
	var title := label("Fountain Rest", 33, INK)
	layout.add_child(title)
	layout.add_child(label("City of Tears", 15, GOLD))

	tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	layout.add_child(tabs)
	for index in 3:
		var tab := button(["Abilities", "Controls", "Companion"][index])
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(select_tab.bind(index))
		tabs.add_child(tab)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 230
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	status = label("", 14, DIM)
	layout.add_child(status)
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 8)
	layout.add_child(footer)
	var cancel := button("Cancel")
	footer.add_child(cancel)
	cancel.pressed.connect(close)
	var confirm := button("Save and stand")
	footer.add_child(confirm)
	confirm.pressed.connect(save_and_close)
	overlay.hide()


func _process(delta: float) -> void:
	prompt.visible = not overlay.visible and can_rest()
	if overlay.visible and active_tab == 0 and preview_frames != null:
		_update_preview(delta)


func can_rest() -> bool:
	if not is_instance_valid(player) or player.dead or player.ai_enabled or not player.controls_enabled:
		return false
	var feet_y: float = player.global_position.y + player._nail_body_bottom_extent()
	return player.is_on_floor() and absf(player.position.x - FOUNTAIN.x) <= 90.0 and absf(feet_y - FOUNTAIN.y) <= 45.0 and player.state == player.MoveState.FREE


func _input(event: InputEvent) -> void:
	if not is_instance_valid(overlay) or not event.is_pressed() or event.is_echo():
		return
	var key := Loadout.event_button(event)
	if key == 0:
		return
	if not overlay.visible:
		if key == KEY_W and can_rest():
			open()
			get_viewport().set_input_as_handled()
		return
	if rebinding != 0:
		if key != KEY_ESCAPE and key not in [KEY_W, KEY_8, KEY_9, KEY_0, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
			draft.rebind(rebinding, key)
		elif key != KEY_ESCAPE:
			status.text = "That key is reserved. Press another key or Esc."
			get_viewport().set_input_as_handled()
			return
		rebinding = 0
		select_tab(active_tab)
		get_viewport().set_input_as_handled()
	elif key == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	draft = player.rest_loadout.duplicate_loadout()
	was_paused = get_tree().paused
	get_tree().paused = true
	prompt.hide()
	overlay.show()
	select_tab(0)


func close() -> void:
	rebinding = 0
	overlay.hide()
	get_tree().paused = was_paused


func save_and_close() -> void:
	if draft.save() != OK:
		status.text = "Could not save the loadout."
		return
	player.apply_rest_loadout(draft)
	close()


func select_tab(index: int) -> void:
	active_tab = index
	rebinding = 0
	preview_frames = null
	for i in tabs.get_child_count():
		tabs.get_child(i).set_pressed_no_signal(i == index)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	status.text = ""
	match index:
		0: build_abilities()
		1: build_controls()
		2: build_companions()


func build_abilities() -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	body.add_child(columns)
	var slots := VBoxContainer.new()
	slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots.add_theme_constant_override("separation", 7)
	columns.add_child(slots)

	var preview := PanelContainer.new()
	preview.custom_minimum_size.x = 238.0
	preview.add_theme_stylebox_override("panel", box(Color("#101420"), Color("#424860"), 10))
	columns.add_child(preview)
	var art := VBoxContainer.new()
	preview.add_child(art)
	preview_title = label("", 17, GOLD)
	art.add_child(preview_title)
	preview_sprite = TextureRect.new()
	preview_sprite.custom_minimum_size = Vector2(214.0, 143.0)
	preview_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_sprite.modulate.a = 0.76
	var material := ShaderMaterial.new()
	material.shader = ATTACK_EDGE_FADE
	preview_sprite.material = material
	art.add_child(preview_sprite)
	preview_sprite.resized.connect(_size_preview_fade)
	preview_details = label("", 13, DIM)
	preview_details.custom_minimum_size.x = 0.0
	preview_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	art.add_child(preview_details)

	for slot in Loadout.SLOTS:
		var details: Array = Loadout.SLOTS[slot]
		var available: Array = details[1]
		var row := HBoxContainer.new()
		slots.add_child(row)
		var caption := label("%s   ·   %s" % [_slot_binding(slot), details[0]], 15, GOLD)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(caption)
		var pick := OptionButton.new()
		pick.custom_minimum_size.x = 170
		style_button(pick)
		row.add_child(pick)
		for move: String in available:
			pick.add_item(Loadout.MOVES[move][0])
		pick.select(available.find(draft.equipped[slot]))
		pick.item_selected.connect(func(which: int) -> void:
			draft.equipped[slot] = available[which]
			_show_ability_preview(slot)
		)
		pick.mouse_entered.connect(_show_ability_preview.bind(slot))
		pick.focus_entered.connect(_show_ability_preview.bind(slot))
	_show_ability_preview(KEY_F)
	status.text = "Up uses W or ↑. Down uses your Down / pogo binding or ↓."


func _slot_binding(slot: Variant) -> String:
	if slot is int:
		return Loadout.key_label(draft.binding(slot))
	if slot == Loadout.F_UP:
		return "↑ + %s" % Loadout.key_label(draft.binding(KEY_F))
	if slot == Loadout.F_DOWN:
		return "↓ + %s" % Loadout.key_label(draft.binding(KEY_F))
	return Loadout.key_label(draft.binding(slot))


func _show_ability_preview(slot: Variant) -> void:
	var move: String = draft.equipped[slot]
	preview_title.text = Loadout.MOVES[move][0]
	preview_details.text = move_text(move)
	var animation: Dictionary = player.loadout_preview(StringName(move))
	preview_frames = animation.get("frames") as SpriteFrames
	preview_clip = animation.get("clip", &"")
	preview_frame = 0
	preview_time = 0.0
	preview_sprite.texture = preview_frames.get_frame_texture(preview_clip, 0) if preview_frames != null else null


func _size_preview_fade() -> void:
	var material := preview_sprite.material as ShaderMaterial
	material.set_shader_parameter("draw_size", preview_sprite.size)
	material.set_shader_parameter("draw_center", preview_sprite.size * 0.5)


func _update_preview(delta: float) -> void:
	var frame_count := preview_frames.get_frame_count(preview_clip)
	var speed := clampf(preview_frames.get_animation_speed(preview_clip), 1.0, 16.0)
	var hold := 0.32 if preview_frame == frame_count - 1 else 0.0
	var duration := preview_frames.get_frame_duration(preview_clip, preview_frame) / speed + hold
	preview_time += delta
	if preview_time >= duration:
		preview_time = 0.0
		preview_frame = (preview_frame + 1) % frame_count
		preview_sprite.texture = preview_frames.get_frame_texture(preview_clip, preview_frame)


func move_text(move: String) -> String:
	var focus: int = player.loadout_focus_cost(move)
	return "%s   ·   %s" % [Loadout.MOVES[move][1], "%d focus" % focus if focus > 0 else "Free"]


func build_controls() -> void:
	status.text = "Select a binding, then press a key or mouse button. Conflicts swap bindings."
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 7)
	body.add_child(grid)
	for action: int in Loadout.CONTROLS:
		var binding_button := button("%s    ·    %s" % [Loadout.CONTROLS[action], Loadout.key_label(draft.binding(action))])
		binding_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(binding_button)
		binding_button.pressed.connect(func() -> void:
			rebinding = action
			status.text = "Press a new binding for %s. Esc cancels." % Loadout.CONTROLS[action]
		)
	var reset := button("Reset controls")
	body.add_child(reset)
	reset.pressed.connect(func() -> void:
		draft.bindings.clear()
		select_tab(active_tab)
	)


func build_companions() -> void:
	var group := ButtonGroup.new()
	for type: String in ["echo", "reflection"]:
		var card := PanelContainer.new()
		var outline := GOLD.darkened(0.45) if draft.companion == type else Color("#424860")
		card.add_theme_stylebox_override("panel", box(Color("#1c2233"), outline, 12))
		body.add_child(card)
		var stack := VBoxContainer.new()
		card.add_child(stack)
		var pick := button("Echo   ·   Guard" if type == "echo" else "Reflection   ·   Pursuit")
		pick.toggle_mode = true
		pick.button_group = group
		pick.button_pressed = draft.companion == type
		stack.add_child(pick)
		var text := "Intervenes against some incoming hits, or advances with a cut after a clean opening." if type == "echo" else "Stalks the enemy independently, appearing above them for a single attack. Offers no protection."
		var description := label(text, 14, DIM)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(description)
		pick.pressed.connect(func() -> void:
			draft.companion = type
			select_tab(active_tab)
		)
	status.text = "You can switch companions at the fountain in this test build."


func label(value: String, size: int, color: Color) -> Label:
	var item := Label.new()
	item.text = value
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	return item


func button(value: String) -> Button:
	var item := Button.new()
	item.text = value
	style_button(item)
	return item


func style_button(item: Button) -> void:
	item.add_theme_color_override("font_color", INK)
	item.add_theme_color_override("font_pressed_color", GOLD)
	item.add_theme_font_size_override("font_size", 15)
	item.add_theme_stylebox_override("normal", box(Color("#202739"), Color("#414962"), 8))
	item.add_theme_stylebox_override("hover", box(Color("#303951"), Color("#787b96"), 8))
	item.add_theme_stylebox_override("pressed", box(Color("#322f3b"), GOLD.darkened(0.28), 8))
	var focus := box(Color.TRANSPARENT, GOLD, 8)
	item.add_theme_stylebox_override("focus", focus)


func box(fill: Color, border: Color, margin: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		style.set_content_margin(side, margin)
	return style
