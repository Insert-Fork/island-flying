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

## Keys move the stick all the way, which is too much when flying fast. Above this speed they move it
## less, in knots. Real pilots do it with their hand.
@export var full_stick_knots: float = 62.0
## The trim slowly follows the stick, so you don't have to keep holding it. In full movements per second.
## 0 turns it off.
@export var trim_follows: float = 0.10
## How fast the trim keys move it.
@export var trim_speed: float = 0.12
## Positions of the flaps, one for each press.
@export var flap_steps: PackedFloat32Array = [0.0, 0.5, 1.0]

var help: PilotHelp = PilotHelp.new()

## Where the player has the stick and the pedals: roll, pitch and yaw.
var _asked: Vector3 = Vector3.ZERO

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
	_add_button(&"trim_up", KEY_PERIOD, JOY_BUTTON_DPAD_DOWN)
	_add_button(&"trim_down", KEY_COMMA, JOY_BUTTON_DPAD_UP)
	_add_button(&"pilot_help", KEY_P, JOY_BUTTON_LEFT_STICK)
	_add_button(&"ignition", KEY_I, JOY_BUTTON_BACK)
	_add_button(&"brake", KEY_SPACE, JOY_BUTTON_A)
	_add_button(&"flaps", KEY_F, JOY_BUTTON_X)
	_plane.placed.connect(_on_plane_placed)


func _physics_process(delta: float) -> void:
	var wanted_pitch: float = Input.get_axis(&"nose_down", &"nose_up")
	if up_is_nose_up:
		wanted_pitch = -wanted_pitch
	var gentle: float = minf(1.0, pow(full_stick_knots / maxf(_plane.indicated_knots(), 1.0), 2.0))
	_asked.x = _move_stick(_asked.x, Input.get_axis(&"roll_left", &"roll_right") * sqrt(gentle), delta)
	_asked.y = _move_stick(_asked.y, wanted_pitch * gentle, delta)
	_asked.z = _move_stick(_asked.z, Input.get_axis(&"yaw_left", &"yaw_right"), delta)
	var moved: Vector3 = help.help(_plane, _asked)
	_plane.roll = moved.x
	_plane.pitch = moved.y
	_plane.yaw = moved.z
	if not _plane.is_on_ground():
		_plane.trim += (_plane.pitch * trim_follows + Input.get_axis(&"trim_down", &"trim_up") * trim_speed) * delta
	_plane.throttle += Input.get_axis(&"throttle_down", &"throttle_up") * throttle_speed * delta
	_plane.brake = move_toward(_plane.brake, Input.get_action_strength(&"brake"), 3.0 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"flaps"):
		var step: int = flap_steps.find(_plane.flaps)
		_plane.flaps = flap_steps[(step + 1) % flap_steps.size()]
	elif event.is_action_pressed(&"pilot_help"):
		help.is_on = not help.is_on
	elif event.is_action_pressed(&"ignition") and not _plane.is_broken:
		_plane.model.engine.ignition = not _plane.model.engine.ignition


func _on_plane_placed() -> void:
	_asked = Vector3.ZERO
	help.forget()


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
