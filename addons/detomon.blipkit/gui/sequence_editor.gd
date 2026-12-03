@tool
extends Control

enum HandleType {
	NONE,
	POINTS,
	POINT,
	RANGE_START,
	RANGE_END,
	RANGE_CENTER,
}

signal values_changed(new_points: PackedVector2Array, old_points: PackedVector2Array)
signal range_changed(start: int, end: int)

const GRID_STEPS_VERTICAL := 8
const ThemeCache := preload("theme_cache.gd")

@export var values := PackedVector2Array(): set = set_values
@export var value_min := -1.0: set = set_value_min
@export var value_max := +1.0: set = set_value_max

@export_group("Snap", "snap_")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "", PROPERTY_USAGE_DEFAULT) var snap_enable := false
@export var snap_value := 8.0

@export_group("Range", "range_")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "", PROPERTY_USAGE_DEFAULT) var range_enabled := true: set = set_show_range
@export var range_start := 0: set = set_range_start
@export var range_end := 1: set = set_range_end

var _theme_cache := ThemeCache.new()
var _points_prev := PackedVector2Array()
var _grid_transform := Transform2D(): get = _get_grid_transform
var _grid_transform_inv := Transform2D(): get = _get_grid_transform_inv
var _grid_transform_dirty := true
var _edit_type := HandleType.NONE
var _edit_mouse_position := Vector2.ZERO
var _edit_data: Dictionary[StringName, Variant] = {}
var _highlight_type := HandleType.NONE


func _enter_tree() -> void:
	_theme_cache.init(self)
	_theme_cache.update_cache.connect(func () -> void:
		var mono_color := get_theme_color(&"mono_color", &"Editor")
		_theme_cache.set_values({
			grid_padding = 22,
			grid_line_width = 1,
			grid_line_color = ThemeCache.color_with_alpha(mono_color, 0.5),
			grid_line_color_secondary = ThemeCache.color_with_alpha(mono_color, 0.1),
			bar_gap = 1,
			bar_end_width = 4,
			bar_color = get_theme_color(&"contrast_color_1", &"Editor"),
			bar_end_color = ThemeCache.color_with_alpha(mono_color, 0.75),
			envelope_point_color = ThemeCache.color_with_alpha(mono_color, 0.75),
			envelope_point_size = 8,
			envelope_line_width = 2,
			envelope_line_color = ThemeCache.color_with_alpha(mono_color, 0.5),
			range_handle_size = 4,
			range_line_width = 2,
		})
	)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mouse_event: InputEventMouseMotion = event
		_edit(mouse_event.position)
		_highlight(mouse_event.position)

	elif event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_LEFT:
			var mouse_position := mouse_event.position
			if mouse_event.pressed:
				_edit_begin(mouse_position)

			else:
				_edit_end(mouse_position)


func _draw() -> void:
	if not _theme_cache:
		return

	#_draw_grid()
	if range_enabled:
		_draw_range()
	_draw_values()


func _draw_grid() -> void:
	if not values:
		return

	var editor_scale := EditorInterface.get_editor_scale()
	var grid_line_width := int(_theme_cache.get_constant(&"grid_line_width", editor_scale))
	var grid_line_color := _theme_cache.get_color(&"grid_line_color")
	var grid_line_color_secondary := _theme_cache.get_color(&"grid_line_color_secondary")
	var value_count := len(values)
	var grid_size := Vector2i(value_count, GRID_STEPS_VERTICAL)

	var line_points := PackedVector2Array()
	line_points.resize(maxi(2, value_count - 1) * (grid_size.y - 1) * 2)

	var grid_rect := _get_grid_rect()
	var grid_cell := grid_rect.size / Vector2(grid_size)
	var n := 0

	# Vertical lines.
	for i in range(1, grid_size.x):
		var x := grid_cell.x * i
		line_points[n] = Vector2(x, 0.0) + grid_rect.position
		line_points[n + 1] = Vector2(x, grid_rect.size.y) + grid_rect.position
		n += 2

	# Horizontal lines.
	for i in range(1, grid_size.y):
		var y := grid_cell.y * i
		line_points[n] = Vector2(0.0, y) + grid_rect.position
		line_points[n + 1] = Vector2(grid_rect.size.x, y) + grid_rect.position
		n += 2

	draw_multiline(line_points, grid_line_color_secondary, grid_line_width)

	var rect_size := get_size()
	var view_rect_start := grid_rect.position
	var view_rect_end := grid_rect.end

	# Border lines.
	line_points.resize(10)
	line_points[0] = Vector2(0.0, view_rect_start.y)
	line_points[1] = Vector2(rect_size.x, view_rect_start.y)
	line_points[2] = Vector2(0.0, view_rect_end.y)
	line_points[3] = Vector2(rect_size.x, view_rect_end.y)
	line_points[4] = Vector2(view_rect_start.x, 0.0)
	line_points[5] = Vector2(view_rect_start.x, rect_size.y)
	line_points[6] = Vector2(view_rect_end.x, 0.0)
	line_points[7] = Vector2(view_rect_end.x, rect_size.y)
	line_points[8] = Vector2.ZERO
	line_points[9] = Vector2.ZERO

	# Zero line.
	if value_min < 0.0 or value_max > 0.0:
		var rect_center := grid_rect.get_center()
		line_points[8] = Vector2(0.0, rect_center.y)
		line_points[9] = Vector2(rect_size.x, rect_center.y)

	draw_multiline(line_points, grid_line_color, grid_line_width)


