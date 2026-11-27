extends RefCounted

const PROFILE_SAMPLES := 64
const EMISSION_INTERVAL := 0.082
const MAX_PACKETS := 32
const FALL_SPEED := -154.0
const DRAG := 4.2

class FogPacket:
	var height: float
	var velocity: float
	var radius: float
	var mass: float

	func _init(initial_height: float, initial_velocity: float, initial_radius: float, initial_mass: float) -> void:
		height = initial_height
		velocity = initial_velocity
		radius = initial_radius
		mass = initial_mass

var column: Sprite2D
var origin: Vector2
var width: float
var height: float
var ambient_strength: float
var reach := 0.0
var pressure := 0.0
var packets: Array[FogPacket] = []

var _fog: ShaderMaterial
var _profile := Image.create_empty(1, PROFILE_SAMPLES, false, Image.FORMAT_RG8)
var _texture: ImageTexture
var _samples := PackedFloat32Array()
var _spread_samples := PackedFloat32Array()
var _note_remaining := 0.0
var _emission_timer := 0.0
var _strength := 0.0
var _air_front := 0.0
var _scroll := 0.0
var _launch_speed: float

func _init(sprite: Sprite2D, mouth: Vector2, pipe_width: float, roof_distance: float, large: bool) -> void:
	column = sprite
	origin = mouth
	width = pipe_width
	height = roof_distance
	ambient_strength = 0.39 if large else 0.17
	_launch_speed = clampf(height * 2.55, 500.0, 1900.0)
	_samples.resize(PROFILE_SAMPLES)
	_spread_samples.resize(PROFILE_SAMPLES)
	_texture = ImageTexture.create_from_image(_profile)
	_fog = column.material as ShaderMaterial
	_fog.set_shader_parameter("pipe_density_profile", _texture)
	_fog.set_shader_parameter("pipe_exhaust", true)
	column.modulate.a = 1.0

func blow(strength: float, duration: float, rapid: bool) -> void:
	_strength = clampf(strength + (0.15 if rapid else 0.0), 0.0, 1.0)
	_note_remaining = maxf(_note_remaining, duration if duration > 0.0 else 0.15)
	# The new breath catches fog already in the path of the pipe. Keep its position
	# and give it momentum again, with the strongest push closest to the mouth.
	for packet in packets:
		var coupling := smoothstep(-packet.radius, 0.0, packet.height)
		coupling *= 1.0 - smoothstep(0.0, height * 0.91, packet.height)
		packet.velocity += _launch_speed * 0.37 * _strength * coupling
	_emit_packet()
	_emission_timer = EMISSION_INTERVAL

func step(delta: float) -> bool:
	var sounding := _note_remaining > 0.0
	var target_pressure := _strength if sounding else 0.0
	pressure = lerpf(pressure, target_pressure, 1.0 - exp((-48.0 if sounding else -15.0) * delta))
	if sounding:
		_note_remaining = maxf(0.0, _note_remaining - delta)
		_air_front = minf(height, _air_front + _launch_speed * delta)
		_emission_timer -= delta
		while _emission_timer <= 0.0:
			_emit_packet()
			_emission_timer += EMISSION_INTERVAL
	else:
		_air_front = move_toward(_air_front, 0.0, height * 1.8 * delta)

	reach = 0.0
	var motion := 0.0
	var moving_mass := 0.0
	for index in range(packets.size() - 1, -1, -1):
		var packet := packets[index]
		var in_airflow := 1.0 - smoothstep(_air_front - 38.0, _air_front + 90.0, packet.height)
		var distance_weight := 1.0 - smoothstep(height * 0.22, height * 1.12, packet.height)
		var updraft := pressure * in_airflow * lerpf(0.65, 1.0, distance_weight)
		var target_speed := lerpf(FALL_SPEED, _launch_speed, updraft)
		packet.velocity = lerpf(packet.velocity, target_speed, 1.0 - exp(-(DRAG + updraft * 3.0) * delta))
		packet.height += packet.velocity * delta
		packet.radius += (17.0 + absf(packet.velocity) * 0.063) * delta
		packet.mass *= exp(-0.56 * delta)
		if packet.height - packet.radius > height or packet.height + packet.radius < 0.0 or packet.mass < 0.06:
			packets.remove_at(index)
			continue
		reach = maxf(reach, (packet.height + packet.radius) / height)
		motion += packet.velocity * packet.mass
		moving_mass += packet.mass

	if not sounding and packets.is_empty():
		return false
	var average_velocity := motion / maxf(0.001, moving_mass)
	_scroll += (average_velocity / height * 1.45 + 0.14) * delta
	_fog.set_shader_parameter("jet_scroll", _scroll)
	_fog.set_shader_parameter("jet_floor_glow", pressure)
	_update_density_profile()
	return true

func _emit_packet() -> void:
	if packets.size() >= MAX_PACKETS:
		packets.pop_front()
	var radius := maxf(21.0, width * 0.32)
	packets.append(FogPacket.new(radius * 0.45, _launch_speed * lerpf(0.62, 1.0, _strength), radius,
		lerpf(0.53, 0.96, _strength)))

func _update_density_profile() -> void:
	_samples.fill(0.0)
	_spread_samples.fill(0.0)
	var sample_height := height / float(PROFILE_SAMPLES - 1)
	for packet in packets:
		var first := maxi(0, floori((packet.height - packet.radius) / sample_height))
		var last := mini(PROFILE_SAMPLES - 1, ceili((packet.height + packet.radius) / sample_height))
		var density := packet.mass * sqrt(24.0 / packet.radius)
		var spread := smoothstep(maxf(21.0, width * 0.32), maxf(42.0, width * 0.72), packet.radius)
		for sample in range(first, last + 1):
			var offset := (sample * sample_height - packet.height) / packet.radius
			var contribution := density * maxf(0.0, 1.0 - offset * offset)
			_samples[sample] += contribution
			_spread_samples[sample] += contribution * spread
	for sample in PROFILE_SAMPLES:
		var density := _samples[sample]
		var spread := _spread_samples[sample] / maxf(density, 0.001)
		_profile.set_pixel(0, PROFILE_SAMPLES - 1 - sample, Color(minf(1.0, density), spread, 0.0))
	_texture.update(_profile)
