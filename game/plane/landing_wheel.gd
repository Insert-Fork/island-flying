class_name LandingWheel
extends Node3D
## One wheel with its spring, its tyre and its brake. It sits where the wheel is when it hangs free.

@export var radius: float = 0.25
## How hard the spring pushes, in newtons for each metre.
@export var spring: float = 32000.0
## How hard the spring resists moving, in newtons for each metre per second.
@export var damping: float = 2600.0
## How far the wheel can move up, in metres.
@export var travel: float = 0.4
## How well the tyre holds sideways and with the brake on. 1 is dry tarmac.
@export var grip: float = 0.9
@export var has_brake: bool = true
## True for the wheel that turns with the pedals.
@export var steers: bool = false
## How much the tyre slows the plane by just rolling.
@export var rolling_drag: float = 0.025

## True while the wheel touches something.
var on_ground: bool = false
## How fast it was going into the ground in the last step, in metres per second.
var sink_speed: float = 0.0


## Force on the plane in newtons. `velocity` is how the wheel moves through the world.
func force_for(space: PhysicsDirectSpaceState3D, body: RID, velocity: Vector3, brake: float, delta: float) -> Vector3:
	var up: Vector3 = global_basis.y
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position + up * travel, global_position - up * radius)
	ray.exclude = [body]
	var hit: Dictionary = space.intersect_ray(ray)
	on_ground = not hit.is_empty()
	if not on_ground:
		sink_speed = 0.0
		return Vector3.ZERO

	var normal: Vector3 = hit["normal"]
	var pressed: float = radius - (global_position - (hit["position"] as Vector3)).dot(up)
	sink_speed = -velocity.dot(normal)
	var load_now: float = maxf(spring * pressed + damping * sink_speed, 0.0)

	# The tyre stops sliding sideways, and rolls freely forward unless you brake.
	var side: Vector3 = global_basis.x.slide(normal).normalized()
	var ahead: Vector3 = normal.cross(side)
	var holding: float = load_now / 9.8 / delta * 0.5
	var limit: float = load_now * grip
	var sideways: float = clampf(-velocity.dot(side) * holding, -limit, limit)
	var stopping: float = load_now * rolling_drag + (limit * 0.6 * brake if has_brake else 0.0)
	var rolling: float = clampf(-velocity.dot(ahead) * holding, -stopping, stopping)
	return normal * load_now + (side * sideways + ahead * rolling).limit_length(limit)
