class_name SmallPlane
extends RigidBody3D
## A plane in the world. FlightModel does the physics of the air, and this moves it, rolls it and breaks it.
##
## Whoever flies it sets `pitch`, `roll`, `yaw`, `trim`, `throttle`, `brake` and `flaps`:
## the player, a test or an autopilot.

## The wheels touched the ground after a flight, going down this fast in metres per second.
signal touched_down(sink: float)
## The plane broke and won't fly again until it's put back.
signal broke(reason: String)
## Somebody put the plane somewhere else.
signal placed

## How far down it looks for the ground, in metres. Over 2000 feet the gusts don't depend on it.
const SIGHT: float = 620.0

## The file that describes the plane: its shape, its weight, its engine and its wheels.
@export_file("*.json") var aircraft: String = "res://game/aircraft/trainer/aircraft.json"
## How long the flaps take to go all the way down, in seconds.
@export var flap_time: float = 5.0
## Another number gives other gusts.
@export var gust_number: int = 8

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
## Where the stick rests when you let go, from -1 to 1. Positive holds the nose higher.
var trim: float = 0.0:
	set(value): trim = clampf(value, -1.0, 1.0)
## Engine power, from 0 to 1.
var throttle: float = 0.0:
	set(value): throttle = clampf(value, 0.0, 1.0)
## Wheel brakes, from 0 to 1.
var brake: float = 0.0:
	set(value): brake = clampf(value, 0.0, 1.0)
## Where you want the flaps, from 0 (up) to 1 (all the way down).
var flaps: float = 0.0:
	set(value): flaps = clampf(value, 0.0, 1.0)

## The physics. Change its `loads` and call `weigh()` to load the plane.
var model: FlightModel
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
var _gusts: Turbulence
## The wind with its gusts, and how fast they turn the air around the plane.
var _blown: Vector3 = Vector3.ZERO
var _air_turning: Vector3 = Vector3.ZERO
var _last_velocity: Vector3 = Vector3.ZERO

var _wheels: Array[LandingWheel] = []


func _enter_tree() -> void:
	if model != null:
		return
	model = FlightModel.new(AircraftData.read(aircraft))
	# The model of the plane looks for the wheels, so they have to be here before it starts.
	for data: Dictionary in model.data["gear"]:
		var wheel: LandingWheel = LandingWheel.new()
		wheel.name = String(data["name"]).to_pascal_case() + "Wheel"
		wheel.position = Vector3(data["place"][0], data["place"][1], data["place"][2])
		wheel.radius = data["radius"]
		wheel.spring = data["spring"]
		wheel.damping = data["damping"]
		wheel.has_brake = data["brake"]
		wheel.steers = data["steers"]
		add_child(wheel)
		_wheels.append(wheel)


func _ready() -> void:
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	_take_weight()
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	var above_ground: float = _above_ground()
	_feel_the_wind(above_ground, delta)
	flaps_now = move_toward(flaps_now, flaps, delta / flap_time)

	model.pitch = pitch
	model.roll = roll
	model.yaw = yaw
	model.trim = trim
	model.flaps = flaps_now
	model.throttle = throttle
	if is_broken:
		model.engine.ignition = false
	var directions: Basis = global_basis
	model.step(air_velocity() * directions, angular_velocity * directions, global_position.y, above_ground, delta,
		_air_turning * directions)
	_take_weight()
	apply_central_force(directions * model.force)
	# Jolt leaves out the turning force of a spinning body that isn't round, so it's added here.
	var turning: Vector3 = angular_velocity * directions
	apply_torque(directions * (model.torque - turning.cross(inertia * turning)))
	_roll_on_wheels(delta, maxf(air_velocity().dot(-directions.z), 0.0))
	_float(delta)

	var gained: Vector3 = (linear_velocity - _last_velocity) / delta
	load_factor = lerpf(load_factor, (gained / 9.8 + Vector3.UP).dot(global_basis.y), 0.1)
	side_load = lerpf(side_load, (gained / 9.8 + Vector3.UP).dot(global_basis.x), 0.1)
	_last_velocity = linear_velocity


func _feel_the_wind(above_ground: float, delta: float) -> void:
	_blown = _wind_at(global_position)
	_air_turning = Vector3.ZERO
	if _wind == null:
		return
	if _gusts == null:
		_gusts = _wind.gusts_for(gust_number, 2.0 * model.surfaces.half_span)
	var moving: Vector3 = linear_velocity - _blown
	_gusts.step(moving.length(), above_ground, global_position.y,
		_wind.ground_wind(global_position, global_position.y - above_ground), delta)
	var ahead: Vector3 = Vector3(moving.x, 0.0, moving.z)
	if ahead.length() < 1.0:
		ahead = Vector3(-global_basis.z.x, 0.0, -global_basis.z.z)
	if ahead.length() < 0.01:
		return
	var level: Basis = Basis.looking_at(ahead, Vector3.UP)
	_blown += level * _gusts.gust
	_air_turning = level * _gusts.turning