func _draw_range() -> void:
	var editor_scale := EditorInterface.get_editor_scale()
	var range_color := _theme_cache.get_color(&"bar_end_color")
	var range_line_width := _theme_cache.get_constant(&"range_line_width", editor_scale)
	var range_rect := _get_range_rect()

	# Draw range.
	draw_line(Vector2(range_rect.position.x, 0.0), Vector2(range_rect.position.x, range_rect.end.y), range_color, range_line_width)
	draw_line(Vector2(range_rect.end.x, 0.0), Vector2(range_rect.end.x, range_rect.end.y), range_color, range_line_width)
	draw_rect(Rect2(Vector2(range_rect.position.x, 0.0), Vector2(range_rect.size.x, range_rect.position.y * 0.5)), range_color)


func _draw_values() -> void:
	if not values:
		return

	var editor_scale := EditorInterface.get_editor_scale()
	var bar_color := _theme_cache.get_color(&"bar_color")
	var bar_end_color := _theme_cache.get_color(&"bar_end_color")
	var bar_gap := (_grid_transform_inv.x * _theme_cache.get_constant(&"bar_gap", editor_scale)).x
	var bar_end_width := _theme_cache.get_constant(&"bar_end_width", editor_scale)
	var value_count := len(values)

	var bar_end_points := PackedVector2Array()
	var bar_rect := Rect2(Vector2.ZERO, Vector2(1.0, 0.0)) \
		.grow_individual(-bar_gap, 0.0, -bar_gap, 0.0)
	bar_end_points.resize(value_count * 2)

	var n := 0

	# Draw bars.
	for i in range(0, value_count):
		bar_rect.size.y = values[i].y
		bar_end_points[n] = bar_rect.end
		bar_end_points[n + 1] = bar_rect.end - Vector2(bar_rect.size.x, 0.0)

		draw_rect(_grid_transform * bar_rect, bar_color, true)

		bar_rect.position.x += 1.0
		n += 2

	# Draw bar ends.
	draw_multiline(_grid_transform * bar_end_points, bar_end_color, bar_end_width)


func _get_minimum_size() -> Vector2:
	var editor_scale := EditorInterface.get_editor_scale()

	return Vector2(300.0, 200.0) * editor_scale


func set_value_min(value: float) -> void:
	if value == value_min:
		return
	value_min = value
	_make_grid_transform_dirty()
	queue_redraw()


func set_value_max(value: float) -> void:
	if value == value_max:
		return
	value_max = value
	_make_grid_transform_dirty()
	queue_redraw()


func set_values(value: PackedVector2Array) -> void:
	values = value
	range_start = clampi(range_start, 0, len(values) - 1)
	range_end = clampi(range_end, 1, len(values))
	_make_grid_transform_dirty()
	queue_redraw()


func set_show_range(value: bool) -> void:
	if value == range_enabled:
		return
	range_enabled = value
	_make_grid_transform_dirty()
	queue_redraw()


func set_range_start(value: int) -> void:
	if value == range_start:
		return
	range_start = clampi(value, 0, len(values) - 1)
	range_end = maxi(range_end, range_start + 1)
	queue_redraw()


func set_range_end(value: int) -> void:
	if value == range_end:
		return
	range_end = clampi(value, 1, len(values))
	range_start = mini(range_start, range_end - 1)
	queue_redraw()


func _edit_begin(mouse_position: Vector2) -> void:
	_edit_type = _get_handle_from_mouse_position(mouse_position)

	match _edit_type:
		HandleType.POINTS:
			_points_prev.clear()
			_points_prev.append_array(values)

		HandleType.RANGE_CENTER:
			_edit_data.range_start = range_start
			_edit_data.range_length = range_end - range_start

	_edit_mouse_position = mouse_position
	_edit(mouse_position)


func _edit_end(mouse_position: Vector2) -> void:
	match _edit_type:
		HandleType.POINTS:
			values_changed.emit(values, _points_prev)

		HandleType.RANGE_START, HandleType.RANGE_END:
			range_changed.emit(range_start, range_end)

	_edit_type = HandleType.NONE
	_highlight(mouse_position)


