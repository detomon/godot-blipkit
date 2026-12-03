@tool
extends EditorDock

const ThemeCache := preload("../theme_cache.gd")
const GridView := preload("../grid_view.gd")
const SequenceEditor := preload("../sequence_editor.gd")
const EnvelopeEditor := preload("../envelope_editor.gd")

@export var instrument: BlipKitInstrument: set = set_instrument

var _theme_cache := ThemeCache.new()
var _test_values := PackedVector2Array()

@onready var _snap_button: Button = %SnapButton
@onready var _sequence_length: SpinBox = %SequenceLength
@onready var _loop_button: Button = %LoopButton
@onready var _mode_button: Button = %ModeButton
@onready var _snap_value: EditorSpinSlider = %SnapValue
@onready var _grid_view: GridView = %GridView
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
		var editor_scale := EditorInterface.get_editor_scale()
		_snap_button.icon = _theme_cache.get_icon(&"snap_icon")
		_loop_button.icon = _theme_cache.get_icon(&"loop_icon")
		_mode_button.icon = _theme_cache.get_icon(&"discrete_icon")
		_snap_value.custom_minimum_size = Vector2(100.0, 0.0) * editor_scale
	)


func _ready() -> void:
	_update_test_values(16)

	_sequence_length.value = len(_test_values)
	_snap_button.button_pressed = _sequence_editor.snap_enable
	_loop_button.button_pressed = _sequence_editor.range_enabled
	_snap_value.value = _sequence_editor.snap_value
	_snap_value.visible = _snap_button.button_pressed


func set_instrument(value: BlipKitInstrument) -> void:
	instrument = value


func _update_test_values(length: int) -> void:
	_test_values.resize(length)
	var factor := TAU / float(length)

	_test_values[0] = Vector2.ZERO
	for i in range(1, length):
		var value := sin(float(i) * factor)
		_test_values[i] = Vector2(1, value)

	_grid_view.columns = length
	_sequence_editor.values = _test_values
	_envelope_editor.values = _test_values


func _on_sequence_options_item_selected(index: int) -> void:
	pass # Replace with function body.


func _on_snap_button_toggled(toggled_on: bool) -> void:
	_snap_value.visible = _snap_button.button_pressed
	_sequence_editor.snap_enable = toggled_on
	_envelope_editor.snap_enable = toggled_on


func _on_snap_value_value_changed(value: float) -> void:
	_sequence_editor.snap_value = value
	_envelope_editor.snap_value = value


func _on_loop_button_toggled(toggled_on: bool) -> void:
	_sequence_editor.range_enabled = toggled_on
	_envelope_editor.range_enabled = toggled_on


func _on_sequence_length_value_changed(value: float) -> void:
	_update_test_values(int(value))


func _on_sequence_editor_range_changed(range_start: int, range_end: int) -> void:
	pass # Replace with function body.


func _on_sequence_editor_values_changed(new_points: PackedVector2Array, old_points: PackedVector2Array) -> void:
	pass # Replace with function body.


func _on_envelope_editor_range_changed(range_start: int, range_end: int) -> void:
	pass # Replace with function body.


func _on_envelope_editor_values_changed(new_points: PackedVector2Array, old_points: PackedVector2Array) -> void:
	pass # Replace with function body.


func _on_mode_button_toggled(toggled_on: bool) -> void:
	_sequence_editor.visible = toggled_on
	_envelope_editor.visible = not toggled_on
