class_name FlightModel
## All the physics of a plane in the air, without any scene. Give it how the plane moves and get the forces.
##
## Everything is in the plane's own directions: X to the right, Y up and -Z forward. Units are metres,
## kilograms, seconds, newtons and radians. Tests use it directly, and SmallPlane uses it in the game.

## Moves the thrust towards the blade that goes down when the air doesn't come straight at the propeller.
const BLADE_SHIFT: float = 0.6

var data: Dictionary
var air: Atmosphere = Atmosphere.new()
var surfaces: LiftingSurfaces
var engine: PistonEngine
var propeller: Propeller

## From -1 to 1. Positive is nose up, roll right and nose right.
var pitch: float = 0.0
var roll: float = 0.0
var yaw: float = 0.0
## Where the stick rests when you let go: positive holds the nose higher.
var trim: float = 0.0
## From 0 to 1.
var throttle: float = 0.0
var flaps: float = 0.0
## From 0 (cut) to 1 (rich). Below 0 it's set for you.
var mixture: float = -1.0

## Force at the centre of mass and turning force around it, from the last step.
var force: Vector3 = Vector3.ZERO
var torque: Vector3 = Vector3.ZERO
var mass: float = 1.0
var centre: Vector3 = Vector3.ZERO
## Resistance to turning around each axis, in kg m2.
var inertia: Vector3 = Vector3.ONE
## Weight in each station and fuel in each tank, in kilograms, by name.
var loads: Dictionary[String, float] = {}
var fuel: Dictionary[String, float] = {}

var _inputs: Dictionary[String, float] = {"aileron": 0.0, "elevator": 0.0, "rudder": 0.0, "flaps": 0.0}


func _init(from: Dictionary) -> void:
	data = from
	surfaces = LiftingSurfaces.from_data(data["surfaces"], data["airfoils"])
	engine = PistonEngine.from_data(data["engine"])
	propeller = Propeller.from_data(data["propeller"])
	surfaces.set_wake(propeller.place, propeller.radius())
	for station: Dictionary in data["mass"]["stations"]:
		loads[station["name"]] = station["kg"]
	for tank: Dictionary in data["mass"]["tanks"]:
		fuel[tank["name"]] = tank["kg"]
	weigh()


## Adds up the weight, the balance and the inertia. Call it after changing `loads` or `fuel`.
func weigh() -> void:
	var parts: Array[Array] = [[float(data["mass"]["empty_kg"]), _vector(data["mass"]["empty_place"])]]
	for station: Dictionary in data["mass"]["stations"]:
		parts.append([loads[station["name"]], _vector(station["place"])])
	for tank: Dictionary in data["mass"]["tanks"]:
		parts.append([fuel[tank["name"]], _vector(tank["place"])])
	mass = 0.0
	centre = Vector3.ZERO
	for part: Array in parts:
		mass += part[0]
		centre += (part[1] as Vector3) * (part[0] as float)
	centre /= mass
	inertia = _vector(data["mass"]["empty_inertia"])
	for part: Array in parts:
		var away: Vector3 = (part[1] as Vector3) - centre
		var squares: Vector3 = away * away
		inertia += Vector3(squares.y + squares.z, squares.x + squares.z, squares.x + squares.y) * (part[0] as float)


func fuel_left() -> float:
	var total: float = 0.0
	for tank: String in fuel:
		total += fuel[tank]
	return total


## One step. `velocity` is how the plane moves through the air and `turning` how fast it turns.
## `height` is above the sea and `above_ground` is from the wing to the ground, in metres.
## `air_turning` is how fast a gust turns the air around the plane.
func step(velocity: Vector3, turning: Vector3, height: float, above_ground: float, delta: float,
		air_turning: Vector3 = Vector3.ZERO) -> void:
	var pressure: float = air.pressure(height)
	var temperature: float = air.temperature(height)
	var density: float = air.density(height)
	var ahead: float = -velocity.z

	engine.update(throttle, mixture, pressure, temperature, fuel_left() > 0.01)
	propeller.update(ahead, engine.turns, density)
	engine.turns = maxf(engine.turns + (engine.torque - propeller.drag_torque) / propeller.inertia / TAU * delta, 0.0)
	_burn(engine.fuel_flow * delta)

	# Tabs bent by the mechanic, so it flies straight at cruise with your hands off.
	_inputs["aileron"] = clampf(roll + float(data["tabs"]["aileron"]), -1.0, 1.0)
	_inputs["elevator"] = clampf(-(pitch + trim), -1.0, 1.0)
	_inputs["rudder"] = -clampf(yaw + float(data["tabs"]["rudder"]), -1.0, 1.0)
	_inputs["flaps"] = flaps
	# Near the ground the vortices can't push the air down, so there's less drag (McCormick).
	var part: float = 16.0 * maxf(above_ground, 0.1) / (2.0 * surfaces.half_span)
	var ground_part: float = part * part / (1.0 + part * part)
	var through_air: Vector3 = turning - air_turning
	surfaces.update(velocity, through_air, density, _inputs, propeller.blown, propeller.swirl, propeller.place, ground_part, delta)
	force = surfaces.force
	torque = surfaces.torque

	for body: Dictionary in data["bodies"]:
		var place: Vector3 = _vector(body["place"])
		var moving: Vector3 = velocity + through_air.cross(place)
		var push: Vector3 = -0.5 * density * moving.length() * moving * _vector(body["drag_area"])
		force += push
		torque += place.cross(push)
	# A long body in slanted air wants to turn sideways to it (Munk).
	var munk: float = density * float(data["body_volume"])
	torque += Vector3(-velocity.y * ahead, velocity.x * ahead, 0.0) * munk

	# The propeller pulls, turns the plane the other way, and pulls more on the side where its blade meets more air.
	var turn_speed: float = maxf(engine.turns * TAU, 10.0)
	var shift: Vector3 = Vector3(-velocity.y, velocity.x, 0.0) / turn_speed * BLADE_SHIFT
	var pull: Vector3 = Vector3(0.0, 0.0, -propeller.thrust)
	force += pull
	torque += (propeller.place + shift).cross(pull)
	torque += Vector3(0.0, 0.0, propeller.drag_torque)
	# It's also a gyroscope.
	torque += Vector3(0.0, 0.0, -propeller.inertia * engine.turns * TAU).cross(turning)

	torque -= centre.cross(force)


## Starts again: full tanks as in the file, engine idling and still air.
func reset() -> void:
	for tank: Dictionary in data["mass"]["tanks"]:
		fuel[tank["name"]] = tank["kg"]
	engine.turns = 11.0
	engine.ignition = true
	surfaces.reset()
	weigh()


func _burn(amount: float) -> void:
	var total: float = fuel_left()
	if total <= 0.0 or amount <= 0.0:
		return
	for tank: String in fuel:
		fuel[tank] = maxf(fuel[tank] - amount * fuel[tank] / total, 0.0)


func _vector(list: Array) -> Vector3:
	return Vector3(list[0], list[1], list[2])
