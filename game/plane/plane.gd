class_name SmallPlane
extends RigidBody3D
## A small plane that flies on the forces of its wings, tail and propeller.
##
## Whoever flies it sets `pitch`, `roll`, `yaw` and `throttle`: the player, a test or an autopilot.

## Push of the propeller when standing still at full throttle, in newtons.
@export var max_thrust: float = 3200.0
## Speed where the propeller can't push any more, in metres per second.
@export var max_thrust_speed: float = 80.0
## Extra air the propeller blows over the tail at full throttle, in metres per second.
## It lets you steer before you're fast enough to fly.
@export var propeller_wash: float = 8.0
## Air resistance of the body and the wheels, as a flat area in square metres.
@export var body_drag_area: float = 0.3
## The controls work fully up to this speed and get gentler above it, in metres per second.
@export var full_control_speed: float = 34.0

## Stick, from -1 (nose down) to 1 (nose up).
var pitch: float = 0.0:
	set(value): pitch = clampf(value, -1.0, 1.0)
## Stick, from -1 (roll left) to 1 (roll right).
var roll: float = 0.0:
	set(value): roll = clampf(value, -1.0, 1.0)
## Pedals, from -1 (nose left) to 1 (nose right).
var yaw: float = 0.0:
	set(value): yaw = clampf(value, -1.0, 1.0)
## Engine power, from 0 to 1.
var throttle: float = 0.0:
	set(value): throttle = clampf(value, 0.0, 1.0)

@onready var _left_wing: AeroSurface = $LeftWing
@onready var _right_wing: AeroSurface = $RightWing
@onready var _tail: AeroSurface = $Tail
@onready var _fin: AeroSurface = $Fin
@onready var _propeller: Node3D = $Propeller


func _physics_process(_delta: float) -> void:
	var forward: Vector3 = -global_basis.z
	var forward_speed: float = maxf(linear_velocity.dot(forward), 0.0)
	var power_left: float = clampf(1.0 - forward_speed / max_thrust_speed, 0.0, 1.0)
	var wash: Vector3 = forward * propeller_wash * throttle * power_left
	var softness: float = minf(1.0, pow(full_control_speed / maxf(forward_speed, 1.0), 2.0))

	apply_central_force(forward * max_thrust * throttle * power_left)
	apply_central_force(-linear_velocity * linear_velocity.length()
		* 0.5 * AeroSurface.AIR_DENSITY * body_drag_area)
	_push(_left_wing, roll * softness, Vector3.ZERO)
	_push(_right_wing, -roll * softness, Vector3.ZERO)
	_push(_tail, -pitch * softness, wash)
	_push(_fin, -yaw * softness, wash)


func _process(delta: float) -> void:
	_propeller.rotate_object_local(Vector3.FORWARD, (4.0 + 40.0 * throttle) * delta)


## Speed in metres per second.
func speed() -> float:
	return linear_velocity.length()


func _push(surface: AeroSurface, control: float, wash: Vector3) -> void:
	var arm: Vector3 = surface.global_position - to_global(center_of_mass)
	var velocity: Vector3 = linear_velocity + angular_velocity.cross(arm) + wash
	var directions: Basis = surface.global_basis
	var force: Vector3 = directions * surface.force_for(velocity * directions, control)
	apply_force(force, surface.global_position - global_position)
