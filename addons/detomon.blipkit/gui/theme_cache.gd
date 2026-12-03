extends RefCounted

## An object for caching theme values for a [Control]. Reacts to theme and editor changes.

## Emitted when the theme cache should be updated.
signal update_cache()
## Emitted when control elements should be redrawn.
signal update_elements()

var _control: Control
var _constants: Dictionary[StringName, float] = {}
var _colors: Dictionary[StringName, Color] = {}
var _icons: Dictionary[StringName, Texture2D] = {}


## Get [param color] by setting [member Color.a] to [param alpha].
static func color_with_alpha(color: Color, alpha: float) -> Color:
	color.a = alpha
	return color


## Initialize the cache for a [Control].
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


## Set a constant.
func set_constant(key: StringName, value: float) -> void:
	_constants[key] = value


## Set a color.
func set_color(key: StringName, value: Color) -> void:
	_colors[key] = value


## Set an icon.
func set_icon(key: StringName, value: Texture2D) -> void:
	_icons[key] = value


## Set multiple values. Can be [int], [float], [Color], or [Texture2D].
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


## Get a constant. The value is multiplied by [param scale].
func get_constant(key: StringName, scale := 1.0) -> float:
	return _constants.get(key, 0.0) * scale


## Get a color.
func get_color(key: StringName) -> Color:
	return _colors.get(key, Color.WHITE)


## Get an icon.
func get_icon(key: StringName) -> Texture2D:
	return _icons.get(key, null)


func _update_theme_cache() -> void:
	update_cache.emit()


func _update_theme_elements() -> void:
	update_elements.emit()