## How the plane moves through the air, in metres per second.
func air_velocity() -> Vector3:
	return linear_velocity - _blown


## Speed through the air, in metres per second.
func speed() -> float:
	return air_velocity().length()


## What the airspeed dial shows, in knots. High up it's less than the real speed.
func indicated_knots() -> float:
	return model.air.indicated(speed(), global_position.y) / 0.514444


## True when a main wheel touches something.
func is_on_ground() -> bool:
	for wheel: LandingWheel in _wheels:
		if wheel.on_ground and not wheel.steers:
			return true
	return false


## How close the wings are to losing their lift. From 1 on, they're losing it.
func stall_closeness() -> float:
	if speed() < 8.0:
		return 0.0
	return model.surfaces.closeness("wing")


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
	trim = 0.0
	model.reset()
	is_broken = false
	is_in_the_sea = false
	placed.emit()


## Puts the plane on the way down to a runway, steady and with flaps. `touch` is where the path meets the
## ground, pointing the way it lands, and `away` is how far back it starts, in metres.
func put_on_approach(touch: Transform3D, away: float) -> void:
	var numbers: Dictionary = model.data["approach"]
	var path: float = deg_to_rad(numbers["path_deg"])
	var ahead: Vector3 = -touch.basis.z.normalized()
	var place: Vector3 = touch.origin - ahead * away + Vector3.UP * away * tan(path)
	var wind: Vector3 = _wind_at(place)
	var fast: float = float(numbers["knots"]) * 0.514444 * sqrt(model.air.density(0.0) / model.air.density(place.y))
	var way: Vector3 = (ahead * cos(path) + Vector3.DOWN * sin(path)).normalized()
	# Along the path it goes as fast as the wind lets it, and the nose points into the wind to stay on it.
	var along: float = wind.dot(way)
	var across: float = (wind - way * along).length_squared()
	var velocity: Vector3 = way * (along + sqrt(maxf(fast * fast - across, 0.0)))
	var facing: Basis = Basis.looking_at(velocity - wind, Vector3.UP)
	put_at(Transform3D(facing * Basis(Vector3.RIGHT, deg_to_rad(numbers["angle_deg"])), place))
	linear_velocity = velocity
	_last_velocity = velocity
	flaps = numbers["flaps"]
	flaps_now = flaps
	throttle = numbers["throttle"]
	trim = numbers["trim"]
	model.engine.turns = float(numbers["rpm"]) / 60.0


func _wind_at(place: Vector3) -> Vector3:
	if _wind == null:
		_wind = get_tree().get_first_node_in_group(&"wind") as Wind
	return _wind.steady_at(place) if _wind != null else Vector3.ZERO


func _take_weight() -> void:
	mass = model.mass
	center_of_mass = model.centre
	inertia = model.inertia


## From the wing down to the ground or the sea, in metres.
func _above_ground() -> float:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		global_position, global_position + Vector3.DOWN * SIGHT)
	ray.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	var ground: float = maxf((hit["position"] as Vector3).y, 0.0) if not hit.is_empty() else maxf(global_position.y - SIGHT, 0.0)
	return global_position.y - ground + 0.9


func _roll_on_wheels(delta: float, forward_speed: float) -> void:
	var tightness: float = clampf(1.0 - forward_speed / steering_speed, 0.08, 1.0)
	# Parked with the engine idling, the brakes hold it.
	var parked: bool = throttle < 0.05 and linear_velocity.length() < 1.0
	var wanted_brake: float = 1.0 if parked or is_broken else brake
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var hardest: float = 0.0
	for wheel: LandingWheel in _wheels:
		if wheel.steers:
			wheel.rotation.y = -yaw * deg_to_rad(steering_angle) * tightness
		var arm: Vector3 = wheel.global_position - global_position
		var velocity: Vector3 = linear_velocity + angular_velocity.cross(wheel.global_position - to_global(center_of_mass))
		var force: Vector3 = wheel.force_for(space, get_rid(), velocity, wanted_brake, delta)
		if wheel.on_ground:
			apply_force(force, arm - wheel.global_basis.y * wheel.radius)
			hardest = maxf(hardest, wheel.sink_speed)

	var touching: bool = _wheels.any(func(wheel: LandingWheel) -> bool: return wheel.on_ground)
	if touching:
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
