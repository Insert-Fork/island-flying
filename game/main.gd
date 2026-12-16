extends Node3D
## The first scene: one plane on a flat field. R, or Start on a gamepad, begins again.


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var wants_restart: bool = (
		(key != null and key.pressed and not key.echo and key.physical_keycode == KEY_R)
		or (button != null and button.pressed and button.button_index == JOY_BUTTON_START)
	)
	if wants_restart:
		get_tree().reload_current_scene()
