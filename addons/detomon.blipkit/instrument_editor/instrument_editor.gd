@tool
extends EditorDock

const ThemeCache := preload("uid://2mvi6vi0o7ol")
const SequenceEditor := preload("uid://chy5573r6p5x0")
const EnvelopeEditor := preload("uid://c51dlrycbpk4f")

var _theme_cache := ThemeCache.new()

@onready var _snap_button: Button = %SnapButton
@onready var _sequence_length: SpinBox = %SequenceLength
@onready var _loop_button: Button = %LoopButton
@onready var _mode_button: Button = %ModeButton
@onready var _snap_value: EditorSpinSlider = %SnapValue
@onready var _sequence_editor: SequenceEditor = %SequenceEditor
@onready var _envelope_editor: EnvelopeEditor = %EnvelopeEditor


func _enter_tree() -> void:
	_theme_cache.init(self)
	_theme_cache.update_cache.connect(func () -> void:
		_theme_cache.set_values({
			snap_icon = get_theme_icon(&"SnapGrid", &"EditorIcons"),
			loop_icon = get_theme_icon(&"Loop", &"EditorIcons"),
			discrete_icon = get_theme_icon(&"TrackDiscrete", &"EditorIcons"),
		})
	)
	_theme_cache.update_elements.connect(func () -> void:
		_snap_button.icon = _theme_cache.get_icon(&"snap_icon")
		_loop_button.icon = _theme_cache.get_icon(&"loop_icon")
		_mode_button.icon = _theme_cache.get_icon(&"discrete_icon")
	)


func _ready() -> void:
	var editor_scale := EditorInterface.get_editor_scale()

	_sequence_length.value = len(_sequence_editor.values)
	_snap_button.button_pressed = _sequence_editor.snap_enable
	_loop_button.button_pressed = _sequence_editor.show_range
	_snap_value.visible = _snap_button.button_pressed
	_snap_value.custom_minimum_size = Vector2(100.0 * editor_scale, 0.0)

	_update_test_values(32)


func _update_test_values(length: int) -> void:
	var points := PackedFloat32Array()
	var values := PackedVector2Array()

	points.resize(length)
	values.resize(length)

	for i in len(points):
		points[i] = sin(float(i) / float(len(points)) * TAU)
		values[i] = Vector2(1, points[i])
	values[0].x = 0

	_sequence_editor.values = points
	_envelope_editor.values = values


func _on_snap_button_toggled(toggled_on: bool) -> void:
	_sequence_editor.snap_enable = toggled_on
	_envelope_editor.snap_enable = toggled_on
	_snap_value.visible = _snap_button.button_pressed


func _on_loop_button_toggled(toggled_on: bool) -> void:
	_sequence_editor.show_range = toggled_on
	_envelope_editor.show_range = toggled_on


func _on_sequence_length_value_changed(value: float) -> void:
	_update_test_values(int(value))


func _on_sequence_editor_range_changed(range_start: int, range_end: int) -> void:
	pass # Replace with function body.


func _on_sequence_editor_values_changed(new_points: PackedFloat32Array, old_points: PackedFloat32Array) -> void:
	pass # Replace with function body.


func _on_envelope_editor_range_changed(range_start: int, range_end: int) -> void:
	pass # Replace with function body.


func _on_envelope_editor_values_changed(new_points: PackedVector2Array, old_points: PackedVector2Array) -> void:
	pass # Replace with function body.
