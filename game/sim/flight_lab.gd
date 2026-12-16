class_name FlightLab
## Works out what a plane can do without flying it: its stall, its climb, its glide and how steady it is.

const KNOT: float = 0.514444
const FEET_PER_MINUTE: float = 0.00508

var model: FlightModel
var height: float = 0.0
## For the last balance: angle to the air and of the path, in radians, and the stick.
var angle: float = 0.0
var path: float = 0.0
var stick: float = 0.0


func _init(of: FlightModel) -> void:
	model = of


## Forces once everything has settled at this speed and angle.
func settle(speed: float, at_angle: float, at_stick: float, turning: Vector3 = Vector3.ZERO, side: float = 0.0) -> void:
	model.pitch = at_stick
	model.trim = 0.0
	var velocity: Vector3 = Vector3(sin(side), -sin(at_angle) * cos(side), -cos(at_angle) * cos(side)) * speed
	_settle_engine(speed * cos(at_angle))
	var turns: float = model.engine.turns
	var tanks: Dictionary[String, float] = model.fuel.duplicate()
	for i: int in 45:
		model.step(velocity, turning, height, 1000.0, 1.0 / 120.0)
		model.engine.turns = turns
	model.fuel = tanks


## Finds the angle, the stick and the path where nothing speeds up or turns. False if there's none.
func balance(speed: float, throttle: float, flaps: float) -> bool:
	model.throttle = throttle
	model.flaps = flaps
	model.surfaces.reset()
	var now: Vector3 = Vector3(0.06, 0.0, 0.0)
	for attempt: int in 14:
		var off: Vector3 = _off_balance(speed, now)
		if off.length() < 0.002:
			angle = now.x
			stick = now.y
			path = now.z
			return absf(stick) <= 1.0
		var steps: Vector3 = Vector3(0.004, 0.02, 0.004)
		var columns: Array[Vector3] = []
		for k: int in 3:
			var moved: Vector3 = now
			moved[k] += steps[k]
			columns.append((_off_balance(speed, moved) - off) / steps[k])
		var slopes: Basis = Basis(columns[0], columns[1], columns[2])
		if absf(slopes.determinant()) < 1e-9:
			return false
		var change: Vector3 = slopes.inverse() * off
		now -= change.clamp(Vector3(-0.06, -0.5, -0.1), Vector3(0.06, 0.5, 0.1))
	return false


## Speed where the wing can't hold the plane any more without power, in m/s.
func stall_speed(flaps: float) -> float:
	model.throttle = 0.0
	model.flaps = flaps
	model.surfaces.reset()
	var speed: float = 28.0
	var most: float = 0.0
	for degrees: int in range(6, 24):
		var at: float = deg_to_rad(degrees)
		var found: float = _stick_for(speed, at)
		settle(speed, at, found)
		var lift: float = model.force.y * cos(at) - model.force.z * sin(at)
		most = maxf(most, lift)
	return speed * sqrt(model.mass * 9.80665 / most)


## Best climb at full throttle: x is the speed and y the climb, in m/s.
func best_climb() -> Vector2:
	var best: Vector2 = Vector2.ZERO
	for knots: int in range(60, 92, 4):
		if balance(knots * KNOT, 1.0, 0.0):
			var climb: float = knots * KNOT * sin(path)
			if climb > best.y:
				best = Vector2(knots * KNOT, climb)
	return best


## Best glide without power: x is the speed in m/s and y how far it goes for each metre down.
func best_glide() -> Vector2:
	var best: Vector2 = Vector2.ZERO
	for knots: int in range(52, 92, 4):
		if balance(knots * KNOT, 0.0, 0.0) and path < 0.0:
			var far: float = -1.0 / tan(path)
			if far > best.y:
				best = Vector2(knots * KNOT, far)
	return best


## The fastest level flight with this throttle, in m/s.
func level_speed(throttle: float) -> float:
	var slow: float = 75.0 * KNOT
	var fast: float = 160.0 * KNOT
	for i: int in 9:
		var middle: float = 0.5 * (slow + fast)
		if balance(middle, throttle, 0.0) and path > 0.0:
			slow = middle
		else:
			fast = middle
	return 0.5 * (slow + fast)


## Finds the throttle that holds this speed on this path, in radians and negative on the way down.
## `angle`, `stick` and the engine stay as they are there. Returns -1 if there's none.
func throttle_for(speed: float, wanted_path: float, flaps: float) -> float:
	var low: float = 0.0
	var high: float = 1.0
	for i: int in 12:
		var middle: float = 0.5 * (low + high)
		if not balance(speed, middle, flaps):
			return -1.0
		if path < wanted_path:
			low = middle
		else:
			high = middle
	var found: float = 0.5 * (low + high)
	return found if balance(speed, found, flaps) and absf(path - wanted_path) < 0.002 else -1.0


