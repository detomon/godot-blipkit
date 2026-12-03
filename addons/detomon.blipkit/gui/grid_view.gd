@tool
extends Control

const GRID_STEPS_VERTICAL := 8
const ThemeCache := preload("theme_cache.gd")

@export var columns := 1: set = set_columns
@export var value_min := -1.0: set = set_value_min
@export var value_max := +1.0: set = set_value_max

var _theme_cache := ThemeCache.new()
var _grid_transform := Transform2D(): get = _get_grid_transform
var _grid_transform_inv := Transform2D(): get = _get_grid_transform_inv
var _grid_transform_dirty := true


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


func _draw() -> void:
	if not _theme_cache:
		return
	_draw_grid()


func _draw_grid() -> void:
	var editor_scale := EditorInterface.get_editor_scale()
	var grid_line_width := int(_theme_cache.get_constant(&"grid_line_width", editor_scale))
	var grid_line_color := _theme_cache.get_color(&"grid_line_color")
	var grid_line_color_secondary := _theme_cache.get_color(&"grid_line_color_secondary")
	var grid_size := Vector2i(columns, GRID_STEPS_VERTICAL)

	var line_points := PackedVector2Array()
	line_points.resize(maxi(2, columns - 1) * (grid_size.y - 1) * 2)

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


func _get_minimum_size() -> Vector2:
	var editor_scale := EditorInterface.get_editor_scale()

	return Vector2(300.0, 200.0) * editor_scale


func set_columns(value: int) -> void:
	if value == columns:
		return
	columns = maxi(1, value)
	_make_grid_transform_dirty()
	queue_redraw()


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


func _get_grid_transform() -> Transform2D:
	if not _grid_transform_dirty:
		return _grid_transform

	_grid_transform = _get_rect_transform(
		_get_grid_rect(),
		Rect2(Vector2(0.0, value_min),
		Vector2(columns, value_min - value_max),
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
	var grid_padding := _theme_cache.get_constant(&"grid_padding", editor_scale)

	return Rect2(Vector2.ZERO, get_size()) \
		.grow(-grid_padding)


func _on_resized() -> void:
	_make_grid_transform_dirty()
