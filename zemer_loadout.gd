extends RefCounted

const SAVE_PATH := "user://zemer_loadout.cfg"
const F_UP := &"f_up"
const F_DOWN := &"f_down"
const MAIN_ABILITIES := ["estocada", "hypercut", "throw_nail", "large_wave", "large_wave_dive", "counter", "long_combo"]
const SLOTS := {
	KEY_F: ["Main ability", MAIN_ABILITIES],
	F_UP: ["Up variant", MAIN_ABILITIES],
	F_DOWN: ["Down variant", MAIN_ABILITIES],
	KEY_E: ["Quick ability", ["small_wave", "air_wave_dive", "primary_slash", "thrust", "slam", "petal_guard"]],
	KEY_R: ["Movement attack", ["dashingattacks", "aerial_combo", "air_cut_dive", "air_cut_chase", "hyper_dash", "air_kick", "spinattack"]],
}
const MOVES := {
	"estocada": ["Estocada", "Drive the blade forward in a long thrust."],
	"hypercut": ["Hypercut", "Wind up a heavy cut for a clear opening."],
	"throw_nail": ["Nail Throw", "Throw the nail, then use this slot again to teleport to it."],
	"large_wave": ["Great Wave", "Send a wide blade wave across the arena."],
	"large_wave_dive": ["Great Wave Dive", "Descend and release a wide wave on landing."],
	"air_wave_dive": ["Quick Wave Dive", "Descend and release a small wave on landing."],
	"air_cut_chase": ["Chasing Cut", "Close in with an aerial cut."],
	"counter": ["Counter", "Wait for an incoming strike and turn it back."],
	"long_combo": ["Long Combo", "Commit to a longer sequence of cuts."],
	"small_wave": ["Quick Wave", "Send a small wave from the ground or air."],
	"primary_slash": ["Quick Slash", "Draw the blade for a quick close-range cut."],
	"thrust": ["Thrust", "Reach forward with a focused stab."],
	"slam": ["Ground Slam", "Strike the floor and send out a shockwave."],
	"petal_guard": ["Petal Guard", "Surround yourself with cutting petals."],
	"dashingattacks": ["Dash Slash", "Cover ground with a forward attack."],
	"aerial_combo": ["Aerial Combo", "Take the attack into the air."],
	"air_cut_dive": ["Diving Cut", "Rise and dive back down with a strike."],
	"hyper_dash": ["Hyper Dash", "Cut through the arena in a series of passes."],
	"air_kick": ["Air Kick", "Lunge toward the floor with a kick."],
	"spinattack": ["Spinning Cut", "Cut on both sides at close range."],
}
const CONTROLS := {
	KEY_F: "Main ability", KEY_E: "Quick ability", KEY_R: "Movement attack",
	KEY_A: "Left", KEY_D: "Right", KEY_S: "Down / pogo",
	KEY_SPACE: "Jump", -MOUSE_BUTTON_LEFT: "Attack", -MOUSE_BUTTON_RIGHT: "Mouse dash",
	KEY_SHIFT: "Dash / backstep", KEY_C: "Heal / recall nail", KEY_Q: "Nail throw / teleport",
	KEY_Z: "Petal Guard", KEY_X: "Vanish", KEY_N: "Vanish mode",
	KEY_H: "Long combo", KEY_K: "Long combo (alternate)", KEY_J: "Spinning cut", KEY_Y: "Air dash",
}

var equipped := {KEY_F: "estocada", F_UP: "counter", F_DOWN: "hypercut", KEY_E: "small_wave", KEY_R: "dashingattacks"}
var bindings := {}
var companion := "echo"

func load_saved() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) == OK:
		for slot in SLOTS:
			var move := str(file.get_value("abilities", str(slot), equipped[slot]))
			if move in SLOTS[slot][1]:
				equipped[slot] = move
		var used := {}
		for action: int in CONTROLS:
			var button := int(file.get_value("controls", str(action), action))
			if button != 0 and not used.has(button):
				used[button] = true
				if button != action:
					bindings[action] = button
		if file.get_value("companion", "type", "echo") == "reflection":
			companion = "reflection"

func duplicate_loadout():
	var copy = get_script().new()
	copy.equipped = equipped.duplicate()
	copy.bindings = bindings.duplicate()
	copy.companion = companion
	return copy

func save() -> Error:
	var file := ConfigFile.new()
	for slot in equipped:
		file.set_value("abilities", str(slot), equipped[slot])
	for action: int in CONTROLS:
		file.set_value("controls", str(action), binding(action))
	file.set_value("companion", "type", companion)
	return file.save(SAVE_PATH)

func ability_for(action: int, up: bool, down: bool) -> StringName:
	var slot: Variant = action
	if action == KEY_F:
		if down:
			slot = F_DOWN
		elif up:
			slot = F_UP
	return StringName(equipped.get(slot, ""))


func binding(action: int) -> int:
	return int(bindings.get(action, action))

func rebind(action: int, button: int) -> void:
	if button == binding(action):
		return
	for other: int in CONTROLS:
		if other != action and binding(other) == button:
			bindings[other] = binding(action)
			break
	bindings[action] = button

func action_for(button: int) -> int:
	for action: int in CONTROLS:
		if binding(action) == button:
			return action
	return 0 if CONTROLS.has(button) else button

func held(action: int) -> bool:
	var button := binding(action)
	return Input.is_physical_key_pressed(button) if button > 0 else Input.is_mouse_button_pressed(-button)

static func event_button(event: InputEvent) -> int:
	if event is InputEventKey:
		return event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
		return -event.button_index
	return 0

static func key_label(button: int) -> String:
	match -button:
		MOUSE_BUTTON_LEFT: return "Left mouse"
		MOUSE_BUTTON_RIGHT: return "Right mouse"
		MOUSE_BUTTON_MIDDLE: return "Middle mouse"
		MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
		MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
	return OS.get_keycode_string(button)
