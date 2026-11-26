extends Node2D

const IMPACT_SHADER := preload("res://city_of_tears/rain_impacts.gdshader")


func _ready() -> void:
	var impact_material := ShaderMaterial.new()
	impact_material.shader = IMPACT_SHADER
	var street: CollisionPolygon2D = $"../CityGround/WalkableSurface"
	var left := street.to_global(street.polygon[0])
	var right := street.to_global(street.polygon[1])
	_add_surface(left, right.x - left.x, impact_material)
	for child in $"../SummitAscent".get_children():
		_add_deck(child.get_node_or_null("Deck") as CollisionShape2D, impact_material)
	_add_deck($"../SummitAscent/HegemolArena/HallFloor/WalkableDeck", impact_material)


func _add_deck(deck: CollisionShape2D, impact_material: ShaderMaterial) -> void:
	if deck != null:
		var bounds := deck.shape.get_rect()
		_add_surface(deck.to_global(bounds.position), bounds.size.x, impact_material)


func _add_surface(start: Vector2, width: float, impact_material: ShaderMaterial) -> void:
	var strip := Polygon2D.new()
	strip.polygon = PackedVector2Array([Vector2(0, -9), Vector2(width, -9), Vector2(width, 2), Vector2(0, 2)])
	strip.material = impact_material
	add_child(strip)
	strip.global_position = start