## Power at the propeller now, as a part of the rated power.
func power_part() -> float:
	return model.engine.power() / (float(model.data["engine"]["rated_power_kw"]) * 1000.0)


## How far the balance point is in front of the point where the plane stops being steady,
## as a part of the wing's width. Positive is steady.
func steadiness(speed: float) -> float:
	balance(speed, 0.4, 0.0)
	var at: float = angle
	var held: float = stick
	settle(speed, at - 0.01, held)
	var one: Vector2 = Vector2(model.force.y, model.torque.x)
	settle(speed, at + 0.01, held)
	var chord: float = model.surfaces.area("wing") / (2.0 * model.surfaces.half_span)
	return -(model.torque.x - one.y) / (model.force.y - one.x) / chord


## How hard the plane turns back when the air comes from the side, for yaw (x) and roll (y).
## Positive yaw points the nose at the wind, and positive roll lifts the wing on that side.
func sideways(speed: float) -> Vector2:
	balance(speed, 0.4, 0.0)
	var at: float = angle
	var held: float = stick
	settle(speed, at, held, Vector3.ZERO, -0.03)
	var one: Vector3 = model.torque
	settle(speed, at, held, Vector3.ZERO, 0.03)
	var change: Vector3 = (model.torque - one) / 0.06
	var scale: float = (0.5 * model.air.density(height) * speed * speed * model.surfaces.area("wing")
		* 2.0 * model.surfaces.half_span)
	return Vector2(-change.y, change.z) / scale


## How fast it rolls with the stick all the way, in radians per second.
func roll_rate(speed: float) -> float:
	balance(speed, 0.4, 0.0)
	var at: float = angle
	var held: float = stick
	model.roll = 1.0
	var slow: float = 0.0
	var fast: float = 4.0
	for i: int in 14:
		var middle: float = 0.5 * (slow + fast)
		settle(speed, at, held, Vector3(0.0, 0.0, -middle))
		if model.torque.z < 0.0:
			slow = middle
		else:
			fast = middle
	model.roll = 0.0
	return slow


## Tabs that make it fly straight and level at this speed: x for the ailerons and y for the rudder.
func tabs(speed: float, throttle: float) -> Vector2:
	balance(speed, throttle, 0.0)
	var at: float = angle
	var held: float = stick
	var found: Vector2 = Vector2.ZERO
	for attempt: int in 6:
		model.roll = found.x
		model.yaw = found.y
		settle(speed, at, held)
		var off: Vector2 = Vector2(model.torque.z, model.torque.y)
		model.roll = found.x + 0.05
		settle(speed, at, held)
		var by_roll: Vector2 = (Vector2(model.torque.z, model.torque.y) - off) / 0.05
		model.roll = found.x
		model.yaw = found.y + 0.05
		settle(speed, at, held)
		var by_yaw: Vector2 = (Vector2(model.torque.z, model.torque.y) - off) / 0.05
		var size: float = by_roll.x * by_yaw.y - by_yaw.x * by_roll.y
		found -= Vector2(off.x * by_yaw.y - by_yaw.x * off.y, by_roll.x * off.y - off.x * by_roll.y) / size
	model.roll = 0.0
	model.yaw = 0.0
	return found + Vector2(model.data["tabs"]["aileron"], model.data["tabs"]["rudder"])


func _off_balance(speed: float, now: Vector3) -> Vector3:
	settle(speed, now.x, now.y)
	var weight: float = model.mass * 9.80665
	var nose: float = now.x + now.z
	return Vector3((-model.force.z - weight * sin(nose)) / weight, (model.force.y - weight * cos(nose)) / weight,
		model.torque.x / weight)


## The stick that stops the nose from turning at this angle.
func _stick_for(speed: float, at: float) -> float:
	var down: float = -1.0
	var up: float = 1.0
	for i: int in 9:
		var middle: float = 0.5 * (down + up)
		settle(speed, at, middle)
		if model.torque.x < 0.0:
			down = middle
		else:
			up = middle
	return 0.5 * (down + up)


func _settle_engine(speed: float) -> void:
	var slow: float = 3.0
	var fast: float = 70.0
	for i: int in 18:
		var middle: float = 0.5 * (slow + fast)
		model.engine.turns = middle
		model.engine.update(model.throttle, model.mixture, model.air.pressure(height), model.air.temperature(height), true)
		model.propeller.update(speed, middle, model.air.density(height))
		if model.engine.torque > model.propeller.drag_torque:
			slow = middle
		else:
			fast = middle
	model.engine.turns = slow
