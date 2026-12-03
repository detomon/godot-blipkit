@tool
extends "sequence_editor.gd"


func _draw_values() -> void:
	if not values:
		return

	var editor_scale := EditorInterface.get_editor_scale()
	var envelope_point_color := _theme_cache.get_color(&"envelope_point_color")
	var envelope_point_size := _theme_cache.get_constant(&"envelope_point_size", editor_scale)
	var envelope_line_color := _theme_cache.get_color(&"envelope_line_color")
	var envelope_line_width := _theme_cache.get_constant(&"envelope_line_width", editor_scale)
	var value_count := len(values)
	var point_rect := Rect2(Vector2.ZERO, Vector2(envelope_point_size, envelope_point_size))
	var point_offset := Vector2.ONE * (envelope_point_size * -0.5)

	var line_segments := PackedVector2Array()
	line_segments.resize(value_count * 2)

	var n := 0
	var offset := 0

	for i in value_count - 1:
		var value := values[i]
		var next_value := values[i + 1]
		offset += int(value.x)
		value.x = offset
		next_value.x += value.x

		line_segments[n] = _grid_transform * value
		line_segments[n + 1] = _grid_transform * next_value
		n += 2

	draw_multiline(line_segments, envelope_line_color, envelope_line_width, true)

	offset = 0
	for i in value_count:
		var value := values[i]
		offset += int(value.x)
		value.x = offset

		point_rect.position = _grid_transform * value + point_offset
		draw_rect(point_rect, envelope_point_color)


func _edit(mouse_position: Vector2) -> void:
	var grid_point := _get_snapped_value_from_mouse(mouse_position)

	match _edit_type:
		HandleType.POINTS:
			if not values:
				return

			var index := clampi(snappedi(grid_point.x, 1), 0, len(values) - 1)
			if is_equal_approx(grid_point.y, values[index].y):
				return

			values[index].y = grid_point.y
			queue_redraw()

		_:
			super(mouse_position)
