class_name AeroSurface
extends Node3D
## One piece of wing. It turns the air moving past it into lift and drag.
##
## The surface points forward along -Z, and lift pushes it along its own +Y.
## The fin is the same thing lying on its side.

const AIR_DENSITY: float = 1.225

## Size, in square metres.
@export var area: float = 7.5
## Length of the whole wing divided by its width. Long thin wings waste less power.
@export var aspect_ratio: float = 7.0
## Lift gained for each radian the surface tilts into the air.
@export var lift_slope: float = 4.8
## Tilt that the surface has built in, in degrees. It gives lift when flying level.
@export var built_in_angle: float = 0.0
## Angle to the air where the surface starts to lose its lift, in degrees.
@export var stall_angle: float = 15.0
## Degrees past the stall angle until the lift is fully lost.
@export var stall_softness: float = 8.0
## Drag when the surface makes no lift.
@export var base_drag: float = 0.012
## How far full control tilts the air, in degrees.
@export var control_angle: float = 8.0
## Lift and drag that the flaps add when they're all the way down.
@export var flap_lift: float = 0.0
@export var flap_drag: float = 0.0

## Angle to the air in the last step, in radians.
var angle_to_air: float = 0.0


## Force in newtons, in this surface's own directions.
## `velocity` is how the surface moves through the air, in the same directions.
## `control` goes from -1 to 1, and positive adds lift. `flaps` goes from 0 to 1.
func force_for(velocity: Vector3, control: float, flaps: float = 0.0) -> Vector3:
	# Air sliding along the wing, from tip to tip, does nothing useful.
	var flow: Vector3 = Vector3(0.0, velocity.y, velocity.z)
	var speed: float = flow.length()
	if speed < 0.1:
		angle_to_air = 0.0
		return Vector3.ZERO
	var direction: Vector3 = flow / speed
	var angle: float = atan2(-flow.y, -flow.z) + deg_to_rad(built_in_angle)
	angle_to_air = angle
	var lift: float = lift_at(angle, control, flaps)
	var drag: float = drag_at(angle, lift) + flap_drag * flaps
	var pressure: float = 0.5 * AIR_DENSITY * speed * speed * area
	return (Vector3.RIGHT.cross(direction) * lift - direction * drag) * pressure


## Lift coefficient at an angle to the air, in radians.
func lift_at(angle: float, control: float = 0.0, flaps: float = 0.0) -> float:
	var flying: float = lift_slope * (angle + deg_to_rad(control_angle) * control) + flap_lift * flaps
	return lerpf(flying, sin(2.0 * angle), stalled_at(angle))


## Drag coefficient at an angle to the air, in radians, when making this much lift.
func drag_at(angle: float, lift: float) -> float:
	var flying: float = base_drag + lift * lift / (PI * 0.8 * aspect_ratio)
	var falling: float = base_drag + 2.0 * pow(sin(angle), 2.0)
	return lerpf(flying, falling, stalled_at(angle))


## 0 when the air follows the surface, 1 when it has let go completely.
func stalled_at(angle: float) -> float:
	var start: float = deg_to_rad(stall_angle)
	return smoothstep(start, start + deg_to_rad(stall_softness), absf(angle))
