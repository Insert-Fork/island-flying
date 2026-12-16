class_name ChaseCamera
extends Camera3D
## Shows the plane from behind, from the pilot's seat, from its nose or from beside the wing.
##
## C, or Y on a gamepad, changes the view. Drag with the mouse to look around, and scroll to zoom.

enum View { BEHIND, COCKPIT, NOSE, BESIDE }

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
## Where the pilot's eyes are, from the middle of the plane.
@export var pilot_place: Vector3 = Vector3(-0.235, 0.53, 0.03)
## How far down the pilot looks, in degrees, so you see the dials too.
@export var pilot_looks_down: float = 9.0
## How much the view shakes just before a stall, in degrees.
@export var shake: float = 0.5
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
var _head: float = 0.0

@onready var _model: PlaneModel = plane.get_node("Model")
@onready var _cockpit: Node3D = plane.get_node("Cockpit")


func _ready() -> void:
	# Parts that are only there for the physics or the shadows are on layer 20.
	set_cull_mask_value(20, false)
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
	# Your head goes down a little when you pull up hard.
	_head = lerpf(_head, clampf((plane.load_factor - 1.0) * 0.012, -0.03, 0.03), 1.0 - exp(-6.0 * delta))
	if not _dragging:
		_look *= exp(-return_speed * delta)
	_place()


## Goes to the next view, and back to the first after the last one.
func next_view() -> void:
	view = ((view + 1) % View.size()) as View
	_look = Vector2.ZERO
	var inside: bool = view == View.COCKPIT
	_model.seen_from_inside = inside
	_cockpit.visible = inside
	near = 0.04 if inside else 0.2
	fov = 72.0 if inside else 65.0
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
			_stay_out_of_the_ground()
		View.COCKPIT:
			global_basis = (plane.global_basis.orthonormalized() * by_hand
				* Basis(Vector3.RIGHT, -deg_to_rad(pilot_looks_down)))
			global_position = plane.to_global(pilot_place + Vector3.DOWN * _head)
		View.NOSE:
			global_basis = plane.global_basis.orthonormalized() * by_hand
			global_position = plane.to_global(nose_place)
		View.BESIDE:
			var place: Vector3 = by_hand * beside_place
			look_at_from_position(plane.to_global(place), plane.global_position, plane.global_basis.y)
	global_position.y = maxf(global_position.y, lowest)
	var close: float = 0.0 if plane.is_on_ground() or plane.is_broken else smoothstep(0.75, 1.1, plane.stall_closeness())
	if close > 0.0:
		var now: float = Time.get_ticks_msec() * 0.001
		var bump: Vector3 = Vector3(sin(now * 47.0), sin(now * 39.0 + 1.0), sin(now * 53.0 + 2.0))
		global_basis = global_basis * Basis.from_euler(bump * deg_to_rad(shake) * close)


func _stay_out_of_the_ground() -> void:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(plane.global_position, global_position)
	ray.exclude = [plane.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		global_position = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.5
