extends RefCounted

const PROFILE_SAMPLES := 64
const EMISSION_INTERVAL := 0.082
const MAX_DRIFT_CLOUDS := 6
const DRIFT_BLEND_TIME := 0.28
const DRAG := 4.2

class FogPacket:
	var height: float
	var velocity: float
	var radius: float
	var mass: float
	var age := 0.0
	var lateral_offset := 0.0
	var lateral_speed := 0.0
	var wind := 0.0
	var eddy_phase := 0.0
	var drift_age := 0.0
	var cloud: Sprite2D

	func _init(initial_height: float, initial_velocity: float, initial_radius: float, initial_mass: float) -> void:
		height = initial_height
		velocity = initial_velocity
		radius = initial_radius
		mass = initial_mass

var column: Sprite2D
var origin: Vector2
var width: float
var height: float
var floor_deposits: Array[Vector3] = [] # World x, spread, remaining fog mass.
var released_mist := 0.0
var ambient_strength: float
var reach := 0.0
var pressure := 0.0
var packets: Array[FogPacket] = []

var _fog: ShaderMaterial
var _cloud_material: ShaderMaterial
var _gusts := RandomNumberGenerator.new()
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
var _drop: float
var _fall_speed: float
var _emitted_mass := 0.0

func _init(sprite: Sprite2D, mouth: Vector2, pipe_width: float, rise_height: float, floor_drop: float, large: bool) -> void:
	column = sprite
	origin = mouth
	width = pipe_width
	height = rise_height
	_drop = floor_drop
	ambient_strength = 0.39 if large else 0.17
	_launch_speed = clampf(height * 2.15, 220.0, 960.0)
	_fall_speed = -lerpf(47.0, 75.0, smoothstep(0.0, 610.0, _drop))
	_gusts.seed = hash(origin)
	_samples.resize(PROFILE_SAMPLES)
	_spread_samples.resize(PROFILE_SAMPLES)
	_texture = ImageTexture.create_from_image(_profile)
	_fog = column.material as ShaderMaterial
	_fog.set_shader_parameter("pipe_density_profile", _texture)
	_fog.set_shader_parameter("pipe_exhaust", true)
	_fog.set_shader_parameter("pipe_mouth_span", minf(0.21, 43.0 / height))
	_cloud_material = ShaderMaterial.new()
	_cloud_material.shader = _fog.shader
	_cloud_material.set_shader_parameter("local_plume", true)
	_cloud_material.set_shader_parameter("drifting_pipe_mist", true)
	column.modulate.a = 1.0

func move_mouth(point: Vector2) -> void:
	var shift := point - origin
	if shift.is_zero_approx():
		return
	origin = point
	_drop = maxf(0.0, _drop - shift.y)
	column.global_position += shift
	for packet in packets:
		if is_instance_valid(packet.cloud):
			packet.cloud.global_position += shift

func blow(strength: float, duration: float, rapid: bool) -> void:
	_strength = clampf(strength + (0.15 if rapid else 0.0), 0.0, 1.0)
	_note_remaining = maxf(_note_remaining, duration if duration > 0.0 else 0.15)
	# The new breath catches fog already in the path of the pipe. Keep its position
	# and give it momentum again, with the strongest push closest to the mouth.
	for packet in packets:
		var coupling := smoothstep(-packet.radius, 0.0, packet.height)
		coupling *= 1.0 - smoothstep(0.0, height * 0.91, packet.height)
		coupling *= flow_overlap(packet)
		packet.velocity += _launch_speed * 0.37 * _strength * coupling
	_emit_packet()
	_emission_timer = EMISSION_INTERVAL

func step(delta: float, retention: float) -> bool:
	floor_deposits.clear()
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
	released_mist = _emitted_mass * retention
	_emitted_mass = 0.0
	var pooling := smoothstep(0.25, 0.94, retention)
	var drift_speed := lerpf(-6.0, _fall_speed, pooling)

	reach = 0.0
	var motion := 0.0
	var moving_mass := 0.0
	for index in range(packets.size() - 1, -1, -1):
		var packet := packets[index]
		packet.age += delta
		var drifting := is_instance_valid(packet.cloud)
		var in_airflow := 1.0 - smoothstep(_air_front - 38.0, _air_front + 90.0, packet.height)
		var distance_weight := 1.0 - smoothstep(height * 0.48, height * 0.96, packet.height)
		var updraft := pressure * in_airflow * distance_weight * flow_overlap(packet)
		var target_speed := lerpf(drift_speed, _launch_speed, updraft)
		var drag := 1.55 if drifting else DRAG
		packet.velocity = lerpf(packet.velocity, target_speed, 1.0 - exp(-(drag + updraft * 3.0) * delta))
		if packet.velocity > 0.0:
			packet.velocity *= exp(-8.0 * smoothstep(height * 0.64, height * 0.98, packet.height) * delta)
		packet.height += packet.velocity * delta
		var dissipation := lerpf(2.3, 0.075, pooling) if drifting else 0.36
		packet.mass *= exp(-dissipation * delta)
		var above_floor := packet.height + _drop
		var touches_floor := packet.velocity < 0.0 and above_floor <= minf(packet.radius * 0.31, 20.0)
		if touches_floor and pooling > 0.0:
			floor_deposits.append(Vector3(origin.x + packet.lateral_offset, maxf(width, packet.radius), packet.mass * pooling))
		if packet.mass < 0.045 or (touches_floor and pooling > 0.0):
			if drifting:
				packet.cloud.queue_free()
			packets.remove_at(index)
			continue
		if drifting:
			update_cloud(packet, above_floor, delta)
		else:
			packet.radius += (13.0 + absf(packet.velocity) * 0.047) * delta
			if packet.age > 0.085 and (packet.velocity < _launch_speed * 0.33 or packet.height >= height * 0.73):
				if not release_cloud(packet):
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
	var radius := maxf(21.0, width * 0.32)
	var mass := lerpf(0.53, 0.96, _strength)
	_emitted_mass += mass
	packets.append(FogPacket.new(radius * 0.45, _launch_speed * lerpf(0.62, 1.0, _strength), radius,
		mass))

