@tool
extends EditorPlugin

const INSTRUMENT_EDITOR := preload("uid://05bcdj2llb")
const InstrumentEditor := preload("uid://b448b0biu8jcq")

var _instrument_editor: InstrumentEditor


func _enter_tree() -> void:
	_instrument_editor = INSTRUMENT_EDITOR.instantiate()
	_instrument_editor.default_slot = EditorDock.DOCK_SLOT_BOTTOM
	_instrument_editor.title = "BlipKitInstrument"

	add_dock(_instrument_editor)
	_instrument_editor.make_visible()


func _exit_tree() -> void:
	remove_dock(_instrument_editor)
	_instrument_editor.queue_free()
	_instrument_editor = null


func _handles(object: Object) -> bool:
	return object is BlipKitInstrument


func _edit(object: Object) -> void:
	_instrument_editor.instrument = object if object is BlipKitInstrument else null
