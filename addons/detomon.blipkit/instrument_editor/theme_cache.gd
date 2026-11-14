extends RefCounted

signal update_cache()
signal update_elements()

var _control: Control
var _constants: Dictionary[StringName, float] = {}
var _colors: Dictionary[StringName, Color] = {}
var _icons: Dictionary[StringName, Texture2D] = {}


func init(control: Control) -> void:
	control.theme_changed.connect(func () -> void:
		_update_theme_cache()
		_update_theme_elements()
		control.queue_redraw()
	)
	control.ready.connect(func () -> void:
		_update_theme_elements()
	)
	control.tree_entered.connect(func () -> void:
		_update_theme_cache()
	)
	_control = control


func set_constant(key: StringName, value: float) -> void:
	_constants[key] = value


func set_color(key: StringName, value: Color) -> void:
	_colors[key] = value


func set_icon(key: StringName, value: Texture2D) -> void:
	_icons[key] = value


func set_values(values: Dictionary[StringName, Variant]) -> void:
	for key in values:
		var value: Variant = values[key]
		match typeof(value):
			TYPE_FLOAT, TYPE_INT:
				var constant: float = value
				set_constant(key, constant)
			TYPE_COLOR:
				var color: Color = value
				set_color(key, color)
			TYPE_OBJECT:
				if value is Texture2D:
					var icon: Texture2D = value
					set_icon(key, icon)


func get_constant(key: StringName, scale := 1.0) -> float:
	return _constants.get(key, 0.0) * scale


func get_color(key: StringName) -> Color:
	return _colors.get(key, Color.WHITE)


func get_icon(key: StringName) -> Texture2D:
	return _icons.get(key, null)


func _update_theme_cache() -> void:
	update_cache.emit()


func _update_theme_elements() -> void:
	update_elements.emit()


static func color_with_alpha(color: Color, alpha: float) -> Color:
	color.a = alpha
	return color
