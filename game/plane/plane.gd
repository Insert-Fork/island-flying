class_name SmallPlane
extends RigidBody3D
## A small plane that flies on the forces of its wings, tail and propeller, and lands on its wheels.
##
## Whoever flies it sets `pitch`, `roll`, `yaw`, `throttle`, `brake` and `flaps`:
## the player, a test or an autopilot.

## The wheels touched the ground after a flight, going down this fast in metres per second.
signal touched_down(sink: float)
## The plane broke and won't fly again until it's put back.
signal broke(reason: String)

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
## How long the flaps take to go all the way down, in seconds.
@export var flap_time: float = 3.0

@export_group("Ground")
## How far the nose wheel turns when you roll slowly, in degrees.
@export var steering_angle: float = 28.0
## Speed where the nose wheel hardly turns any more, in metres per second.
@export var steering_speed: float = 18.0
## Going down faster than this when you touch the ground breaks the plane, in metres per second.
@export var hardest_landing: float = 3.8
## Hitting something with the body or a wing faster than this breaks the plane, in metres per second.
@export var hardest_knock: float = 3.0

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
## Wheel brakes, from 0 to 1.
var brake: float = 0.0:
	set(value): brake = clampf(value, 0.0, 1.0)
## Where you want the flaps, from 0 (up) to 1 (all the way down).
var flaps: float = 0.0:
	set(value): flaps = clampf(value, 0.0, 1.0)

## Where the flaps are now. They take a while to move.
var flaps_now: float = 0.0
var is_broken: bool = false
var is_in_the_sea: bool = false
## How many times its own weight the plane feels.
var load_factor: float = 1.0
## The same to the right, which moves the ball in the cockpit.
var side_load: float = 0.0

var _time_in_the_air: float = 0.0
var _wind: Wind
var _blown: Vector3 = Vector3.ZERO
var _last_velocity: Vector3 = Vector3.ZERO

@onready var _left_wing: AeroSurface = $LeftWing
@onready var _right_wing: AeroSurface = $RightWing
@onready var _tail: AeroSurface = $Tail
@onready var _fin: AeroSurface = $Fin
@onready var _nose_wheel: LandingWheel = $NoseWheel
@onready var _left_wheel: LandingWheel = $LeftWheel
@onready var _right_wheel: LandingWheel = $RightWheel


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _wind == null:
		_wind = get_tree().get_first_node_in_group(&"wind") as Wind
	_blown = _wind.at(global_position) if _wind != null else Vector3.ZERO
	var forward: Vector3 = -global_basis.z
	var forward_speed: float = maxf(air_velocity().dot(forward), 0.0)
	var power: float = 0.0 if is_broken else throttle
	var power_left: float = clampf(1.0 - forward_speed / max_thrust_speed, 0.0, 1.0)
	var wash: Vector3 = forward * propeller_wash * power * power_left
	var softness: float = minf(1.0, pow(full_control_speed / maxf(forward_speed, 1.0), 2.0))
	flaps_now = move_toward(flaps_now, flaps, delta / flap_time)

	apply_central_force(forward * max_thrust * power * power_left)
	apply_central_force(-air_velocity() * air_velocity().length()
		* 0.5 * AeroSurface.AIR_DENSITY * body_drag_area)
	_push(_left_wing, roll * softness, Vector3.ZERO)
	_push(_right_wing, -roll * softness, Vector3.ZERO)
	_push(_tail, -pitch * softness, wash)
	_push(_fin, -yaw * softness, wash)
	_roll_on_wheels(delta, forward_speed)
	_float(delta)

	var gained: Vector3 = (linear_velocity - _last_velocity) / delta
	load_factor = lerpf(load_factor, (gained / 9.8 + Vector3.UP).dot(global_basis.y), 0.1)
	side_load = lerpf(side_load, (gained / 9.8 + Vector3.UP).dot(global_basis.x), 0.1)
	_last_velocity = linear_velocity


