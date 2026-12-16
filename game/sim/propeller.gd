class_name Propeller
## A fixed-pitch propeller, from tables of thrust and power against how far it moves in each turn.

var diameter: float = 1.93
var place: Vector3 = Vector3.ZERO
## Resists changes of speed, engine included, in kg m2.
var inertia: float = 1.5

## From the last step, in newtons, newton metres and metres per second.
var thrust: float = 0.0
var drag_torque: float = 0.0
## Air that it adds at the tail, and how that air turns.
var blown: float = 0.0
var swirl: float = 0.0

var _steps: PackedFloat32Array = PackedFloat32Array()
var _thrusts: PackedFloat32Array = PackedFloat32Array()
var _powers: PackedFloat32Array = PackedFloat32Array()


static func from_data(data: Dictionary) -> Propeller:
	var made: Propeller = Propeller.new()
	made.diameter = data["diameter"]
	made.place = Vector3(data["place"][0], data["place"][1], data["place"][2])
	made.inertia = data["inertia"]
	for row: Array in data["table"]:
		made._steps.append(row[0])
		made._thrusts.append(row[1])
		made._powers.append(row[2])
	return made


## `speed` is the air coming from the front in m/s, and `turns` is in turns per second.
func update(speed: float, turns: float, density: float) -> void:
	var spin: float = maxf(turns, 0.5)
	var step: float = speed / (spin * diameter)
	thrust = density * spin * spin * pow(diameter, 4.0) * _read(_thrusts, step)
	drag_torque = density * spin * spin * pow(diameter, 5.0) * _read(_powers, step) / TAU
	var disc: float = PI * diameter * diameter * 0.25
	var ahead: float = maxf(speed, 0.0)
	var added: float = -ahead * 0.5 + sqrt(maxf(ahead * ahead * 0.25 + thrust / (2.0 * density * disc), 0.0))
	blown = 1.8 * added
	# The wing and the body straighten most of the turning air.
	swirl = 0.3 * drag_torque / (density * disc * maxf(ahead + added, 3.0) * diameter * 0.3)


func radius() -> float:
	return diameter * 0.5


func _read(table: PackedFloat32Array, step: float) -> float:
	var last: int = _steps.size() - 1
	if step <= _steps[0]:
		return table[0]
	for i: int in last:
		if step < _steps[i + 1]:
			return lerpf(table[i], table[i + 1], (step - _steps[i]) / (_steps[i + 1] - _steps[i]))
	# Past the table it keeps going the same way: a stopped propeller in a dive.
	var slope: float = (table[last] - table[last - 1]) / (_steps[last] - _steps[last - 1])
	return maxf(table[last] + slope * (step - _steps[last]), -0.35 * step * step)
