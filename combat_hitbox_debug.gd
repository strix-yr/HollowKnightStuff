extends Node2D

const GroundWave = preload("res://ground_wave.gd")
const ACTOR_GROUPS := [&"player", &"enemy", &"boss", &"knight", &"combat_debug_target"]
const BODY := Color(0.26, 0.8, 1.0)
const HURTBOX := Color(0.45, 1.0, 0.56)
const ATTACK := Color(1.0, 0.31, 0.39)
const PROJECTILE := Color(1.0, 0.73, 0.31)
const CONTACT := Color(0.92, 0.48, 1.0)

var enabled := false
var impacts: Array[Dictionary] = []


func _ready() -> void:
	top_level = true
	z_as_relative = false
	z_index = 100
	set_process(false)


func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if key == KEY_U:
		enabled = not enabled
		set_process(enabled)
		if not enabled:
			impacts.clear()
		queue_redraw()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	for index in range(impacts.size() - 1, -1, -1):
		impacts[index].remaining -= delta
		if impacts[index].remaining <= 0.0:
			impacts.remove_at(index)
	queue_redraw()


func mark_impact(shape: Shape2D, world_transform: Transform2D) -> void:
	if enabled:
		impacts.append({"shape": shape, "transform": world_transform, "remaining": 0.14})


func _draw() -> void:
	if not enabled:
		return
	var drawn := {}
	for group in ACTOR_GROUPS:
		for fighter in get_tree().get_nodes_in_group(group):
			if not fighter is Node2D or fighter.is_queued_for_deletion() or drawn.has(fighter):
				continue
			drawn[fighter] = true
			_draw_fighter(fighter)
	for wave in get_tree().get_nodes_in_group(GroundWave.THREAT_GROUP):
		if wave.is_queued_for_deletion():
			continue
		if wave is GroundWave:
			_draw_ground_wave(wave)
		elif wave is Area2D:
			draw_area_shapes(wave, PROJECTILE)
	for impact in impacts:
		draw_shape(impact.shape, impact.transform, ATTACK)


func _draw_fighter(fighter: Node2D) -> void:
	var body := fighter.get_node_or_null("Body") as CollisionShape2D
	if body == null:
		for node in fighter.get_children():
			if node is CollisionShape2D:
				draw_collision(node, HURTBOX if fighter is Area2D else BODY)
			elif node is CollisionPolygon2D and not node.disabled:
				_draw_outline(node.polygon, node.global_transform, BODY)
	else:
		draw_collision(body, BODY)
	var hurtbox := fighter.get_node_or_null("Hurtbox") as Area2D
	if hurtbox != null:
		draw_area_shapes(hurtbox, HURTBOX)
	if fighter.has_method(&"parry_strike_shapes"):
		for hitbox in fighter.parry_strike_shapes():
			draw_collision(hitbox, ATTACK, true)
	if fighter.has_method(&"draw_extra_combat_hitboxes"):
		fighter.draw_extra_combat_hitboxes(self)


func draw_collision(hitbox: CollisionShape2D, color: Color, include_pending := false) -> void:
	if is_instance_valid(hitbox) and hitbox.shape != null and (include_pending or not hitbox.disabled):
		draw_shape(hitbox.shape, hitbox.global_transform, color)


func draw_area_shapes(area: Area2D, color: Color) -> void:
	if not is_instance_valid(area):
		return
	for node in area.get_children():
		if node is CollisionShape2D:
			draw_collision(node, color)
		elif node is CollisionPolygon2D and not node.disabled:
			_draw_outline(node.polygon, node.global_transform, color)


func draw_shape(shape: Shape2D, world_transform: Transform2D, color: Color) -> void:
	if shape is RectangleShape2D:
		draw_bounds(shape.get_rect(), world_transform, color)
	elif shape is CapsuleShape2D or shape is CircleShape2D:
		var points := PackedVector2Array()
		var radius: float = shape.radius
		var extension: float = (shape.height * 0.5 - radius) if shape is CapsuleShape2D else 0.0
		for i in 40:
			var point := Vector2.from_angle(TAU * float(i) / 40.0)
			points.append(point * radius + Vector2(0.0, extension if i < 20 else -extension))
		_draw_outline(points, world_transform, color)
	elif shape is ConvexPolygonShape2D:
		_draw_outline(shape.points, world_transform, color)
	elif shape is ConcavePolygonShape2D:
		draw_multiline(world_transform * shape.segments, color, 1.4, true)
	elif shape is SegmentShape2D:
		draw_line(world_transform * shape.a, world_transform * shape.b, color, 1.4, true)


func draw_bounds(bounds: Rect2, world_transform: Transform2D, color: Color) -> void:
	_draw_outline(PackedVector2Array([
		bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y),
	]), world_transform, color)


func _draw_ground_wave(wave: GroundWave) -> void:
	if not wave.can_hit():
		return
	var plume_width := wave.current_plume_width()
	for index in GroundWave.PLUME_PROFILE.size():
		var center := wave.plume_offset(index)
		var height := wave.plume_height(index)
		if height <= 1.0:
			continue
		for streak in 4:
			var outline := wave.streak_outline(center, plume_width, height, streak)
			if not wave.heavy:
				_draw_outline(outline, wave.global_transform, PROJECTILE)
				continue
			var top := outline[2].y * GroundWave.HEAVY_DAMAGE_HEIGHT_RATIO
			var left := center - plume_width
			var right := center + plume_width
			var damage_box := PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right, 0.0), Vector2(left, 0.0)])
			for clipped in Geometry2D.intersect_polygons(outline, damage_box):
				_draw_outline(clipped, wave.global_transform, PROJECTILE)


func _draw_outline(points: PackedVector2Array, world_transform: Transform2D, color: Color) -> void:
	if points.size() < 3:
		return
	var outline := world_transform * points
	draw_colored_polygon(outline, Color(color, 0.13))
	outline.append(outline[0])
	draw_polyline(outline, color, 1.4, true)