## How the plane moves through the air, in metres per second.
func air_velocity() -> Vector3:
	return linear_velocity - _blown


## Speed through the air, in metres per second.
func speed() -> float:
	return air_velocity().length()


## True when a main wheel touches something.
func is_on_ground() -> bool:
	return _left_wheel.on_ground or _right_wheel.on_ground


## How close the wings are to losing their lift. From 1 on, they're losing it.
func stall_closeness() -> float:
	if speed() < 8.0:
		return 0.0
	return maxf(absf(_left_wing.angle_to_air) / deg_to_rad(_left_wing.stall_angle),
		absf(_right_wing.angle_to_air) / deg_to_rad(_right_wing.stall_angle))


## Puts the plane somewhere, whole and standing still.
func put_at(place: Transform3D) -> void:
	global_transform = place
	# Without this, the physics can put it back where it was before noticing.
	force_update_transform()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_velocity = Vector3.ZERO
	_time_in_the_air = 0.0
	load_factor = 1.0
	pitch = 0.0
	roll = 0.0
	yaw = 0.0
	throttle = 0.0
	brake = 0.0
	flaps = 0.0
	flaps_now = 0.0
	is_broken = false
	is_in_the_sea = false


func _push(surface: AeroSurface, control: float, wash: Vector3) -> void:
	var arm: Vector3 = surface.global_position - to_global(center_of_mass)
	var velocity: Vector3 = air_velocity() + angular_velocity.cross(arm) + wash
	var directions: Basis = surface.global_basis
	var force: Vector3 = directions * surface.force_for(velocity * directions, control, flaps_now)
	apply_force(force, surface.global_position - global_position)


func _roll_on_wheels(delta: float, forward_speed: float) -> void:
	var tightness: float = clampf(1.0 - forward_speed / steering_speed, 0.08, 1.0)
	_nose_wheel.rotation.y = -yaw * deg_to_rad(steering_angle) * tightness
	# Parked with the engine idling, the brakes hold it.
	var parked: bool = throttle < 0.05 and linear_velocity.length() < 1.0
	var wanted_brake: float = 1.0 if parked or is_broken else brake
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var hardest: float = 0.0
	for wheel: LandingWheel in [_nose_wheel, _left_wheel, _right_wheel]:
		var arm: Vector3 = wheel.global_position - global_position
		var velocity: Vector3 = linear_velocity + angular_velocity.cross(arm)
		var force: Vector3 = wheel.force_for(space, get_rid(), velocity, wanted_brake, delta)
		if wheel.on_ground:
			apply_force(force, arm - wheel.global_basis.y * wheel.radius)
			hardest = maxf(hardest, wheel.sink_speed)

	if is_on_ground() or _nose_wheel.on_ground:
		if _time_in_the_air > 0.4:
			touched_down.emit(hardest)
		if hardest > hardest_landing:
			break_down("You hit the ground too hard.")
		_time_in_the_air = 0.0
	else:
		_time_in_the_air += delta


## Breaks the plane. `reason` is for the player.
func break_down(reason: String) -> void:
	if is_broken:
		return
	is_broken = true
	broke.emit(reason)


func _float(delta: float) -> void:
	is_in_the_sea = global_position.y < 0.3
	if not is_in_the_sea:
		return
	break_down("You came down in the sea.")
	var under: float = clampf(0.3 - global_position.y, 0.0, 1.5)
	apply_central_force(Vector3.UP * mass * 9.8 * under * 1.6)
	apply_central_force(-linear_velocity * mass * minf(2.5, 0.5 / delta))
	apply_torque(-angular_velocity * inertia * 2.5)
	apply_torque(global_basis.y.cross(Vector3.UP) * mass * 4.0)


func _on_body_entered(_body: Node) -> void:
	# The wheels aren't part of the body, so this is a wing, the tail or the belly.
	if _last_velocity.length() > hardest_knock:
		break_down("You hit something.")