func flow_overlap(packet: FogPacket) -> float:
	if not is_instance_valid(packet.cloud):
		return 1.0
	var core_radius := maxf(28.0, width * 0.62)
	var center_weight := 1.0 - smoothstep(core_radius * 0.45, core_radius + packet.radius * 0.48,
		absf(packet.lateral_offset))
	return center_weight * smoothstep(-packet.radius, 0.0, packet.height)

func release_cloud(packet: FogPacket) -> bool:
	var live_clouds := 0
	var nearest: FogPacket
	var nearest_distance := INF
	for other in packets:
		if not is_instance_valid(other.cloud):
			continue
		live_clouds += 1
		var distance := Vector2(other.lateral_offset, other.height - packet.height).length_squared()
		if distance < nearest_distance:
			nearest = other
			nearest_distance = distance
	if live_clouds >= MAX_DRIFT_CLOUDS:
		nearest.mass = minf(1.38, nearest.mass + packet.mass * 0.30)
		return false

	var cloud := Sprite2D.new()
	cloud.texture = column.texture
	cloud.texture_repeat = column.texture_repeat
	cloud.region_enabled = true
	cloud.region_rect = column.region_rect
	cloud.material = _cloud_material
	cloud.z_as_relative = column.z_as_relative
	cloud.z_index = column.z_index + 1
	cloud.flip_h = _gusts.randf() > 0.5
	cloud.modulate.a = 0.0
	# Share the pipe art's parent so relative Z uses the same reference as the pipe.
	column.get_parent().add_child(cloud)
	column.tree_exiting.connect(cloud.queue_free)
	cloud.global_position = origin - Vector2(0.0, packet.height)
	packet.cloud = cloud
	packet.eddy_phase = _gusts.randf_range(0.0, TAU)
	packet.wind = _gusts.randf_range(13.0, 41.0) * (-1.0 if cloud.flip_h else 1.0)
	packet.lateral_speed = packet.wind * 0.65
	return true

func update_cloud(packet: FogPacket, above_floor: float, delta: float) -> void:
	packet.drift_age += delta
	var eddy := sin(packet.drift_age * 1.65 + packet.eddy_phase)
	var target_wind := packet.wind / (1.0 + packet.drift_age * 0.15) + eddy * 11.0
	packet.lateral_speed = lerpf(packet.lateral_speed, target_wind, 1.0 - exp(-1.3 * delta))
	packet.lateral_offset += packet.lateral_speed * delta
	packet.radius = minf(packet.radius + (5.0 + absf(eddy) * 4.0) * delta, maxf(66.0, width * 0.73))
	var blend := smoothstep(0.0, DRIFT_BLEND_TIME, packet.drift_age)
	var flatten := lerpf(0.57, 1.0, smoothstep(20.0, 120.0, above_floor))
	var size := Vector2(packet.radius * (3.6 + eddy * 0.35), packet.radius * 2.05 * flatten)
	packet.cloud.global_position = origin + Vector2(packet.lateral_offset, -packet.height)
	packet.cloud.scale = size / packet.cloud.region_rect.size
	packet.cloud.rotation = eddy * 0.20 * flatten
	packet.cloud.modulate.a = minf(0.53, packet.mass * 0.47) * blend * lerpf(0.68, 1.0, flatten)

func _update_density_profile() -> void:
	_samples.fill(0.0)
	_spread_samples.fill(0.0)
	var sample_height := height / float(PROFILE_SAMPLES - 1)
	for packet in packets:
		var attached_weight := 1.0 - smoothstep(0.0, DRIFT_BLEND_TIME, packet.drift_age)
		if attached_weight <= 0.0:
			continue
		var first := maxi(0, floori((packet.height - packet.radius) / sample_height))
		var last := mini(PROFILE_SAMPLES - 1, ceili((packet.height + packet.radius) / sample_height))
		var density := packet.mass * sqrt(24.0 / packet.radius) * attached_weight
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
