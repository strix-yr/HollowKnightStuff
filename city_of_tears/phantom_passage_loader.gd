extends CanvasLayer

const PASSAGE_META := &"phantom_passage"


func travel(destination: String, origin: String, passage: Dictionary) -> void:
	layer = 90
	var black := ColorRect.new()
	black.color = Color("#080a10")
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tree := get_tree()
	tree.set_meta(PASSAGE_META, passage)
	tree.unload_current_scene()
	# Let the old scene and its resources go before loading the next PackedScene.
	await tree.process_frame
	await tree.process_frame
	var error := tree.change_scene_to_file(destination)
	if error != OK:
		tree.remove_meta(PASSAGE_META)
		push_error("Could not open passage to %s: %s" % [destination, error_string(error)])
		error = tree.change_scene_to_file(origin)
		if error != OK:
			queue_free()
			return
	await tree.scene_changed
	queue_free()