func _edit(mouse_position: Vector2) -> void:
	var grid_point := _get_snapped_value_from_mouse(mouse_position)

	match _edit_type:
		HandleType.POINTS:
			if not values:
				return

			var index := clampi(int(grid_point.x), 0, len(values) - 1)
			if is_equal_approx(grid_point.y, values[index].y):
				return

			values[index].y = grid_point.y
			queue_redraw()

		HandleType.RANGE_START:
			range_start = snappedi(grid_point.x, 1)

		HandleType.RANGE_END:
			range_end = snappedi(grid_point.x, 1)

		HandleType.RANGE_CENTER:
			var delta := grid_point - _grid_transform_inv * _edit_mouse_position
			var edit_start: int = _edit_data.range_start
			var start := edit_start + snappedi(delta.x, 1)
			range_start = start
			range_end = start + _edit_data.range_length


func _highlight(mouse_position: Vector2) -> void:
	# Do not change highlighting when editting.
	if _edit_type != HandleType.NONE:
		return

	var handle := _get_handle_from_mouse_position(mouse_position)
	if handle == _highlight_type:
		return

	_highlight_type = handle
	queue_redraw()


func _get_grid_transform() -> Transform2D:
	if not _grid_transform_dirty:
		return _grid_transform

	_grid_transform = _get_rect_transform(
		_get_grid_rect(),
		Rect2(Vector2(0.0, value_min),
		Vector2(len(values), value_min - value_max),
	))
	_grid_transform_inv = _grid_transform.affine_inverse() \
		if not is_zero_approx(_grid_transform.determinant()) \
		else Transform2D()
	_grid_transform_dirty = false

	return _grid_transform


func _get_grid_transform_inv() -> Transform2D:
	_get_grid_transform() # update transform if needed.
	return _grid_transform_inv


func _make_grid_transform_dirty() -> void:
	_grid_transform_dirty = true


# Creates a [Transform2D] to transform values from [param value_rect] to [param view_rect].
# [param view_rect] and [param value_rect] may have a negative [member Rect2.size] to flip axis.
func _get_rect_transform(view_rect: Rect2, value_rect: Rect2) -> Transform2D:
	if is_zero_approx(value_rect.size.x) or is_zero_approx(value_rect.size.y):
		return Transform2D()

	return Transform2D() \
		.scaled(view_rect.size / value_rect.size) \
		.translated(view_rect.position) \
		.translated_local(value_rect.position)


func _get_grid_rect() -> Rect2:
	var editor_scale := EditorInterface.get_editor_scale()
	var grid_padding := -_theme_cache.get_constant(&"grid_padding", editor_scale)
	var top_padding := grid_padding * 2.0 if range_enabled else grid_padding

	return Rect2(Vector2.ZERO, get_size()) \
		.grow_individual(grid_padding, top_padding, grid_padding, grid_padding)


func _get_range_rect() -> Rect2:
	return _get_grid_transform() * Rect2(
		Vector2(range_start, value_max),
		Vector2(range_end - range_start, value_min - value_max),
	)


func _get_range_handle_rect(type: HandleType) -> Rect2:
	var editor_scale := EditorInterface.get_editor_scale()
	var range_handle_size := _theme_cache.get_constant(&"range_handle_size", editor_scale)
	var grid_padding := _theme_cache.get_constant(&"grid_padding", editor_scale)
	var handle_offset := Vector2.UP * grid_padding * 2.0

	match type:
		HandleType.RANGE_START:
			handle_offset += _grid_transform * Vector2(range_start, value_max)

		HandleType.RANGE_END:
			handle_offset += _grid_transform * Vector2(range_end, value_max)

		HandleType.RANGE_CENTER:
			var range_rect := _get_range_rect()
			return Rect2(
				range_rect.position + Vector2(0.0, -grid_padding * 2.0),
				Vector2(range_rect.size.x, grid_padding),
			)

	return Rect2(handle_offset, Vector2(0.0, grid_padding)) \
		.grow_individual(range_handle_size, 0.0, range_handle_size, 0.0)


func _get_handle_from_mouse_position(mouse_position: Vector2) -> HandleType:
	if _get_grid_rect().has_point(mouse_position):
		return HandleType.POINTS

	elif _get_range_handle_rect(HandleType.RANGE_START).has_point(mouse_position):
		return HandleType.RANGE_START

	elif _get_range_handle_rect(HandleType.RANGE_END).has_point(mouse_position):
		return HandleType.RANGE_END

	elif _get_range_handle_rect(HandleType.RANGE_CENTER).has_point(mouse_position):
		return HandleType.RANGE_CENTER

	return HandleType.NONE


func _get_snapped_value_from_mouse(mouse_position: Vector2) -> Vector2:
	var grid_point := _grid_transform_inv * mouse_position

	if snap_enable and not is_zero_approx(snap_value):
		var snap_interval := 1.0 / snap_value
		var value_normalized := remap(grid_point.y, value_min, value_max, 0.0, 1.0)
		grid_point.y = remap(snappedf(value_normalized, snap_interval), 0.0, 1.0, value_min, value_max)

	grid_point.y = clampf(grid_point.y, value_min, value_max)

	return grid_point


func _on_resized() -> void:
	_make_grid_transform_dirty()
