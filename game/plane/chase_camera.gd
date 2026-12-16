class_name ChaseCamera
extends Camera3D
## Follows the plane from behind and leans a little with it.

@export var plane: SmallPlane
## How far behind and how far above the plane it stays, in metres.
@export var distance: float = 11.0
@export var height: float = 3.0
## How fast it turns to follow the plane. Lower feels calmer.
@export var turn_speed: float = 4.0
## How much it leans with the plane: 0 keeps the horizon level, 1 copies the plane.
@export_range(0.0, 1.0) var lean: float = 0.35
## Never closer to the ground than this, in metres.
@export var lowest: float = 1.0

var _view: Basis


func _ready() -> void:
	_view = _wanted_view()
	_place()


func _process(delta: float) -> void:
	_view = _view.slerp(_wanted_view(), 1.0 - exp(-turn_speed * delta)).orthonormalized()
	_place()


func _wanted_view() -> Basis:
	var forward: Vector3 = -plane.global_basis.z
	var up: Vector3 = Vector3.UP.lerp(plane.global_basis.y, lean)
	if up.cross(forward).length() < 0.1:
		return _view
	return Basis.looking_at(forward, up)


func _place() -> void:
	global_basis = _view
	global_position = plane.global_position + _view.z * distance + _view.y * height
	global_position.y = maxf(global_position.y, lowest)
