class_name PlayerControls
extends Node
## Flies the plane above it in the tree with a keyboard or a gamepad.

## How fast the keys move the stick, in full movements per second.
@export var stick_speed: float = 2.5
## How fast the stick goes back to the middle when you let go.
@export var return_speed: float = 4.0
## How fast the throttle moves, from nothing to full, per second.
@export var throttle_speed: float = 0.5
## Turn on to make up mean nose up, and down mean nose down.
@export var up_is_nose_up: bool = false

## Positions of the flaps, one for each press.
@export var flap_steps: PackedFloat32Array = [0.0, 0.5, 1.0]

@onready var _plane: SmallPlane = get_parent()


func _ready() -> void:
	# Added here because tasks shouldn't change project.godot.
	_add_action(&"nose_up", KEY_DOWN, JOY_AXIS_LEFT_Y, 1.0)
	_add_action(&"nose_down", KEY_UP, JOY_AXIS_LEFT_Y, -1.0)
	_add_action(&"roll_left", KEY_LEFT, JOY_AXIS_LEFT_X, -1.0)
	_add_action(&"roll_right", KEY_RIGHT, JOY_AXIS_LEFT_X, 1.0)
	_add_action(&"yaw_left", KEY_A, JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_action(&"yaw_right", KEY_D, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_action(&"throttle_up", KEY_W, JOY_AXIS_RIGHT_Y, -1.0)
	_add_action(&"throttle_down", KEY_S, JOY_AXIS_RIGHT_Y, 1.0)
	_add_button(&"brake", KEY_SPACE, JOY_BUTTON_A)
	_add_button(&"flaps", KEY_F, JOY_BUTTON_X)


func _physics_process(delta: float) -> void:
	var wanted_pitch: float = Input.get_axis(&"nose_down", &"nose_up")
	if up_is_nose_up:
		wanted_pitch = -wanted_pitch
	_plane.pitch = _move_stick(_plane.pitch, wanted_pitch, delta)
	_plane.roll = _move_stick(_plane.roll, Input.get_axis(&"roll_left", &"roll_right"), delta)
	_plane.yaw = _move_stick(_plane.yaw, Input.get_axis(&"yaw_left", &"yaw_right"), delta)
	_plane.throttle += Input.get_axis(&"throttle_down", &"throttle_up") * throttle_speed * delta
	_plane.brake = move_toward(_plane.brake, Input.get_action_strength(&"brake"), 3.0 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"flaps"):
		var step: int = flap_steps.find(_plane.flaps)
		_plane.flaps = flap_steps[(step + 1) % flap_steps.size()]


func _move_stick(now: float, wanted: float, delta: float) -> float:
	var going_back: bool = absf(wanted) < absf(now) or wanted * now < 0.0
	return move_toward(now, wanted, (return_speed if going_back else stick_speed) * delta)


func _add_action(action: StringName, key: Key, axis: JoyAxis, side: float) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.15)
	var key_event: InputEventKey = InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)
	var stick_event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	stick_event.axis = axis
	stick_event.axis_value = side
	InputMap.action_add_event(action, stick_event)


func _add_button(action: StringName, key: Key, button: JoyButton) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var key_event: InputEventKey = InputEventKey.new()
	key_event.physical_keycode = key
	InputMap.action_add_event(action, key_event)
	var button_event: InputEventJoypadButton = InputEventJoypadButton.new()
	button_event.button_index = button
	InputMap.action_add_event(action, button_event)
