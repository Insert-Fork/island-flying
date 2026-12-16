extends Node3D
## The game: one plane, two islands and whoever flies between them.
## R, or Start on a gamepad, puts the plane back at the start. H hides the help.

## Going down slower than these when you touch the ground is a perfect or a good landing.
@export var perfect_landing: float = 0.8
@export var good_landing: float = 2.0

@onready var _plane: SmallPlane = $Plane
@onready var _messages: Messages = $Screen/Messages
@onready var _help: Label = $Screen/Help
@onready var _start: Transform3D = _plane.global_transform


func _ready() -> void:
	# Keeps the thin lines on the plane from flickering.
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_plane.touched_down.connect(_on_plane_touched_down)
	_plane.broke.connect(_on_plane_broke)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var pressed_key: Key = key.physical_keycode if key != null and key.pressed and not key.echo else KEY_NONE
	if pressed_key == KEY_R or (button != null and button.pressed and button.button_index == JOY_BUTTON_START):
		start_again()
	elif pressed_key == KEY_H:
		_help.visible = not _help.visible


func start_again() -> void:
	_plane.put_at(_start)
	_messages.clear()


func _on_plane_touched_down(sink: float) -> void:
	if _plane.is_broken or sink > _plane.hardest_landing:
		return
	if sink < perfect_landing:
		_messages.say("Perfect landing")
	elif sink < good_landing:
		_messages.say("Good landing")
	else:
		_messages.say("Rough landing")


func _on_plane_broke(reason: String) -> void:
	_messages.say("%s\nPress R to start again." % reason, true)
