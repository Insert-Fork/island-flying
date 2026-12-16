class_name ChaseCamera
extends Camera3D
## Shows the plane from behind, from its nose or from beside the wing.
##
## C, or Y on a gamepad, changes the view. Drag with the mouse to look around, and scroll to zoom.

enum View { BEHIND, NOSE, BESIDE }

@export var plane: SmallPlane
## How far behind and how far above the plane it stays, in metres.
@export var distance: float = 11.0
@export var height: float = 3.0
## The closest and the farthest you can zoom, in metres.
@export var nearest: float = 6.0
@export var farthest: float = 40.0
## How fast it turns to follow the plane. Lower feels calmer.
@export var turn_speed: float = 4.0
## How much it leans with the plane: 0 keeps the horizon level, 1 copies the plane.
@export_range(0.0, 1.0) var lean: float = 0.35
## Never closer to the ground than this, in metres.
@export var lowest: float = 1.0
## Where the camera sits in the nose view, from the middle of the plane.
@export var nose_place: Vector3 = Vector3(0.0, 0.74, -1.1)
## Where the camera sits in the view from beside the wing, from the middle of the plane.
@export var beside_place: Vector3 = Vector3(-6.5, 1.7, -5.5)
## How far the view turns when you drag, in degrees for each pixel.
@export var drag_speed: float = 0.3
## How fast the view goes back when you let go of the mouse.
@export var return_speed: float = 5.0

var view: View = View.BEHIND

var _follow: Basis
## How far you've turned the view by hand, in radians: up and down, then sideways.
var _look: Vector2 = Vector2.ZERO
var _dragging: bool = false


func _ready() -> void:
	_follow = _wanted_follow()
	_place()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	var pan: InputEventPanGesture = event as InputEventPanGesture
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_C:
		next_view()
	elif pad != null and pad.pressed and pad.button_index == JOY_BUTTON_Y:
		next_view()
	elif mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT:
		_dragging = mouse.pressed
	elif mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom(-1.0)
	elif mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom(1.0)
	elif pan != null:
		_zoom(pan.delta.y)
	elif motion != null and _dragging:
		_look -= Vector2(motion.relative.y, motion.relative.x) * deg_to_rad(drag_speed)
		_look.x = clampf(_look.x, -1.2, 1.2)
		_look.y = wrapf(_look.y, -PI, PI)


func _process(delta: float) -> void:
	_follow = _follow.slerp(_wanted_follow(), 1.0 - exp(-turn_speed * delta)).orthonormalized()
	if not _dragging:
		_look *= exp(-return_speed * delta)
	_place()


## Goes to the next view, and back to the first after the last one.
func next_view() -> void:
	view = ((view + 1) % View.size()) as View
	_look = Vector2.ZERO
	_place()


func _zoom(step: float) -> void:
	distance = clampf(distance + step, nearest, farthest)


func _wanted_follow() -> Basis:
	var forward: Vector3 = -plane.global_basis.z
	var up: Vector3 = Vector3.UP.lerp(plane.global_basis.y, lean)
	if up.cross(forward).length() < 0.1:
		return _follow
	return Basis.looking_at(forward, up)


func _place() -> void:
	var by_hand: Basis = Basis(Vector3.UP, _look.y) * Basis(Vector3.RIGHT, _look.x)
	match view:
		View.BEHIND:
			global_basis = _follow * by_hand
			global_position = plane.global_position + global_basis.z * distance + global_basis.y * height
		View.NOSE:
			global_basis = plane.global_basis.orthonormalized() * by_hand
			global_position = plane.to_global(nose_place)
		View.BESIDE:
			var place: Vector3 = by_hand * beside_place
			look_at_from_position(plane.to_global(place), plane.global_position, plane.global_basis.y)
	global_position.y = maxf(global_position.y, lowest)
